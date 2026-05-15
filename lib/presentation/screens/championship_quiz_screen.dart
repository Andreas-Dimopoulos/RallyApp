import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/championship_attempt.dart';
import '../../data/models/question.dart';
import '../../data/repositories/championship_repository.dart';
import '../../data/repositories/question_repository.dart';
import '../../data/repositories/session_repository.dart';
import '../../utils/adaptive_learning.dart';
import '../providers/auth_provider.dart';
import 'championship_results_screen.dart';


enum _Phase { loading, answering, correctFeedback, wrongFeedback }

class ChampionshipQuizScreen extends StatefulWidget {
  const ChampionshipQuizScreen({super.key});

  @override
  State<ChampionshipQuizScreen> createState() =>
      _ChampionshipQuizScreenState();
}

class _ChampionshipQuizScreenState extends State<ChampionshipQuizScreen> {
  final _questionRepo = QuestionRepository();
  final _sessionRepo = SessionRepository();
  final _champRepo = ChampionshipRepository();

  late final int _userId;
  _Phase _phase = _Phase.loading;
  List<Question> _questions = [];
  int _current = 0;
  final List<bool> _correctness = [];
  List<MapEntry<String, String>> _shuffledOptions = [];
  String? _tappedOption;

  static const _questionsPerStage = 5;

  @override
  void initState() {
    super.initState();
    _userId = context.read<AuthProvider>().currentUserId;
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    final all = <Question>[];
    for (final stageId in [1, 2, 3]) {
      final pool = await _questionRepo.getByStage(stageId);
      final errorRates = await _questionRepo.topicErrorRates(stageId);
      final sessions = await _sessionRepo.getSessionsByStage(_userId, stageId);
      final passRate = AdaptiveLearning.computePassRate(
        sessions.map((s) => s.result).toList(),
      );
      final selected = AdaptiveLearning.selectQuestions(
        pool: pool,
        topicErrorRates: errorRates,
        playerPassRate: passRate,
        count: _questionsPerStage,
      );
      all.addAll(selected);
    }
    all.shuffle(Random());
    if (!mounted) return;
    setState(() {
      _questions = all;
      _shuffledOptions =
          all.isNotEmpty ? all[0].getShuffledOptions() : [];
      _phase = _Phase.answering;
    });
  }

  String _flagForStage(int stageId) => switch (stageId) {
        1 => '🇬🇷',
        2 => '🇬🇧',
        3 => '🇫🇷',
        _ => '🏁',
      };

  void _onAnswer(String selectedKey) {
    if (_phase != _Phase.answering) return;
    final q = _questions[_current];
    final isCorrect = selectedKey == q.correctOption;
    setState(() {
      _tappedOption = selectedKey;
      _correctness.add(isCorrect);
      _phase =
          isCorrect ? _Phase.correctFeedback : _Phase.wrongFeedback;
    });

    final delay = isCorrect
        ? const Duration(milliseconds: 600)
        : const Duration(seconds: 2);
    Future.delayed(delay, _advance);
  }

  void _advance() {
    if (!mounted) return;
    final next = _current + 1;
    if (next >= _questions.length) {
      _finish();
      return;
    }
    setState(() {
      _current = next;
      _tappedOption = null;
      _shuffledOptions = _questions[next].getShuffledOptions();
      _phase = _Phase.answering;
    });
  }

  Future<void> _finish() async {
    int gc = 0, uc = 0, fc = 0;
    final wrongIds = <int>[];

    for (int i = 0; i < _questions.length; i++) {
      final q = _questions[i];
      final correct = i < _correctness.length && _correctness[i];
      if (correct) {
        switch (q.stageId) {
          case 1:
            gc++;
          case 2:
            uc++;
          case 3:
            fc++;
        }
      } else {
        wrongIds.add(q.id);
      }
    }

    final attempt = ChampionshipAttempt(
      date: DateTime.now().toIso8601String(),
      totalScore: gc + uc + fc,
      greeceScore: gc,
      ukScore: uc,
      franceScore: fc,
      wrongQuestionIds: wrongIds,
    );
    await _champRepo.saveAttempt(_userId, attempt);

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ChampionshipResultsScreen(
          questions: _questions,
          correctness: _correctness,
          attempt: attempt,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_phase == _Phase.loading || _questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Championship Quiz 🏆')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final q = _questions[_current];
    final flag = _flagForStage(q.stageId);
    final total = _questions.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Championship Quiz 🏆'),
        backgroundColor: AppColors.surfaceCard,
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildProgressHeader(flag, total),
            Expanded(child: _buildQuestionCard(q)),
            _buildAnswerButtons(q),
            if (_phase == _Phase.wrongFeedback) _buildHintBar(q),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressHeader(String flag, int total) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      color: AppColors.surfaceCard,
      child: Row(
        children: [
          Text(flag, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Q ${_current + 1} of $total',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: (_current + 1) / total,
                    backgroundColor: Colors.white12,
                    color: AppColors.accent,
                    minHeight: 4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard(Question q) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Card(
        color: AppColors.surfaceCard,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              q.questionText,
              style: const TextStyle(fontSize: 18, height: 1.5),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnswerButtons(Question q) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: _shuffledOptions.map((entry) {
          final key = entry.key;
          final text = entry.value;
          final isCorrect = key == q.correctOption;
          final isTapped = key == _tappedOption;

          Color? bgColor;
          Color? fgColor;
          if (_phase == _Phase.correctFeedback && isTapped) {
            bgColor = AppColors.correctFeedback.withValues(alpha: 0.9);
            fgColor = Colors.black;
          } else if (_phase == _Phase.wrongFeedback) {
            if (isTapped) {
              bgColor = AppColors.wrongFeedback.withValues(alpha: 0.9);
              fgColor = Colors.white;
            } else if (isCorrect) {
              bgColor = AppColors.correctFeedback.withValues(alpha: 0.9);
              fgColor = Colors.black;
            }
          }

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: bgColor ?? AppColors.surface,
                  foregroundColor: fgColor ?? AppColors.onSurface,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: bgColor != null
                          ? Colors.transparent
                          : Colors.white24,
                    ),
                  ),
                  elevation: bgColor != null ? 4 : 1,
                ),
                onPressed:
                    _phase == _Phase.answering ? () => _onAnswer(key) : null,
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: bgColor != null
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildHintBar(Question q) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.wrongFeedback.withValues(alpha: 0.12),
          border: Border.all(
              color: AppColors.wrongFeedback.withValues(alpha: 0.35)),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.lightbulb_outline,
                color: AppColors.accent, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                q.hint,
                style: const TextStyle(
                    fontSize: 13, color: AppColors.onSurface),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
