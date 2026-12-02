import 'dart:math';
import 'package:flutter/material.dart';

// ── Circular FAB with water wave animation ─────────────────────────────────────

class WaterFab extends StatefulWidget {
  final VoidCallback? onPressed;
  final Widget child;
  final Color backgroundColor;
  final Color foregroundColor;
  final String? tooltip;

  const WaterFab({
    super.key,
    required this.onPressed,
    required this.child,
    this.backgroundColor = const Color(0xFF1565C0),
    this.foregroundColor = Colors.white,
    this.tooltip,
  });

  @override
  State<WaterFab> createState() => _WaterFabState();
}

class _WaterFabState extends State<WaterFab>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))
      ..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip ?? '',
      child: _shadow(
        const CircleBorder(),
        ClipOval(
          child: SizedBox(
            width: 56,
            height: 56,
            child: Stack(
              children: [
                Positioned.fill(child: ColoredBox(color: widget.backgroundColor)),
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _ctrl,
                    builder: (_, _) => CustomPaint(
                      painter: _WavePainter(phase: _ctrl.value),
                    ),
                  ),
                ),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: widget.onPressed,
                    customBorder: const CircleBorder(),
                    splashColor: Colors.white.withValues(alpha: 0.3),
                    highlightColor: Colors.white.withValues(alpha: 0.1),
                    child: Center(
                      child: IconTheme(
                        data: IconThemeData(
                            color: widget.foregroundColor, size: 24),
                        child: widget.child,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Extended FAB with water wave animation ─────────────────────────────────────

class WaterFabExtended extends StatefulWidget {
  final VoidCallback? onPressed;
  final Widget icon;
  final Widget label;
  final Color backgroundColor;
  final Color foregroundColor;

  const WaterFabExtended({
    super.key,
    required this.onPressed,
    required this.icon,
    required this.label,
    this.backgroundColor = const Color(0xFF1565C0),
    this.foregroundColor = Colors.white,
  });

  @override
  State<WaterFabExtended> createState() => _WaterFabExtendedState();
}

class _WaterFabExtendedState extends State<WaterFabExtended>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))
      ..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(16));
    return _shadow(
      const RoundedRectangleBorder(borderRadius: radius),
      ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            // Background + wave fill the Stack (sized by the Material child below)
            Positioned.fill(child: ColoredBox(color: widget.backgroundColor)),
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _ctrl,
                builder: (_, _) => CustomPaint(
                  painter: _WavePainter(phase: _ctrl.value),
                ),
              ),
            ),
            // The Material child drives the Stack's size
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: widget.onPressed,
                splashColor: Colors.white.withValues(alpha: 0.3),
                highlightColor: Colors.white.withValues(alpha: 0.1),
                child: SizedBox(
                  height: 48,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconTheme(
                          data: IconThemeData(
                              color: widget.foregroundColor, size: 18),
                          child: widget.icon,
                        ),
                        const SizedBox(width: 8),
                        DefaultTextStyle(
                          style: TextStyle(
                            color: widget.foregroundColor,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.3,
                          ),
                          child: widget.label,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Shared helpers ─────────────────────────────────────────────────────────────

Widget _shadow(ShapeBorder shape, Widget child) => PhysicalShape(
      clipper: ShapeBorderClipper(shape: shape),
      elevation: 6,
      color: Colors.transparent,
      shadowColor: Colors.black45,
      child: child,
    );

class _WavePainter extends CustomPainter {
  final double phase;
  const _WavePainter({required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    _wave(canvas, size, phase, 0.28, 0.13);
    _wave(canvas, size, phase * 0.65 + 0.35, 0.18, 0.09);
  }

  void _wave(Canvas canvas, Size size, double p, double opacity,
      double amplitudeRatio) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: opacity)
      ..style = PaintingStyle.fill;

    final path = Path();
    final w = size.width;
    final h = size.height;
    final level = h * 0.52;
    final amp = h * amplitudeRatio;
    final waveLen = w * 1.4;
    final dx = p * waveLen;

    path.moveTo(0, h);
    for (double x = 0; x <= w; x += 1) {
      final y = level + sin(((x + dx) / waveLen) * 2 * pi) * amp;
      path.lineTo(x, y);
    }
    path.lineTo(w, h);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.phase != phase;
}
