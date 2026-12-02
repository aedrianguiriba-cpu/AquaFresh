import 'package:flutter/material.dart';
import '../../core/models/order_model.dart';
import '../theme/app_theme.dart';

class OrderStatusChip extends StatelessWidget {
  final OrderStatus status;
  const OrderStatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (status) {
      case OrderStatus.pending:
        color = AppTheme.warning;
        break;
      case OrderStatus.inTransit:
        color = AppTheme.accent;
        break;
      case OrderStatus.delivered:
        color = AppTheme.success;
        break;
    }
    return Chip(
      label: Text(status.label,
          style: const TextStyle(fontSize: 11, color: Colors.white)),
      backgroundColor: color,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}

class PaymentChip extends StatelessWidget {
  final PaymentStatus status;
  const PaymentChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final isPaid = status == PaymentStatus.paid;
    return Chip(
      label: Text(status.label,
          style: const TextStyle(fontSize: 11, color: Colors.white)),
      backgroundColor: isPaid ? AppTheme.success : AppTheme.danger,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}
