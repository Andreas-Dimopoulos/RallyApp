import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/game_constants.dart';
import '../../data/repositories/stats_repository.dart';
import '../../data/seeds/stage_briefings.dart';
import '../providers/auth_provider.dart';
import '../providers/game_provider.dart';
import 'race_screen.dart';

// ════════════════════════════════════════════════════════════════════
//  BriefingScreen
// ════════════════════════════════════════════════════════════════════

class BriefingScreen extends StatefulWidget {
  const BriefingScreen({super.key});

  @override
  State<BriefingScreen> createState() => _BriefingScreenState();
}

class _BriefingScreenState extends State<BriefingScreen>
    with SingleTickerProviderStateMixin {
  final _repo = StatsRepository();

  List<String> _failedTopics = [];
  bool _loadingTopics = true;
  List<BriefingTopic> _orderedTopics = [];

  // Briefing time tracking
  late final DateTime _briefingStartTime;
  int? _stageId;
  int? _userId;
  bool _raceStarted = false;

  // Card navigation
  int _currentIndex = 0;
  int _outgoingIndex = 0;
  bool _isAnimating = false;
  final Set<int> _visited = {};

  // Animation (late — only accessed while _isAnimating == true)
  late final AnimationController _animCtrl;
  late Animation<Offset> _outgoingSlide;
  late Animation<Offset> _incomingSlide;
  late Animation<double> _outgoingFade;
  late Animation<double> _incomingFade;

  @override
  void initState() {
    super.initState();
    _briefingStartTime = DateTime.now();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _animCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        if (mounted) setState(() => _isAnimating = false);
        _animCtrl.reset();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadFailedTopics());
  }

  @override
  void dispose() {
    // Record study time on back-navigation (race path records before navigating)
    if (!_raceStarted && _stageId != null && _userId != null) {
      final duration =
          DateTime.now().difference(_briefingStartTime).inSeconds;
      if (duration > 0) {
        StatsRepository().recordBriefingSession(_userId!, _stageId!, duration);
      }
    }
    _animCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadFailedTopics() async {
    final stageId = context.read<GameProvider>().currentStage?.id;
    final userId = context.read<AuthProvider>().currentUserId;
    _stageId = stageId;
    _userId = userId;
    if (stageId == null) {
      setState(() => _loadingTopics = false);
      return;
    }
    final topics = await _repo.lastFailedTopics(userId, stageId);
    if (!mounted) return;
    final all = kStageBriefings[stageId] ?? [];
    final failed = all.where((t) => topics.contains(t.topicTag)).toList();
    final passed = all.where((t) => !topics.contains(t.topicTag)).toList();
    setState(() {
      _failedTopics = topics;
      _orderedTopics = [...failed, ...passed];
      _loadingTopics = false;
      _currentIndex = 0;
      _outgoingIndex = 0;
      _visited.clear();
      if (_orderedTopics.isNotEmpty) _visited.add(0);
    });
  }

  void _navigateTo(int newIndex) {
    if (_isAnimating || newIndex < 0 || newIndex >= _orderedTopics.length) return;
    final goingForward = newIndex > _currentIndex;

    _outgoingSlide = Tween<Offset>(
      begin: Offset.zero,
      end: Offset(goingForward ? -1.5 : 1.5, 0),
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeInOut));

    _incomingSlide = Tween<Offset>(
      begin: Offset(goingForward ? 1.5 : -1.5, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeInOut));

    _outgoingFade = Tween<double>(begin: 1.0, end: 0.0)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeInOut));

    _incomingFade = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeInOut));

    setState(() {
      _outgoingIndex = _currentIndex;
      _currentIndex = newIndex;
      _isAnimating = true;
      _visited.add(newIndex);
    });

    _animCtrl.forward();
  }

  Future<void> _startRace() async {
    _raceStarted = true;
    final gp = context.read<GameProvider>();
    if (_stageId != null && _userId != null) {
      final duration =
          DateTime.now().difference(_briefingStartTime).inSeconds;
      if (duration > 0) {
        await StatsRepository()
            .recordBriefingSession(_userId!, _stageId!, duration);
      }
    }
    await gp.startRace();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const RaceScreen()),
      );
    }
  }

  bool get _allVisited =>
      _orderedTopics.isNotEmpty && _visited.length >= _orderedTopics.length;

  @override
  Widget build(BuildContext context) {
    final stage = context.watch<GameProvider>().currentStage;
    if (stage == null) return const SizedBox.shrink();

    if (_loadingTopics) {
      return const Scaffold(
        backgroundColor: AppColors.surface,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final topics = _orderedTopics;
    final totalCards = topics.length;
    final isLast = totalCards == 0 || _currentIndex == totalCards - 1;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            // ── Stage header (compact) ─────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(stage.flagEmoji,
                          style: const TextStyle(fontSize: 28)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              stage.name,
                              style: const TextStyle(
                                color: AppColors.onSurface,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              stage.description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white54,
                                  fontSize: 11,
                                  height: 1.3),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _RulesStrip(),
                  if (_failedTopics.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    _FailedTopicsBanner(count: _failedTopics.length),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 10),

            // ── Card counter ──────────────────────────────────────
            if (totalCards > 0)
              Text(
                'Card ${_currentIndex + 1} of $totalCards',
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.5,
                ),
              ),

            const SizedBox(height: 8),

            // ── Card stack ────────────────────────────────────────
            Expanded(
              child: Padding(
                // extra right padding gives the peeking cards room
                padding: const EdgeInsets.only(left: 16, right: 24),
                child: topics.isEmpty
                    ? const Center(
                        child: Text('No study notes available.',
                            style: TextStyle(color: Colors.white38)),
                      )
                    : _buildCardStack(topics),
              ),
            ),

            const SizedBox(height: 12),

            // ── Navigation buttons ────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.chevron_left, size: 20),
                        label: const Text('Previous'),
                        onPressed: (!_isAnimating && _currentIndex > 0)
                            ? () => _navigateTo(_currentIndex - 1)
                            : null,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _currentIndex > 0
                              ? AppColors.onSurface
                              : Colors.white24,
                          side: BorderSide(
                            color: _currentIndex > 0
                                ? Colors.white30
                                : Colors.white12,
                          ),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: isLast
                          ? Tooltip(
                              message:
                                  _allVisited ? '' : 'Read all cards first',
                              child: ElevatedButton(
                                onPressed: (!_isAnimating && _allVisited)
                                    ? _startRace
                                    : null,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _allVisited
                                      ? AppColors.accent
                                      : AppColors.surfaceCard,
                                  foregroundColor: _allVisited
                                      ? Colors.black
                                      : Colors.white24,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                  elevation: _allVisited ? 2 : 0,
                                ),
                                child: const FittedBox(
                                  child: Text(
                                    "I'm ready to race! 🏁",
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14),
                                  ),
                                ),
                              ),
                            )
                          : ElevatedButton.icon(
                              icon: const Icon(Icons.chevron_right, size: 20),
                              label: const Text('Next'),
                              onPressed:
                                  (!_isAnimating && _currentIndex < totalCards - 1)
                                      ? () => _navigateTo(_currentIndex + 1)
                                      : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.accent,
                                foregroundColor: Colors.black,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            // ── Dot indicators (below buttons per spec) ───────────
            if (totalCards > 0)
              _DotIndicators(
                total: totalCards,
                current: _currentIndex,
                visited: _visited,
              ),

            const SizedBox(height: 14),
          ],
        ),
      ),
    );
  }

  Widget _buildCardStack(List<BriefingTopic> topics) {
    final total = topics.length;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Peek card 2 — furthest back, most offset
        if (_currentIndex + 2 < total)
          Positioned.fill(
            child: Transform.translate(
              offset: const Offset(8, 8),
              child: const _PeekCard(),
            ),
          ),

        // Peek card 1 — one step behind
        if (_currentIndex + 1 < total)
          Positioned.fill(
            child: Transform.translate(
              offset: const Offset(4, 4),
              child: const _PeekCard(),
            ),
          ),

        // Outgoing card (animated out during transition)
        if (_isAnimating)
          Positioned.fill(
            child: SlideTransition(
              position: _outgoingSlide,
              child: FadeTransition(
                opacity: _outgoingFade,
                child: _cardFor(topics[_outgoingIndex]),
              ),
            ),
          ),

        // Current card (animates in during transition, or static)
        Positioned.fill(
          child: _isAnimating
              ? SlideTransition(
                  position: _incomingSlide,
                  child: FadeTransition(
                    opacity: _incomingFade,
                    child: _cardFor(topics[_currentIndex]),
                  ),
                )
              : _cardFor(topics[_currentIndex]),
        ),
      ],
    );
  }

  Widget _cardFor(BriefingTopic topic) => _TopicCard(
        topic: topic,
        isFailed: _failedTopics.contains(topic.topicTag),
        hasAnyFailed: _failedTopics.isNotEmpty,
      );
}

// ════════════════════════════════════════════════════════════════════
//  Peek card — blank card shape for depth effect
// ════════════════════════════════════════════════════════════════════

class _PeekCard extends StatelessWidget {
  const _PeekCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 8,
            offset: Offset(2, 4),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  Dot indicators
// ════════════════════════════════════════════════════════════════════

class _DotIndicators extends StatelessWidget {
  final int total;
  final int current;
  final Set<int> visited;

  const _DotIndicators({
    required this.total,
    required this.current,
    required this.visited,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 5,
      runSpacing: 4,
      children: List.generate(total, (i) {
        if (i == current) {
          return Container(
            width: 10,
            height: 10,
            decoration: const BoxDecoration(
              color: AppColors.accent,
              shape: BoxShape.circle,
            ),
          );
        } else if (visited.contains(i)) {
          return const Icon(Icons.check_circle,
              size: 10, color: AppColors.correctFeedback);
        } else {
          return Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white30),
              shape: BoxShape.circle,
            ),
          );
        }
      }),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  Race rules compact strip
// ════════════════════════════════════════════════════════════════════

class _RulesStrip extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          _Rule(Icons.quiz, '${GameConstants.questionsPerRace} questions per race'),
          const SizedBox(height: 4),
          _Rule(Icons.tire_repair, 'Wrong answer → tyre puncture  (+30 s)'),
          const SizedBox(height: 4),
          _Rule(Icons.warning_amber_rounded,
              '${GameConstants.maxWrongsBeforeDnf} wrong = breakdown (DNF)',
              color: AppColors.wrongFeedback),
          const SizedBox(height: 4),
          _Rule(Icons.emoji_events,
              '0 wrong = Gold  ·  1 = Silver  ·  2 = Bronze',
              color: AppColors.gold),
        ],
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _Rule(this.icon, this.text, {this.color = AppColors.onSurface});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 14),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: TextStyle(color: color, fontSize: 11, height: 1.3)),
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  Failed topics banner
// ════════════════════════════════════════════════════════════════════

class _FailedTopicsBanner extends StatelessWidget {
  final int count;
  const _FailedTopicsBanner({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.wrongFeedback.withAlpha(28),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.wrongFeedback.withAlpha(120)),
      ),
      child: Row(
        children: [
          const Text('⚠️', style: TextStyle(fontSize: 16)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Your last race showed $count weak '
              '${count == 1 ? 'topic' : 'topics'}. '
              'Give them extra attention before you race!',
              style: const TextStyle(
                  color: AppColors.onSurface, fontSize: 11, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  Topic card — fills stack area, content scrolls inside
// ════════════════════════════════════════════════════════════════════

class _TopicCard extends StatelessWidget {
  final BriefingTopic topic;
  final bool isFailed;
  final bool hasAnyFailed;

  const _TopicCard({
    required this.topic,
    required this.isFailed,
    required this.hasAnyFailed,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = isFailed
        ? AppColors.wrongFeedback
        : hasAnyFailed
            ? AppColors.correctFeedback.withAlpha(140)
            : Colors.white12;
    final leftBarColor = isFailed
        ? AppColors.wrongFeedback
        : hasAnyFailed
            ? AppColors.correctFeedback
            : AppColors.accent.withAlpha(100);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Coloured left bar
            Container(width: 4, color: leftBarColor),
            // Scrollable content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title row + badge
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            topic.title,
                            style: const TextStyle(
                              color: AppColors.onSurface,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        if (isFailed) ...[
                          const SizedBox(width: 8),
                          _Badge(
                            label: '⚠️ Review',
                            bg: AppColors.wrongFeedback.withAlpha(40),
                            border: AppColors.wrongFeedback.withAlpha(120),
                            textColor: AppColors.wrongFeedback,
                          ),
                        ] else if (hasAnyFailed) ...[
                          const SizedBox(width: 8),
                          _Badge(
                            label: '✓ Knew this',
                            bg: AppColors.correctFeedback.withAlpha(30),
                            border: AppColors.correctFeedback.withAlpha(100),
                            textColor: AppColors.correctFeedback,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 7),
                    // Body with **bold** markup
                    RichText(
                      text: TextSpan(
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12, height: 1.5),
                        children: _parseBody(topic.body),
                      ),
                    ),
                    // Key terms
                    if (topic.keyTerms.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 5,
                        runSpacing: 4,
                        children:
                            topic.keyTerms.map((t) => _KeyTerm(t)).toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static List<InlineSpan> _parseBody(String text) {
    final spans = <InlineSpan>[];
    final regex = RegExp(r'\*\*(.*?)\*\*');
    int last = 0;
    for (final m in regex.allMatches(text)) {
      if (m.start > last) {
        spans.add(TextSpan(text: text.substring(last, m.start)));
      }
      spans.add(TextSpan(
        text: m.group(1),
        style: const TextStyle(
            fontWeight: FontWeight.bold, color: AppColors.onSurface),
      ));
      last = m.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
    return spans;
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color bg;
  final Color border;
  final Color textColor;

  const _Badge({
    required this.label,
    required this.bg,
    required this.border,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Text(label,
          style: TextStyle(
              color: textColor,
              fontSize: 10,
              fontWeight: FontWeight.bold)),
    );
  }
}

class _KeyTerm extends StatelessWidget {
  final String term;
  const _KeyTerm(this.term);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.accent.withAlpha(20),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.accent.withAlpha(60)),
      ),
      child: Text(term,
          style: const TextStyle(color: AppColors.accent, fontSize: 10)),
    );
  }
}
