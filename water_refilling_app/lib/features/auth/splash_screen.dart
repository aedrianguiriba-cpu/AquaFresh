import 'dart:math';
import 'package:flutter/material.dart';

class SplashScreen extends StatefulWidget {
  final Future<void> Function() onLoad;
  final VoidCallback onDone;

  const SplashScreen({super.key, required this.onLoad, required this.onDone});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // Water rising from 0 → target fill
  late final AnimationController _riseCtrl;
  // Continuous wave phase
  late final AnimationController _waveCtrl;
  // Logo elastic scale-in
  late final AnimationController _logoCtrl;
  // Title + tagline fade-slide
  late final AnimationController _textCtrl;
  // Exit: water fills screen → white flash
  late final AnimationController _exitCtrl;

  bool _dataReady = false;
  bool _minTimeDone = false;
  bool _exiting = false;

  static const _targetFill = 0.56; // water rises to 56% of screen height

  @override
  void initState() {
    super.initState();
    _waveCtrl =
        AnimationController(vsync: this, duration: const Duration(seconds: 2))
          ..repeat();
    _riseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2800));
    _logoCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
    _textCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 650));
    _exitCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 650));

    _runSequence();
    _runLoad();
  }

  Future<void> _runSequence() async {
    // Start a 5-second minimum timer in parallel with the animations
    final minTimer = Future.delayed(const Duration(seconds: 5));

    _riseCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 700));
    _logoCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 550));
    _textCtrl.forward();

    // Block until the full 5 seconds have elapsed from the start
    await minTimer;
    _minTimeDone = true;
    _tryExit();
  }

  Future<void> _runLoad() async {
    try {
      await widget.onLoad();
    } catch (_) {
      // caller handles errors via onDone → _Bootstrapper error state
    }
    _dataReady = true;
    _tryExit();
  }

  void _tryExit() {
    if (!_dataReady || !_minTimeDone || _exiting) return;
    _exiting = true;
    _exitCtrl.forward().then((_) {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _riseCtrl.dispose();
    _waveCtrl.dispose();
    _logoCtrl.dispose();
    _textCtrl.dispose();
    _exitCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge(
            [_riseCtrl, _waveCtrl, _logoCtrl, _textCtrl, _exitCtrl]),
        builder: (_, _) {
          final rise =
              CurvedAnimation(parent: _riseCtrl, curve: Curves.easeInOut).value;
          final exit =
              CurvedAnimation(parent: _exitCtrl, curve: Curves.easeIn).value;
          final logoScale =
              CurvedAnimation(parent: _logoCtrl, curve: Curves.elasticOut)
                  .value
                  .clamp(0.0, 1.6);
          final logoOpacity = _logoCtrl.value.clamp(0.0, 1.0);
          final text =
              CurvedAnimation(parent: _textCtrl, curve: Curves.easeOut).value;

          // Water height: rises normally, then surges to 100% on exit
          final waterH =
              size.height * (_targetFill * rise + exit * (1 - _targetFill * rise));

          // White overlay starts at 60% of exit animation
          final whiteOpacity = ((exit - 0.55) / 0.45).clamp(0.0, 1.0);

          return Stack(
            children: [
              // ── Dark background ───────────────────────────────────
              const _Background(),

              // ── Rising water body ─────────────────────────────────
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: waterH.clamp(0, size.height),
                child: Stack(
                  children: [
                    // Water gradient fill
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFF1A6DB5), Color(0xFF082F6B)],
                        ),
                      ),
                    ),
                    // Shimmer layer
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            Colors.white.withValues(alpha: 0.04),
                            Colors.white.withValues(alpha: 0.10),
                            Colors.white.withValues(alpha: 0.04),
                          ],
                        ),
                      ),
                    ),
                    // Wave surface painter
                    CustomPaint(
                      painter: _WaveSurfacePainter(phase: _waveCtrl.value),
                      size: Size.infinite,
                    ),
                  ],
                ),
              ),

              // ── Particle bubbles ──────────────────────────────────
              if (rise > 0.1)
                _Bubbles(riseCtrl: _riseCtrl, waveCtrl: _waveCtrl),

              // ── White exit flash ──────────────────────────────────
              if (whiteOpacity > 0)
                Positioned.fill(
                  child: ColoredBox(
                      color: Colors.white.withValues(alpha: whiteOpacity)),
                ),

              // ── Brand content ─────────────────────────────────────
              Positioned(
                top: size.height * 0.09,
                left: 0,
                right: 0,
                child: Column(
                  children: [
                    // Glow ring + icon
                    Transform.scale(
                      scale: logoScale,
                      child: Opacity(
                        opacity: logoOpacity,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Outer glow ring
                            Container(
                              width: 112,
                              height: 112,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  width: 1,
                                ),
                                gradient: RadialGradient(
                                  colors: [
                                    Colors.white.withValues(alpha: 0.08),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                            // Inner circle
                            Container(
                              width: 82,
                              height: 82,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withValues(alpha: 0.14),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.30),
                                  width: 1.5,
                                ),
                              ),
                              child: const Icon(
                                Icons.water_drop,
                                size: 44,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 26),

                    // App name
                    Opacity(
                      opacity: text,
                      child: Transform.translate(
                        offset: Offset(0, 18 * (1 - text)),
                        child: const Text(
                          'AquaFresh',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2.0,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Tagline
                    Opacity(
                      opacity: ((text - 0.4) / 0.6).clamp(0.0, 1.0),
                      child: Text(
                        'WATER REFILLING SYSTEM',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.50),
                          fontSize: 10.5,
                          letterSpacing: 3.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Thin accent line
                    Opacity(
                      opacity: ((text - 0.6) / 0.4).clamp(0.0, 1.0),
                      child: Container(
                        width: 40,
                        height: 1.5,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(1),
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              Colors.white.withValues(alpha: 0.6),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Loading dots ──────────────────────────────────────
              if (exit < 0.3)
                Positioned(
                  bottom: size.height * 0.10,
                  left: 0,
                  right: 0,
                  child: _LoadingDots(ctrl: _waveCtrl),
                ),
            ],
          );
        },
      ),
    );
  }
}

// ── Background ────────────────────────────────────────────────────────────────

class _Background extends StatelessWidget {
  const _Background();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF071525), Color(0xFF0E2240)],
        ),
      ),
    );
  }
}

// ── Wave surface painter ──────────────────────────────────────────────────────

class _WaveSurfacePainter extends CustomPainter {
  final double phase;
  const _WaveSurfacePainter({required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    _wave(canvas, size, phase, 0.22, 0.065);
    _wave(canvas, size, phase * 0.62 + 0.38, 0.14, 0.042);
  }

  void _wave(Canvas canvas, Size size, double p, double opacity, double ampRatio) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: opacity)
      ..style = PaintingStyle.fill;

    final path = Path();
    final amp = size.height * ampRatio;
    final waveLen = size.width * 1.5;
    final dx = p * waveLen;

    path.moveTo(0, size.height);
    for (double x = 0; x <= size.width; x += 2) {
      final y = amp + sin(((x + dx) / waveLen) * 2 * pi) * amp;
      path.lineTo(x, y);
    }
    path.lineTo(size.width, size.height);
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_WaveSurfacePainter old) => old.phase != phase;
}

// ── Floating bubbles ──────────────────────────────────────────────────────────

class _Bubbles extends StatelessWidget {
  final AnimationController riseCtrl;
  final AnimationController waveCtrl;
  const _Bubbles({required this.riseCtrl, required this.waveCtrl});

  static final _specs = [
    (x: 0.12, size: 6.0, speed: 1.0, delay: 0.0),
    (x: 0.28, size: 4.0, speed: 1.4, delay: 0.3),
    (x: 0.45, size: 8.0, speed: 0.8, delay: 0.1),
    (x: 0.60, size: 5.0, speed: 1.2, delay: 0.5),
    (x: 0.75, size: 7.0, speed: 1.0, delay: 0.2),
    (x: 0.88, size: 4.0, speed: 1.6, delay: 0.4),
  ];

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    return AnimatedBuilder(
      animation: Listenable.merge([riseCtrl, waveCtrl]),
      builder: (_, _) {
        final waterH =
            screenSize.height * 0.56 * riseCtrl.value;
        return Stack(
          children: _specs.map((s) {
            final t = ((waveCtrl.value * s.speed - s.delay) % 1.0);
            final bubbleY = screenSize.height - waterH + waterH * (1 - t);
            final opacity = (t < 0.1
                    ? t / 0.1
                    : t > 0.85
                        ? (1 - t) / 0.15
                        : 1.0) *
                0.35;
            return Positioned(
              left: screenSize.width * s.x,
              top: bubbleY.clamp(0, screenSize.height - s.size),
              child: Opacity(
                opacity: opacity.clamp(0.0, 1.0),
                child: Container(
                  width: s.size,
                  height: s.size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.8),
                        width: 1),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

// ── Loading dots ──────────────────────────────────────────────────────────────

class _LoadingDots extends StatelessWidget {
  final AnimationController ctrl;
  const _LoadingDots({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ctrl,
      builder: (_, _) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(3, (i) {
            final phase = ctrl.value * 2 * pi + i * (2 * pi / 3);
            final bounce = (sin(phase) + 1) / 2; // 0 → 1
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 5),
              width: 6,
              height: 6,
              transform: Matrix4.translationValues(0, -10 * bounce, 0),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white
                    .withValues(alpha: 0.35 + 0.55 * bounce),
              ),
            );
          }),
        );
      },
    );
  }
}
