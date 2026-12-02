import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/providers/app_provider.dart';
import '../../core/models/order_model.dart';
import '../../core/models/container_model.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/widgets/status_chip.dart';
import '../../shared/widgets/gradient_header.dart';

class CustomerHome extends StatefulWidget {
  final int customerId;
  const CustomerHome({super.key, required this.customerId});

  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final customer = p.getCustomerById(widget.customerId);

    return Scaffold(
      body: Column(
        children: [
          GradientHeader(
            title: customer?.name ?? 'Customer',
            icon: Icons.person_rounded,
            actions: [
              HeaderIconButton(
                icon: Icons.logout_rounded,
                tooltip: 'Logout',
                onPressed: () {
                  context.read<AppProvider>().logout();
                  Navigator.of(context).popUntil((r) => r.isFirst);
                },
              ),
            ],
          ),
          Expanded(
            child: _index == 0
                ? _PlaceOrderView(customerId: widget.customerId)
                : _OrderHistoryView(customerId: widget.customerId),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.add_shopping_cart), label: 'Place Order'),
          NavigationDestination(
              icon: Icon(Icons.history), label: 'My Orders'),
        ],
      ),
    );
  }
}

class _PlaceOrderView extends StatefulWidget {
  final int customerId;
  const _PlaceOrderView({required this.customerId});

  @override
  State<_PlaceOrderView> createState() => _PlaceOrderViewState();
}

class _PlaceOrderViewState extends State<_PlaceOrderView> {
  ContainerType _containerType = ContainerType.slimGallon;
  PaymentStatus _paymentStatus = PaymentStatus.pending;
  bool _isUnscheduled = false;
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Icon(Icons.water_drop, size: 60, color: AppTheme.primary),
        const SizedBox(height: 8),
        const Text('Place a New Order',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 24),
        const Text('Container Type',
            style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...ContainerType.values.map((t) => RadioListTile<ContainerType>(
              title: Text(t.label),
              value: t,
              groupValue: _containerType,
              onChanged: (v) => setState(() => _containerType = v!),
            )),
        const SizedBox(height: 16),
        const Text('Payment', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        SegmentedButton<PaymentStatus>(
          segments: const [
            ButtonSegment(value: PaymentStatus.paid, label: Text('Pay Now')),
            ButtonSegment(
                value: PaymentStatus.pending, label: Text('Unpaid')),
          ],
          selected: {_paymentStatus},
          onSelectionChanged: (s) =>
              setState(() => _paymentStatus = s.first),
        ),
        const SizedBox(height: 16),
        CheckboxListTile(
          title: const Text('Unscheduled Pickup'),
          subtitle: const Text(
              'Request an immediate pickup outside the usual schedule'),
          value: _isUnscheduled,
          onChanged: (v) => setState(() => _isUnscheduled = v!),
          contentPadding: EdgeInsets.zero,
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton.icon(
            icon: _loading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.shopping_cart),
            label: const Text('Place Order'),
            onPressed: _loading
                ? null
                : () async {
                    setState(() => _loading = true);
                    await context.read<AppProvider>().addOrder(
                          OrderModel(
                            customerId: widget.customerId,
                            containerType: _containerType,
                            paymentStatus: _paymentStatus,
                            isUnscheduled: _isUnscheduled,
                            source: _isUnscheduled
                                ? OrderSource.unscheduled
                                : OrderSource.customerPortal,
                          ),
                        );
                    setState(() => _loading = false);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Order placed successfully!'),
                          backgroundColor: AppTheme.success,
                        ),
                      );
                    }
                  },
          ),
        ),
      ],
    );
  }
}

class _OrderHistoryView extends StatelessWidget {
  final int customerId;
  const _OrderHistoryView({required this.customerId});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final orders = p.getOrdersForCustomer(customerId);

    if (orders.isEmpty) {
      return const Center(child: Text('No orders yet'));
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: orders.length,
      itemBuilder: (_, i) {
        final o = orders[i];
        final rider = o.riderId != null ? p.getRiderById(o.riderId!) : null;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        DateFormat('EEEE, MMM dd yyyy').format(o.date),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    OrderStatusChip(status: o.status),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.water_drop,
                        size: 14, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text(o.containerType.label,
                        style: const TextStyle(fontSize: 13)),
                    const SizedBox(width: 16),
                    if (rider != null) ...[
                      Icon(Icons.delivery_dining,
                          size: 14, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Text(rider.name,
                          style: const TextStyle(fontSize: 13)),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    PaymentChip(status: o.paymentStatus),
                    if (o.isUnscheduled) ...[
                      const SizedBox(width: 8),
                      Chip(
                        label: const Text('Unscheduled',
                            style: TextStyle(
                                fontSize: 10, color: Colors.purple)),
                        backgroundColor:
                            Colors.purple.withValues(alpha: 0.1),
                        padding:
                            const EdgeInsets.symmetric(horizontal: 4),
                        materialTapTargetSize:
                            MaterialTapTargetSize.shrinkWrap,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
