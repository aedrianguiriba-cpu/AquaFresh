import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/app_provider.dart';
import '../../../core/models/order_model.dart';
import '../../../core/models/container_model.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../../shared/widgets/gradient_header.dart';

class BillingScreen extends StatefulWidget {
  const BillingScreen({super.key});

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  int? _selectedCustomerId;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();

    return Scaffold(
      body: Column(
        children: [
          const GradientHeader(
              title: 'Billing Report',
              icon: Icons.receipt_long_outlined,
              showBackButton: true),
          Padding(
            padding: const EdgeInsets.all(16),
            child: DropdownButtonFormField<int>(
              decoration: const InputDecoration(
                  labelText: 'Select Customer', border: OutlineInputBorder()),
              value: _selectedCustomerId,
              items: [
                const DropdownMenuItem(
                    value: null, child: Text('— All Customers —')),
                ...p.customers.map((c) =>
                    DropdownMenuItem(value: c.id, child: Text(c.name))),
              ],
              onChanged: (v) => setState(() => _selectedCustomerId = v),
            ),
          ),
          Expanded(
            child: _selectedCustomerId == null
                ? _AllCustomersSummary()
                : _CustomerBilling(customerId: _selectedCustomerId!),
          ),
        ],
      ),
    );
  }
}

class _AllCustomersSummary extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final customers = p.customers;

    return ListView.builder(
      itemCount: customers.length,
      itemBuilder: (_, i) {
        final c = customers[i];
        final orders = p.getOrdersForCustomer(c.id!);
        final delivered = orders
            .where((o) => o.status == OrderStatus.delivered)
            .toList();
        final totalAmount =
            delivered.fold<double>(0, (sum, o) => sum + o.amount);
        final unpaidAmount = delivered
            .where((o) => o.paymentStatus == PaymentStatus.pending)
            .fold<double>(0, (sum, o) => sum + o.amount);
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor:
                  unpaidAmount > 0 ? AppTheme.danger : AppTheme.success,
              child: Text(c.name[0].toUpperCase(),
                  style: const TextStyle(color: Colors.white)),
            ),
            title: Text(c.name),
            subtitle: Text(
                '${orders.length} orders · ₱${totalAmount.toStringAsFixed(0)} total'),
            trailing: unpaidAmount > 0
                ? Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.danger.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                        '₱${unpaidAmount.toStringAsFixed(0)} unpaid',
                        style: const TextStyle(color: AppTheme.danger)),
                  )
                : const Icon(Icons.check_circle, color: AppTheme.success),
          ),
        );
      },
    );
  }
}

class _CustomerBilling extends StatelessWidget {
  final int customerId;
  const _CustomerBilling({required this.customerId});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final weeklyBilling = p.getWeeklyBilling(customerId);

    if (weeklyBilling.isEmpty) {
      return const Center(child: Text('No orders for this customer'));
    }

    final sortedWeeks = weeklyBilling.keys.toList()..sort();

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: sortedWeeks.length,
      itemBuilder: (_, i) {
        final week = sortedWeeks[sortedWeeks.length - 1 - i]; // newest first
        final orders = weeklyBilling[week]!;
        final weekTotal =
            orders.fold<double>(0, (sum, o) => sum + o.amount);
        final unpaidTotal = orders
            .where((o) => o.paymentStatus == PaymentStatus.pending)
            .fold<double>(0, (sum, o) => sum + o.amount);

        return Card(
          child: ExpansionTile(
            title: Text('Week: $week'),
            subtitle: Text(
                '${orders.length} orders · ₱${weekTotal.toStringAsFixed(0)}'),
            trailing: unpaidTotal > 0
                ? Chip(
                    label: Text('₱${unpaidTotal.toStringAsFixed(0)} unpaid'),
                    backgroundColor: AppTheme.danger.withValues(alpha: 0.1),
                    labelStyle: const TextStyle(color: AppTheme.danger),
                  )
                : const Icon(Icons.check_circle, color: AppTheme.success),
            children: orders
                .map((o) => ListTile(
                      dense: true,
                      title: Text(DateFormat('MMM dd').format(o.date)),
                      subtitle: Text(
                          '${o.containerType.label} × ${o.quantity}  ·  ₱${o.amount.toStringAsFixed(0)}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PaymentChip(status: o.paymentStatus),
                          if (o.paymentStatus == PaymentStatus.pending)
                            TextButton(
                              onPressed: () => context
                                  .read<AppProvider>()
                                  .updateOrderPayment(
                                      o, PaymentStatus.paid),
                              child: const Text('Pay',
                                  style: TextStyle(fontSize: 12)),
                            ),
                        ],
                      ),
                    ))
                .toList(),
          ),
        );
      },
    );
  }
}
