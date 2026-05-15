import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app.dart';
import '../../core/constants/app_colors.dart';
import '../../data/repositories/championship_repository.dart';
import '../providers/auth_provider.dart';
import '../providers/game_provider.dart';
import '../providers/stats_provider.dart';
import 'auth/auth_screen.dart';
import 'championship_quiz_screen.dart';
import 'stage_select_screen.dart';
import 'stats_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with RouteAware {
  final _champRepo = ChampionshipRepository();

  int? _bestChampScore;
  int _champAttemptCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) {
      routeObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() {
    final userId = context.read<AuthProvider>().currentUserId;
    context.read<GameProvider>().refreshChampionshipStatus(userId);
    _load();
  }

  Future<void> _load() async {
    final userId = context.read<AuthProvider>().currentUserId;
    await context.read<GameProvider>().refreshChampionshipStatus(userId);
    final best = await _champRepo.getBestAttempt(userId);
    final count = await _champRepo.getAttemptCount(userId);
    if (!mounted) return;
    setState(() {
      _bestChampScore = best?.totalScore;
      _champAttemptCount = count;
    });
  }

  Future<void> _confirmLogout() async {
    final auth = context.read<AuthProvider>();
    final stats = context.read<StatsProvider>();
    final username = auth.currentUser?.username ?? '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Log out?'),
        content: Text('Log out of $username?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Log out',
                  style: TextStyle(color: AppColors.primary))),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await auth.logout();
      stats.refresh();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const AuthScreen()),
          (_) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final username = auth.currentUser?.username ?? '';

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Header row ──────────────────────────────────────
              Row(
                children: [
                  _AvatarCircle(username: username),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome back,',
                          style: TextStyle(
                              fontSize: 12, color: Colors.white54),
                        ),
                        Text(
                          '$username! 👋',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.onSurface,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.logout, color: Colors.white54),
                    tooltip: 'Log out',
                    onPressed: _confirmLogout,
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // ── Logo / title ────────────────────────────────────
              const Text('🏁',
                  style: TextStyle(fontSize: 48),
                  textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(
                'RALLY\nWORLD TOUR',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.displayMedium,
              ),

              const Spacer(),

              // ── Race button ─────────────────────────────────────
              ElevatedButton.icon(
                icon: const Icon(Icons.directions_car),
                label: const Text('RACE'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const StageSelectScreen()),
                ).then((_) => _load()),
              ),
              const SizedBox(height: 16),

              // ── Stats button ────────────────────────────────────
              OutlinedButton.icon(
                icon: const Icon(Icons.bar_chart),
                label: const Text('MY STATS'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.accent,
                  side: const BorderSide(color: AppColors.accent),
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const StatsScreen()),
                ),
              ),
              const SizedBox(height: 16),

              _buildChampionshipButton(context),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChampionshipButton(BuildContext context) {
    final hasAttempts = _champAttemptCount > 0 && _bestChampScore != null;
    final subtitle = hasAttempts
        ? 'Best: $_bestChampScore/15 · $_champAttemptCount attempt${_champAttemptCount == 1 ? '' : 's'}'
        : null;

    if (context.watch<GameProvider>().championshipUnlocked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ElevatedButton.icon(
            icon: const Text('🏆', style: TextStyle(fontSize: 18)),
            label: const Text('Championship Quiz'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: Colors.black,
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const ChampionshipQuizScreen()),
            ).then((_) => _load()),
          ),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Colors.white54),
              ),
            ),
        ],
      );
    }

    return Tooltip(
      message: 'Complete all 3 stages to unlock the Championship Quiz',
      child: ElevatedButton.icon(
        icon: const Icon(Icons.lock, size: 18),
        label: const Text('Championship Quiz 🏆'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white10,
          foregroundColor: Colors.white30,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          elevation: 0,
        ),
        onPressed: null,
      ),
    );
  }
}

// ── Avatar circle with username-hashed colour ──────────────────────────

class _AvatarCircle extends StatelessWidget {
  final String username;
  const _AvatarCircle({required this.username});

  Color _colorFor(String name) {
    const palette = [
      Color(0xFFE53935), Color(0xFF8E24AA), Color(0xFF1E88E5),
      Color(0xFF00ACC1), Color(0xFF43A047), Color(0xFFFB8C00),
      Color(0xFF6D4C41), Color(0xFF3949AB), Color(0xFF00897B),
      Color(0xFFD81B60),
    ];
    if (name.isEmpty) return palette[0];
    final hash = name.codeUnits.fold(0, (h, c) => h * 31 + c);
    return palette[hash.abs() % palette.length];
  }

  @override
  Widget build(BuildContext context) {
    final initial =
        username.isNotEmpty ? username[0].toUpperCase() : '?';
    return CircleAvatar(
      radius: 22,
      backgroundColor: _colorFor(username),
      child: Text(
        initial,
        style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18),
      ),
    );
  }
}
