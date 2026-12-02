import 'package:flutter/material.dart';
import '../../core/models/order_model.dart';
import '../theme/app_theme.dart';

class OrderTracker extends StatelessWidget {
  final OrderStatus status;

  const OrderTracker({super.key, required this.status});

  static const _steps = [
    _Step(label: 'Pending', icon: Icons.hourglass_empty),
    _Step(label: 'Picked Up', icon: Icons.local_shipping),
    _Step(label: 'Delivered', icon: Icons.check_circle),
  ];

  int get _currentIndex {
    switch (status) {
      case OrderStatus.pending:
        return 0;
      case OrderStatus.inTransit:
        return 1;
      case OrderStatus.delivered:
        return 2;
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = _currentIndex;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: List.generate(_steps.length * 2 - 1, (i) {
          // Connector lines sit at odd indices
          if (i.isOdd) {
            final stepIndex = i ~/ 2;
            final done = stepIndex < current;
            return Expanded(
              child: Container(
                height: 2,
                color: done ? AppTheme.success : Colors.grey[300],
              ),
            );
          }

          final stepIndex = i ~/ 2;
          final done = stepIndex < current;
          final active = stepIndex == current;
          final step = _steps[stepIndex];

          Color circleColor;
          Color iconColor;
          if (done) {
            circleColor = AppTheme.success;
            iconColor = Colors.white;
          } else if (active) {
            circleColor = _activeColor(status);
            iconColor = Colors.white;
          } else {
            circleColor = Colors.grey[200]!;
            iconColor = Colors.grey[400]!;
          }

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: active ? 40 : 32,
                height: active ? 40 : 32,
                decoration: BoxDecoration(
                  color: circleColor,
                  shape: BoxShape.circle,
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: circleColor.withValues(alpha: 0.4),
                            blurRadius: 8,
                            spreadRadius: 2,
                          )
                        ]
                      : null,
                ),
                child: Icon(
                  done ? Icons.check : step.icon,
                  color: iconColor,
                  size: active ? 20 : 16,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                step.label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight:
                      active ? FontWeight.bold : FontWeight.normal,
                  color: active
                      ? _activeColor(status)
                      : done
                          ? AppTheme.success
                          : Colors.grey[400],
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Color _activeColor(OrderStatus s) {
    switch (s) {
      case OrderStatus.pending:
        return AppTheme.warning;
      case OrderStatus.inTransit:
        return AppTheme.accent;
      case OrderStatus.delivered:
        return AppTheme.success;
    }
  }
}

class _Step {
  final String label;
  final IconData icon;
  const _Step({required this.label, required this.icon});
}
