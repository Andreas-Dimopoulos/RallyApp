import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/game_constants.dart';
import '../../data/models/question.dart';
import '../providers/game_provider.dart';
import 'results_screen.dart';

// ── Road geometry (file-level so painter + state share them) ────────
const double _kStripePitch  = 80.0;
const double _kNormalSpeed  = 200.0;
const double _kBoostSpeed   = 370.0;
const double _kSlowSpeed    = 55.0;
const int    _kBoostMs      = 1400;
const int    _kPenaltyHoldS = 3;
const int    _kPenaltyAddS  = 30;

// Composite sine that drives horizontal road shift; t = totalDistance / 150
double _curveOffset(double t) =>
    math.sin(t * 0.8) * 60 +
    math.sin(t * 2.1 + 1.2) * 25 +
    math.sin(t * 4.3 + 0.7) * 10;

class _SmokeParticle {
  final double xOffset; // random lateral from car rear centre
  double age;           // 0 = new, 1 = dead (400 ms lifetime)
  _SmokeParticle({required this.xOffset}) : age = 0.0;
  double get opacity => (1.0 - age).clamp(0.0, 1.0);
  double get radius  => 4.0 + age * 10.0;
}

// ════════════════════════════════════════════════════════════════════
//  RaceScreen
// ════════════════════════════════════════════════════════════════════

class RaceScreen extends StatefulWidget {
  const RaceScreen({super.key});
  @override
  State<RaceScreen> createState() => _RaceScreenState();
}

class _RaceScreenState extends State<RaceScreen>
    with TickerProviderStateMixin {

  // ── Road animation ─────────────────────────────────────────────────
  late final Ticker _roadTicker;
  Duration _lastTickTime = Duration.zero;
  double _roadOffset    = 0.0;
  double _roadSpeedPx   = _kNormalSpeed;
  double _totalDistance = 0.0;

  // ── Drift / car visual effects ──────────────────────────────────────
  double _currentDrift         = 0.0;
  double _currentLateralOffset = 0.0;
  final List<_SmokeParticle> _smokeParticles = [];

  // ── Screen-shake animation ─────────────────────────────────────────
  late final AnimationController _shakeCtrl;
  late final Animation<double>   _shakeAnim;

  // ── Race clock ──────────────────────────────────────────────────────
  Timer? _clockTimer;
  int _elapsedSeconds = 0;
  int _penaltySeconds = 0;

  // ── Penalty phase timers ────────────────────────────────────────────
  Timer? _penaltyResumeTimer;
  Timer? _penaltyCountdownTimer;
  int   _penaltyCountdown = 0;

  // ── Boost timer ────────────────────────────────────────────────────
  Timer? _boostTimer;

  // ── Flash overlay ──────────────────────────────────────────────────
  Color? _overlayColor;
  Timer? _overlayTimer;

  // ── Input / feedback state ─────────────────────────────────────────
  bool    _inputLocked = false;
  String? _lastSelectedOption;

  // ── Phase tracking ──────────────────────────────────────────────────
  RacePhase _trackedPhase = RacePhase.racing;
  late GameProvider _gp;

  // ══════════════════════════════════════════════════════════════════
  //  Lifecycle
  // ══════════════════════════════════════════════════════════════════

  @override
  void initState() {
    super.initState();

    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _shakeAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0,   end: -14.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -14.0, end:  14.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin:  14.0, end:  -8.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin:  -8.0, end:   8.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin:   8.0, end:   0.0), weight: 1),
    ]).animate(CurvedAnimation(parent: _shakeCtrl, curve: Curves.linear));

    _roadTicker = createTicker(_onRoadTick)..start();

    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsedSeconds++);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _gp = context.read<GameProvider>();
      _gp.addListener(_onGameStateChanged);
    });
  }

  @override
  void dispose() {
    _roadTicker.dispose();
    _shakeCtrl.dispose();
    _clockTimer?.cancel();
    _penaltyResumeTimer?.cancel();
    _penaltyCountdownTimer?.cancel();
    _boostTimer?.cancel();
    _overlayTimer?.cancel();
    try { _gp.removeListener(_onGameStateChanged); } catch (_) {}
    super.dispose();
  }

  // ══════════════════════════════════════════════════════════════════
  //  Road ticker
  // ══════════════════════════════════════════════════════════════════

  void _onRoadTick(Duration elapsed) {
    if (_lastTickTime == Duration.zero) { _lastTickTime = elapsed; return; }
    final dt = (elapsed - _lastTickTime).inMicroseconds / 1e6;
    _lastTickTime = elapsed;

    final prevT = _totalDistance / 150.0;

    setState(() {
      _roadOffset    = (_roadOffset + dt * _roadSpeedPx / _kStripePitch) % 1.0;
      _totalDistance += dt * _roadSpeedPx;

      final t = _totalDistance / 150.0;

      // Drift angle from rate of change of curve
      final cornerStrength = _curveOffset(t) - _curveOffset(prevT);
      final targetDrift    = (cornerStrength * 0.018).clamp(-0.28, 0.28);
      _currentDrift = lerpDouble(_currentDrift, targetDrift, 0.08)!;

      // Lateral car offset follows curvature
      final targetLateral  = (_curveOffset(t) * 0.15).clamp(-20.0, 20.0);
      _currentLateralOffset =
          lerpDouble(_currentLateralOffset, targetLateral, 0.05)!;

      // Age existing smoke; spawn new particles during hard cornering
      for (final p in _smokeParticles) {
        p.age += dt / 0.4;
      }
      _smokeParticles.removeWhere((p) => p.age >= 1.0);

      if (_currentDrift.abs() > 0.12) {
        final rng = math.Random();
        for (var i = 0; i < 2; i++) {
          if (rng.nextDouble() < 0.5) {
            _smokeParticles.add(
              _SmokeParticle(xOffset: rng.nextDouble() * 30 - 15),
            );
          }
        }
      }
    });
  }

  // ══════════════════════════════════════════════════════════════════
  //  GameProvider listener
  // ══════════════════════════════════════════════════════════════════

  void _onGameStateChanged() {
    if (!mounted) return;
    final phase = _gp.phase;
    if (phase == _trackedPhase) return;
    final prev = _trackedPhase;
    _trackedPhase = phase;

    if (phase == RacePhase.penalty) {
      _startPenaltyEffects();
    } else if (phase == RacePhase.results) {
      _navigateToResults();
    } else if (phase == RacePhase.racing && prev == RacePhase.penalty) {
      // Handled inside _startPenaltyEffects
    }
  }

  // ══════════════════════════════════════════════════════════════════
  //  Answer handling
  // ══════════════════════════════════════════════════════════════════

  Future<void> _onAnswer(String option) async {
    if (_inputLocked || _gp.phase != RacePhase.racing) return;
    setState(() {
      _lastSelectedOption = option;
      _inputLocked = true;
    });

    final wasCorrect = option == _gp.currentQuestion?.correctOption;
    await _gp.submitAnswer(option);

    if (!mounted) return;

    if (wasCorrect) {
      _applyBoostEffect();
      setState(() {
        _inputLocked = false;
        _lastSelectedOption = null;
      });
    }
  }

  // ══════════════════════════════════════════════════════════════════
  //  Effects
  // ══════════════════════════════════════════════════════════════════

  void _applyBoostEffect() {
    setState(() => _roadSpeedPx = _kBoostSpeed);
    _boostTimer?.cancel();
    _boostTimer = Timer(Duration(milliseconds: _kBoostMs), () {
      if (mounted) setState(() => _roadSpeedPx = _kNormalSpeed);
    });
    _showOverlay(AppColors.correctFeedback.withAlpha(40), 350);
  }

  void _startPenaltyEffects() {
    setState(() {
      _roadSpeedPx      = _kSlowSpeed;
      _penaltySeconds  += _kPenaltyAddS;
      _inputLocked      = true;
      _penaltyCountdown = _kPenaltyHoldS;
      // Penalty drift lurch: car lurches sideways on puncture
      final lurchDir   = _currentDrift >= 0 ? 1.0 : -1.0;
      _currentDrift    = lurchDir * 0.25;
      _currentLateralOffset =
          (_currentLateralOffset - lurchDir * 15.0).clamp(-20.0, 20.0);
    });

    _shakeCtrl.forward(from: 0);
    _showOverlay(AppColors.wrongFeedback.withAlpha(60), 600);

    _penaltyCountdownTimer?.cancel();
    _penaltyCountdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() {
        _penaltyCountdown--;
        if (_penaltyCountdown <= 0) t.cancel();
      });
    });

    _penaltyResumeTimer?.cancel();
    _penaltyResumeTimer = Timer(Duration(seconds: _kPenaltyHoldS), () {
      if (!mounted) return;
      _gp.resumeAfterPenalty();
      setState(() {
        _roadSpeedPx        = _kNormalSpeed;
        _inputLocked        = false;
        _lastSelectedOption = null;
      });
    });
  }

  void _showOverlay(Color color, int durationMs) {
    _overlayTimer?.cancel();
    setState(() => _overlayColor = color);
    _overlayTimer = Timer(Duration(milliseconds: durationMs), () {
      if (mounted) setState(() => _overlayColor = null);
    });
  }

  void _navigateToResults() {
    _penaltyResumeTimer?.cancel();
    _penaltyCountdownTimer?.cancel();
    _gp.recordDisplayTime(_elapsedSeconds + _penaltySeconds);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const ResultsScreen()),
        );
      }
    });
  }

  // ══════════════════════════════════════════════════════════════════
  //  Build
  // ══════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final gp = context.watch<GameProvider>();
    final q  = gp.currentQuestion;
    if (q == null) return const SizedBox.shrink();

    final isPenalty      = gp.phase == RacePhase.penalty;
    final stage          = gp.currentStage;
    final roadH          = MediaQuery.of(context).size.height * 0.40;
    final stageBodyColor = switch (stage?.id) {
      2 => AppColors.uk,
      3 => AppColors.france,
      _ => AppColors.primary,
    };

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            // ── HUD ──────────────────────────────────────────────
            _RaceHud(
              displaySeconds: _elapsedSeconds + _penaltySeconds,
              wrongAnswers:   gp.wrongAnswers,
              stageName:      stage?.name ?? '',
              stageFlag:      stage?.flagEmoji ?? '',
              penaltyActive:  isPenalty,
              countdown:      isPenalty ? _penaltyCountdown : 0,
            ),
            // ── Road + Car ────────────────────────────────────────
            SizedBox(
              height: roadH,
              child: AnimatedBuilder(
                animation: _shakeAnim,
                builder: (_, child) => Transform.translate(
                  offset: Offset(_shakeAnim.value, 0),
                  child: child,
                ),
                child: Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    // Scrolling road
                    Positioned.fill(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: _RoadPainter(
                            offset:        _roadOffset,
                            curvePhase:    _totalDistance / 150.0,
                            stageId:       stage?.id ?? 1,
                            smokeParticles: _smokeParticles,
                            lateralOffset:  _currentLateralOffset,
                          ),
                        ),
                      ),
                    ),
                    // Feedback flash overlay
                    if (_overlayColor != null)
                      Positioned.fill(
                        child: ColoredBox(color: _overlayColor!),
                      ),
                    // Car (drifts laterally, rotates on corners)
                    Positioned(
                      bottom: 14,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Transform.translate(
                          offset: Offset(_currentLateralOffset, 0),
                          child: SizedBox(
                            width: 62,
                            height: 100,
                            child: CustomPaint(
                              painter: _CarPainter(
                                bodyColor:  isPenalty
                                    ? AppColors.wrongFeedback
                                    : stageBodyColor,
                                driftAngle: _currentDrift,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Penalty banner
                    if (isPenalty)
                      Positioned(
                        top: 10,
                        left: 16,
                        right: 16,
                        child: _PenaltyBanner(
                          countdown:   _penaltyCountdown,
                          correctText: q.correctText,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            // ── Question card ─────────────────────────────────────
            Expanded(
              child: _QuestionCard(
                key:                ValueKey(q.id),
                question:           q,
                hintRevealed:       gp.hintRevealed || isPenalty,
                isPenalty:          isPenalty,
                inputLocked:        _inputLocked,
                lastSelectedOption: _lastSelectedOption,
                onAnswer:           _onAnswer,
                onHint:             gp.revealHint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  Road CustomPainter
// ════════════════════════════════════════════════════════════════════

class _RoadPainter extends CustomPainter {
  final double               offset;
  final double               curvePhase;
  final int                  stageId;
  final List<_SmokeParticle> smokeParticles;
  final double               lateralOffset;

  // ── Stage palette ───────────────────────────────────────────────────
  static const _kGreeceGrass = Color(0xFF8D6E3A); // dry dusty yellow-grey
  static const _kGreeceRoad  = Color(0xFFBAA898); // dusty light-grey gravel

  static const _kUkGrass = Color(0xFF2E5E30); // deep green
  static const _kUkRoad  = Color(0xFF1C1C1C); // dark wet tarmac

  static const _kFranceGrass = Color(0xFF8A9898); // grey-white snowy verge
  static const _kFranceRoad  = Color(0xFF5A606E); // medium grey tarmac

  static const _kCurbRed   = Color(0xFFE53935);
  static const _kCurbWhite = Colors.white;

  static const double _curbW   = 8.0;
  static const double _dashLen = 36.0;

  _RoadPainter({
    required this.offset,
    required this.curvePhase,
    required this.stageId,
    required this.smokeParticles,
    required this.lateralOffset,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final t = curvePhase;

    final shift = _curveOffset(t);

    // Stage colours
    final Color grassColor = switch (stageId) {
      1 => _kGreeceGrass,
      2 => _kUkGrass,
      _ => _kFranceGrass,
    };
    final Color roadColor = switch (stageId) {
      1 => _kGreeceRoad,
      2 => _kUkRoad,
      _ => _kFranceRoad,
    };

    // Road geometry: 55 % width, perspective taper
    final double roadW       = w * 0.55;
    final double topWidth    = roadW * 0.75;
    final double bottomWidth = roadW;

    // Bottom centre follows full shift; top centre at 30 % (vanishing point)
    final double centerX    = w / 2 + shift;
    final double topCenterX = w / 2 + shift * 0.30;

    final bL = Offset(centerX    - bottomWidth / 2, h);
    final bR = Offset(centerX    + bottomWidth / 2, h);
    final tL = Offset(topCenterX - topWidth    / 2, 0);
    final tR = Offset(topCenterX + topWidth    / 2, 0);

    // ── Grass / terrain (full canvas — strict top-down view) ────────
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = grassColor);

    // ── Road surface (trapezoid) ────────────────────────────────────
    final roadPath = Path()
      ..moveTo(tL.dx, tL.dy)
      ..lineTo(tR.dx, tR.dy)
      ..lineTo(bR.dx, bR.dy)
      ..lineTo(bL.dx, bL.dy)
      ..close();
    canvas.drawPath(roadPath, Paint()..color = roadColor);

    // ── France: snow patches on road edges ──────────────────────────
    if (stageId == 3) _drawSnowPatches(canvas, tL, tR, bL, bR, h);

    // ── Curbs ────────────────────────────────────────────────────────
    final scrollPx = offset * _kStripePitch;
    _drawTrapCurb(canvas, h, tL, bL, scrollPx, invert: false);
    _drawTrapCurb(canvas, h, tR, bR, scrollPx, invert: true);

    // ── Centre dashes ────────────────────────────────────────────────
    _drawCenterDashes(
        canvas, h, Offset(topCenterX, 0), Offset(centerX, h), scrollPx);

    // ── Curve direction indicator ────────────────────────────────────
    final derivative   = _curveOffset(t) - _curveOffset(t - 0.016);
    final arrowOpacity = (derivative.abs() * 3.0).clamp(0.0, 1.0);
    if (arrowOpacity > 0.05) {
      _drawCurveArrow(canvas, h, bL, bR, derivative < 0, arrowOpacity);
    }

    // ── Smoke particles at car rear ──────────────────────────────────
    final carRearY   = h - 20.0;
    final carCenterX = w / 2 + lateralOffset;
    for (final p in smokeParticles) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(carCenterX + p.xOffset, carRearY),
          width:  p.radius * 2.0,
          height: p.radius * 1.2,
        ),
        Paint()..color = Colors.white.withAlpha((p.opacity * 140).round()),
      );
    }

    // ── Vignette ─────────────────────────────────────────────────────
    _drawVignette(canvas, w, h);
  }

  void _drawSnowPatches(Canvas canvas,
      Offset tL, Offset tR, Offset bL, Offset bR, double h) {
    final snowP = Paint()..color = Colors.white.withAlpha(100);
    const patches = [
      (0.08, 0.55, 20.0, 7.0),
      (0.04, 0.30, 14.0, 5.0),
      (0.88, 0.42, 18.0, 6.0),
      (0.94, 0.68, 12.0, 5.0),
      (0.06, 0.78, 10.0, 4.0),
    ];
    for (final (fx, fy, rw, rh) in patches) {
      final xL = tL.dx + (bL.dx - tL.dx) * fy;
      final xR = tR.dx + (bR.dx - tR.dx) * fy;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(xL + (xR - xL) * fx, h * fy),
          width: rw, height: rh,
        ),
        snowP,
      );
    }
  }

  // ── Curve direction indicator ────────────────────────────────────────

  void _drawCurveArrow(Canvas canvas, double h,
      Offset bL, Offset bR, bool goingLeft, double opacity) {
    final p = Paint()
      ..color = const Color(0xFF2196F3).withAlpha((opacity * 190).round())
      ..style = PaintingStyle.fill;
    final y = h * 0.68;
    if (goingLeft) {
      _drawArrow(canvas, Offset(bL.dx - 20, y), true,  p);
    } else {
      _drawArrow(canvas, Offset(bR.dx + 20, y), false, p);
    }
  }

  void _drawArrow(Canvas canvas, Offset c, bool pointLeft, Paint p) {
    final d = pointLeft ? -1.0 : 1.0;
    final path = Path()
      ..moveTo(c.dx + d * 10, c.dy)
      ..lineTo(c.dx - d *  6, c.dy -  7)
      ..lineTo(c.dx - d *  6, c.dy +  7)
      ..close();
    canvas.drawPath(path, p);
  }

  // ── Road details ─────────────────────────────────────────────────────

  void _drawTrapCurb(Canvas canvas, double h,
      Offset top, Offset bottom, double scrollPx, {required bool invert}) {
    const segH   = 20.0;
    const period = segH * 2;
    final phase  = scrollPx % period;
    final redP   = Paint()..color = _kCurbRed;
    final whiteP = Paint()..color = _kCurbWhite;

    final n        = (h / segH).ceil() + 2;
    final startSeg = -(phase / segH).ceil();

    for (var i = startSeg; i < n; i++) {
      final y0   = i * segH + segH - phase;
      final y1   = y0 + segH;
      final top0 = y0.clamp(0.0, h);
      final bot0 = y1.clamp(0.0, h);
      if (bot0 <= top0) continue;

      final t0 = top0 / h;
      final t1 = bot0 / h;
      final x0 = top.dx + (bottom.dx - top.dx) * t0;
      final x1 = top.dx + (bottom.dx - top.dx) * t1;
      const cw = _curbW;

      final path = Path()
        ..moveTo(x0, top0)
        ..lineTo(x0 + (invert ? cw : -cw), top0)
        ..lineTo(x1 + (invert ? cw : -cw), bot0)
        ..lineTo(x1, bot0)
        ..close();
      final isRed = ((i + (invert ? 1 : 0)) % 2 == 0);
      canvas.drawPath(path, isRed ? redP : whiteP);
    }
  }

  void _drawCenterDashes(Canvas canvas, double h,
      Offset top, Offset bottom, double scrollPx) {
    final p = Paint()
      ..color      = AppColors.roadLine
      ..strokeWidth = 4.0
      ..strokeCap  = StrokeCap.butt;

    var yStart = -_kStripePitch + scrollPx % _kStripePitch;
    while (yStart < h) {
      final y0 = yStart.clamp(0.0, h);
      final y1 = (yStart + _dashLen).clamp(0.0, h);
      if (y1 > y0) {
        final t0 = y0 / h;
        final t1 = y1 / h;
        final x0 = top.dx + (bottom.dx - top.dx) * t0;
        final x1 = top.dx + (bottom.dx - top.dx) * t1;
        canvas.drawLine(Offset(x0, y0), Offset(x1, y1), p);
      }
      yStart += _kStripePitch;
    }
  }

  void _drawVignette(Canvas canvas, double w, double h) {
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.78, w, h * 0.22),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomCenter,
          end:   Alignment.topCenter,
          colors: [Color(0x88000000), Color(0x00000000)],
        ).createShader(Rect.fromLTWH(0, h * 0.78, w, h * 0.22)),
    );
  }

  @override
  bool shouldRepaint(_RoadPainter old) =>
      old.offset              != offset              ||
      old.curvePhase          != curvePhase          ||
      old.stageId             != stageId             ||
      old.lateralOffset       != lateralOffset       ||
      old.smokeParticles.length != smokeParticles.length;
}

// ════════════════════════════════════════════════════════════════════
//  Car CustomPainter  (top-down, rear-facing viewer)
//  Canvas orientation: top = front of car (toward horizon)
//                     bottom = rear of car (toward player)
// ════════════════════════════════════════════════════════════════════

class _CarPainter extends CustomPainter {
  final Color  bodyColor;
  final double driftAngle; // radians, clamped ±0.28

  const _CarPainter({required this.bodyColor, required this.driftAngle});

  @override
  void paint(Canvas canvas, Size size) {
    final w  = size.width;
    final h  = size.height;

    // Drift rotation around car centre
    canvas.save();
    canvas.translate(w / 2, h / 2);
    canvas.rotate(driftAngle);
    canvas.translate(-w / 2, -h / 2);

    final bodyP   = Paint()..color = bodyColor;
    final darkP   = Paint()..color = const Color(0xFF1A1A1A);
    final glassP  = Paint()..color = const Color(0xFF80DEEA).withAlpha(200);
    final accentP = Paint()..color = AppColors.accent;
    final wheelP  = Paint()..color = const Color(0xFF212121);
    final rimP    = Paint()..color = const Color(0xFFBDBDBD);
    final hubP    = Paint()..color = const Color(0xFF424242);

    void drawWheel(Rect r) {
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(5)), wheelP);
      canvas.drawOval(r.deflate(r.width * 0.18), rimP);
      canvas.drawOval(r.deflate(r.width * 0.38), hubP);
    }

    // ── Drop shadow ───────────────────────────────────────────────
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(w * 0.5, h * 0.56), width: w * 0.78, height: h * 0.34),
      Paint()..color = Colors.black.withAlpha(55),
    );

    // ── Wheel arch flares (behind body) ──────────────────────────
    final archP = Paint()..color = Color.lerp(bodyColor, Colors.black, 0.18)!;
    final rwW = w * 0.28;
    final rwH = h * 0.17;
    canvas.drawOval(Rect.fromLTWH(-rwW * 0.42, h * 0.645, rwW * 1.35, rwH * 1.25), archP);
    canvas.drawOval(Rect.fromLTWH(w - rwW * 0.93, h * 0.645, rwW * 1.35, rwH * 1.25), archP);
    final fwW = w * 0.23;
    final fwH = h * 0.14;
    canvas.drawOval(Rect.fromLTWH(-fwW * 0.38, h * 0.100, fwW * 1.28, fwH * 1.22), archP);
    canvas.drawOval(Rect.fromLTWH(w - fwW * 0.90, h * 0.100, fwW * 1.28, fwH * 1.22), archP);

    // ── Rear wheels ───────────────────────────────────────────────
    drawWheel(Rect.fromLTWH(-rwW * 0.28, h * 0.665, rwW, rwH));
    drawWheel(Rect.fromLTWH(w - rwW * 0.72, h * 0.665, rwW, rwH));

    // ── Front wheels ─────────────────────────────────────────────
    drawWheel(Rect.fromLTWH(-fwW * 0.22, h * 0.112, fwW, fwH));
    drawWheel(Rect.fromLTWH(w - fwW * 0.78, h * 0.112, fwW, fwH));

    // ── Body ──────────────────────────────────────────────────────
    final body = Path()
      ..moveTo(w * 0.24, h * 0.02)
      ..lineTo(w * 0.76, h * 0.02)
      ..lineTo(w * 0.90, h * 0.28)
      ..lineTo(w * 0.92, h * 0.62)
      ..lineTo(w * 0.08, h * 0.62)
      ..lineTo(w * 0.10, h * 0.28)
      ..close();
    canvas.drawPath(body, bodyP);

    // ── Front spoiler bar ─────────────────────────────────────────
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.10, h * 0.00, w * 0.80, h * 0.038),
        const Radius.circular(2)),
      darkP);

    // ── Hood scoop ────────────────────────────────────────────────
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.38, h * 0.07, w * 0.24, h * 0.08),
        const Radius.circular(3)),
      Paint()..color = const Color(0xFF111111));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.41, h * 0.09, w * 0.18, h * 0.04),
        const Radius.circular(2)),
      Paint()..color = Colors.black);

    // ── Windscreen ────────────────────────────────────────────────
    final windPath = Path()
      ..moveTo(w * 0.29, h * 0.05)
      ..lineTo(w * 0.71, h * 0.05)
      ..lineTo(w * 0.67, h * 0.24)
      ..lineTo(w * 0.33, h * 0.24)
      ..close();
    canvas.drawPath(windPath, glassP);

    // ── Roof / cockpit ────────────────────────────────────────────
    final roofPath = Path()
      ..moveTo(w * 0.31, h * 0.24)
      ..lineTo(w * 0.69, h * 0.24)
      ..lineTo(w * 0.72, h * 0.50)
      ..lineTo(w * 0.28, h * 0.50)
      ..close();
    canvas.drawPath(
        roofPath, Paint()..color = Color.lerp(bodyColor, Colors.black, 0.30)!);

    // ── Rally number plate ("08") ─────────────────────────────────
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.34, h * 0.295, w * 0.32, h * 0.145),
        const Radius.circular(3)),
      Paint()..color = Colors.white);
    final tp = TextPainter(
      text: const TextSpan(
        text: '08',
        style: TextStyle(
          color: Colors.black, fontSize: 13,
          fontWeight: FontWeight.w900, letterSpacing: 1.0),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(w * 0.5 - tp.width / 2, h * 0.312));

    // ── Side mirrors ──────────────────────────────────────────────
    final mirrorP = Paint()..color = Color.lerp(bodyColor, Colors.black, 0.22)!;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.090, h * 0.08, w * 0.065, h * 0.048),
        const Radius.circular(2)),
      mirrorP);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.845, h * 0.08, w * 0.065, h * 0.048),
        const Radius.circular(2)),
      mirrorP);

    // ── Rear window ───────────────────────────────────────────────
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.32, h * 0.49, w * 0.36, h * 0.11),
        const Radius.circular(2)),
      Paint()..color = const Color(0xFF80DEEA).withAlpha(150));

    // ── Accent stripe ─────────────────────────────────────────────
    canvas.drawRect(
      Rect.fromLTWH(w * 0.09, h * 0.555, w * 0.82, h * 0.045),
      accentP);

    // ── Tail lights ───────────────────────────────────────────────
    final tlBaseP = Paint()..color = const Color(0xFFFF1744);
    final tlGlowP = Paint()..color = const Color(0xFFFF7070);
    canvas.drawRRect(RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.10, h * 0.600, w * 0.19, h * 0.052),
      const Radius.circular(2)), tlBaseP);
    canvas.drawRRect(RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.71, h * 0.600, w * 0.19, h * 0.052),
      const Radius.circular(2)), tlBaseP);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.168, h * 0.626), width: 8, height: 6),
      tlGlowP);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.832, h * 0.626), width: 8, height: 6),
      tlGlowP);

    // ── Rear bumper ───────────────────────────────────────────────
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.08, h * 0.652, w * 0.84, h * 0.072),
        const Radius.circular(4)),
      darkP);

    // ── Exhausts ─────────────────────────────────────────────────
    final exP = Paint()..color = const Color(0xFF616161);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.33, h * 0.744), width: 7, height: 5), exP);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.67, h * 0.744), width: 7, height: 5), exP);

    // ── Rear wing ────────────────────────────────────────────────
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.06, h * 0.754, w * 0.88, h * 0.038),
        const Radius.circular(3)),
      Paint()..color = const Color(0xFF1A1A1A));
    canvas.drawRect(
      Rect.fromLTWH(w * 0.060, h * 0.738, w * 0.052, h * 0.068), darkP);
    canvas.drawRect(
      Rect.fromLTWH(w * 0.888, h * 0.738, w * 0.052, h * 0.068), darkP);

    // ── Headlights ────────────────────────────────────────────────
    final hlP = Paint()..color = const Color(0xFFFFFFCC);
    canvas.drawRRect(RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.20, h * 0.00, w * 0.20, h * 0.032),
      const Radius.circular(2)), hlP);
    canvas.drawRRect(RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.60, h * 0.00, w * 0.20, h * 0.032),
      const Radius.circular(2)), hlP);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.285, h * 0.016), width: 8, height: 5),
      Paint()..color = Colors.white);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.715, h * 0.016), width: 8, height: 5),
      Paint()..color = Colors.white);

    canvas.restore();
  }

  @override
  bool shouldRepaint(_CarPainter old) =>
      old.bodyColor  != bodyColor ||
      old.driftAngle != driftAngle;
}

// ════════════════════════════════════════════════════════════════════
//  HUD
// ════════════════════════════════════════════════════════════════════

class _RaceHud extends StatelessWidget {
  final int    displaySeconds;
  final int    wrongAnswers;
  final String stageName;
  final String stageFlag;
  final bool   penaltyActive;
  final int    countdown;

  const _RaceHud({
    required this.displaySeconds,
    required this.wrongAnswers,
    required this.stageName,
    required this.stageFlag,
    required this.penaltyActive,
    required this.countdown,
  });

  String _fmt(int s) {
    final m   = s ~/ 60;
    final sec = s % 60;
    return '${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final timerColor =
        penaltyActive ? AppColors.wrongFeedback : AppColors.accent;

    return Container(
      color: AppColors.hudBackground,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          Text(stageFlag, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              stageName,
              style: const TextStyle(
                  color: AppColors.onSurface,
                  fontSize: 11,
                  fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: penaltyActive
                  ? AppColors.wrongFeedback.withAlpha(50)
                  : Colors.white12,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              penaltyActive
                  ? '${_fmt(displaySeconds)}  +$countdown s'
                  : _fmt(displaySeconds),
              style: TextStyle(
                color: timerColor,
                fontWeight: FontWeight.bold,
                fontSize: 16,
                letterSpacing: 1.0,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Row(
            children: List.generate(
              GameConstants.maxWrongsBeforeDnf,
              (i) => Padding(
                padding: const EdgeInsets.only(left: 2),
                child: Opacity(
                  opacity: i < wrongAnswers ? 1.0 : 0.20,
                  child: const Text('💥', style: TextStyle(fontSize: 15)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  Penalty banner
// ════════════════════════════════════════════════════════════════════

class _PenaltyBanner extends StatelessWidget {
  final int    countdown;
  final String correctText;

  const _PenaltyBanner({
    required this.countdown,
    required this.correctText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.wrongFeedback.withAlpha(230),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white30),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Text('💥  TYRE PUNCTURE!',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 13)),
              const Spacer(),
              Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                    color: Colors.white24, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Text(
                  '$countdown',
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '✓  $correctText',
            style: const TextStyle(color: Colors.white70, fontSize: 11),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  Question card
// ════════════════════════════════════════════════════════════════════

class _QuestionCard extends StatefulWidget {
  final Question              question;
  final bool                  hintRevealed;
  final bool                  isPenalty;
  final bool                  inputLocked;
  final String?               lastSelectedOption;
  final void Function(String) onAnswer;
  final VoidCallback           onHint;

  const _QuestionCard({
    super.key,
    required this.question,
    required this.hintRevealed,
    required this.isPenalty,
    required this.inputLocked,
    required this.lastSelectedOption,
    required this.onAnswer,
    required this.onHint,
  });

  @override
  State<_QuestionCard> createState() => _QuestionCardState();
}

class _QuestionCardState extends State<_QuestionCard> {
  late List<MapEntry<String, String>> _options;

  @override
  void initState() {
    super.initState();
    _options = widget.question.getShuffledOptions();
  }

  Color _btnBg(String originalKey) {
    if (!widget.isPenalty) return AppColors.surfaceCard;
    if (originalKey == widget.question.correctOption) {
      return AppColors.correctFeedback.withAlpha(55);
    }
    if (originalKey == widget.lastSelectedOption) {
      return AppColors.wrongFeedback.withAlpha(55);
    }
    return AppColors.surfaceCard;
  }

  Color _btnBorder(String originalKey) {
    if (!widget.isPenalty) return Colors.white24;
    if (originalKey == widget.question.correctOption) {
      return AppColors.correctFeedback;
    }
    if (originalKey == widget.lastSelectedOption) {
      return AppColors.wrongFeedback;
    }
    return Colors.white12;
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.question;
    return Container(
      color: AppColors.surfaceCard,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _DiffChip(difficulty: q.difficulty),
                const SizedBox(width: 6),
                _TopicChip(tag: q.topicTag),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              q.questionText,
              style: const TextStyle(
                  color: AppColors.onSurface,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  height: 1.35),
              textAlign: TextAlign.center,
            ),
            if (widget.hintRevealed) ...[
              const SizedBox(height: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.accent.withAlpha(22),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.accent.withAlpha(70)),
                ),
                child: Text(
                  '💡  ${q.hint}',
                  style: const TextStyle(
                      color: AppColors.accent,
                      fontSize: 12,
                      fontStyle: FontStyle.italic),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
            const SizedBox(height: 8),
            ..._options.map((e) {
              final originalKey = e.key;
              final text        = e.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: SizedBox(
                  height: 42,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _btnBg(originalKey),
                      foregroundColor: AppColors.onSurface,
                      side: BorderSide(color: _btnBorder(originalKey)),
                      alignment: Alignment.centerLeft,
                      padding:
                          const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                      elevation: 0,
                    ),
                    onPressed: widget.inputLocked
                        ? null
                        : () => widget.onAnswer(originalKey),
                    child: Text(
                      text,
                      style: const TextStyle(fontSize: 13),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              );
            }),
            if (!widget.hintRevealed && !widget.isPenalty)
              TextButton.icon(
                icon: const Icon(Icons.lightbulb_outline,
                    size: 14, color: AppColors.accent),
                label: const Text(
                  'Show Hint',
                  style: TextStyle(color: AppColors.accent, fontSize: 12),
                ),
                onPressed: widget.onHint,
                style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 0)),
              ),
            if (widget.isPenalty) ...[
              const SizedBox(height: 4),
              Text(
                q.explanation,
                style: const TextStyle(
                    color: Colors.white54, fontSize: 11, height: 1.4),
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Small utility chips ──────────────────────────────────────────────

class _DiffChip extends StatelessWidget {
  final int difficulty;
  const _DiffChip({required this.difficulty});

  @override
  Widget build(BuildContext context) {
    final label = switch (difficulty) {
      1 => 'Easy',
      2 => 'Medium',
      _ => 'Hard',
    };
    final color = switch (difficulty) {
      1 => AppColors.easy,
      2 => AppColors.medium,
      _ => AppColors.hard,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withAlpha(40),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(120)),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}

class _TopicChip extends StatelessWidget {
  final String tag;
  const _TopicChip({required this.tag});

  String _label(String t) =>
      t.replaceAll('_', ' ').split(' ').map((w) {
        if (w.isEmpty) return w;
        return '${w[0].toUpperCase()}${w.substring(1)}';
      }).join(' ');

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: Text(_label(tag),
          style: const TextStyle(color: Colors.white54, fontSize: 10)),
    );
  }
}
