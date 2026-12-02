import 'dart:math';
import 'package:flutter/material.dart';

/// A pull-to-refresh indicator themed around a growing / spinning water
/// droplet instead of the stock Material spinner. Drop-in replacement for
/// [RefreshIndicator] — same `onRefresh` + `child` contract.
class WaterRefreshIndicator extends StatefulWidget {
  final Future<void> Function() onRefresh;
  final Widget child;
  final Color color;

  const WaterRefreshIndicator({
    super.key,
    required this.onRefresh,
    required this.child,
    this.color = const Color(0xFF0277BD),
  });

  @override
  State<WaterRefreshIndicator> createState() => _WaterRefreshIndicatorState();
}

class _WaterRefreshIndicatorState extends State<WaterRefreshIndicator>
    with TickerProviderStateMixin {
  static const double _triggerDistance = 72;
  static const double _maxDistance = 100;

  double _dragOffset = 0;
  bool _dragging = false;
  bool _refreshing = false;

  late final AnimationController _spinCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  late final AnimationController _snapCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  );
  Animation<double>? _snapAnim;

  @override
  void dispose() {
    _spinCtrl.dispose();
    _snapCtrl.dispose();
    super.dispose();
  }

  bool _onNotification(ScrollNotification notification) {
    if (_refreshing) return false;

    if (notification is ScrollStartNotification) {
      if (notification.metrics.extentBefore == 0.0) _dragging = true;
    } else if (notification is ScrollUpdateNotification) {
      if (_dragging) {
        if (notification.metrics.extentBefore > 0.0) {
          // Scrolled away from the top mid-drag — cancel.
          _dragging = false;
          if (_dragOffset > 0) _snapBack();
        } else if (notification.scrollDelta != null) {
          setState(() {
            _dragOffset = (_dragOffset - notification.scrollDelta!)
                .clamp(0.0, _maxDistance);
          });
        }
      }
    } else if (notification is OverscrollNotification) {
      if (_dragging) {
        setState(() {
          _dragOffset = (_dragOffset - notification.overscroll / 2.0)
              .clamp(0.0, _maxDistance);
        });
      }
    } else if (notification is ScrollEndNotification && _dragging) {
      _dragging = false;
      if (_dragOffset >= _triggerDistance) {
        _startRefresh();
      } else if (_dragOffset > 0) {
        _snapBack();
      }
    }
    return false;
  }

  void _snapBack() {
    _snapAnim = Tween<double>(begin: _dragOffset, end: 0).animate(
        CurvedAnimation(parent: _snapCtrl, curve: Curves.easeOutCubic))
      ..addListener(() => setState(() => _dragOffset = _snapAnim!.value));
    _snapCtrl.forward(from: 0);
  }

  Future<void> _startRefresh() async {
    setState(() {
      _refreshing = true;
      _dragOffset = _triggerDistance;
    });
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) {
        setState(() => _refreshing = false);
        _snapBack();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_dragOffset / _triggerDistance).clamp(0.0, 1.0);
    return NotificationListener<ScrollNotification>(
      onNotification: _onNotification,
      child: Stack(
        children: [
          Transform.translate(
            offset: Offset(0, _dragOffset),
            child: widget.child,
          ),
          if (_dragOffset > 0.5)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: _dragOffset,
              child: Center(
                child: AnimatedBuilder(
                  animation: _spinCtrl,
                  builder: (_, _) => _WaterDrop(
                    progress: _refreshing ? null : progress,
                    refreshing: _refreshing,
                    spin: _spinCtrl.value,
                    color: widget.color,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WaterDrop extends StatelessWidget {
  final double? progress; // null while refreshing (indeterminate)
  final bool refreshing;
  final double spin; // loops 0..1
  final Color color;

  const _WaterDrop({
    required this.progress,
    required this.refreshing,
    required this.spin,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final p = progress ?? 1.0;
    final scale = refreshing ? 1.0 + sin(spin * 2 * pi) * 0.08 : 0.5 + p * 0.5;
    final angle = refreshing ? spin * 2 * pi : (1 - p) * -0.9;

    return SizedBox(
      width: 40,
      height: 40,
      child: CustomPaint(
        painter: _DropRingPainter(
          progress: refreshing ? null : p,
          spin: spin,
          color: color,
        ),
        child: Center(
          child: Transform.scale(
            scale: scale,
            child: Transform.rotate(
              angle: angle,
              child: Icon(Icons.water_drop_rounded, color: color, size: 18),
            ),
          ),
        ),
      ),
    );
  }
}

class _DropRingPainter extends CustomPainter {
  final double? progress; // null => indeterminate spinner arc
  final double spin;
  final Color color;

  const _DropRingPainter(
      {required this.progress, required this.spin, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 2;

    final track = Paint()
      ..color = color.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, track);

    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    if (progress != null) {
      final sweep = 2 * pi * progress!.clamp(0.0, 1.0);
      canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius), -pi / 2, sweep, false, arc);
    } else {
      final start = spin * 2 * pi;
      canvas.drawArc(Rect.fromCircle(center: center, radius: radius), start,
          pi * 1.2, false, arc);
    }
  }

  @override
  bool shouldRepaint(covariant _DropRingPainter old) =>
      old.progress != progress || old.spin != spin || old.color != color;
}
