import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/app_provider.dart';
import '../../../core/models/order_model.dart';
import '../../../core/models/container_model.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../../shared/widgets/order_tracker.dart';
import '../../../shared/widgets/water_fab.dart';
import '../../../shared/widgets/gradient_header.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  static const _tabs = [
    (label: 'All',       icon: Icons.list_alt_rounded,        statuses: <OrderStatus>[],           color: Color(0xFF1A2332)),
    (label: 'Pending',   icon: Icons.hourglass_empty_rounded, statuses: [OrderStatus.pending],     color: AppTheme.warning),
    (label: 'Picked Up', icon: Icons.local_shipping_rounded,  statuses: [OrderStatus.inTransit],   color: AppTheme.accent),
    (label: 'Delivered', icon: Icons.check_circle_outline,    statuses: [OrderStatus.delivered],   color: AppTheme.success),
  ];

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
    _tab.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final all = p.orders;

    return Scaffold(
      floatingActionButton: WaterFabExtended(
        onPressed: () => _showAddOrderDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('New Order'),
      ),
      body: Column(
        children: [
          const GradientHeader(title: 'Orders', icon: Icons.list_alt_rounded),
          // ── Pill tab bar ──────────────────────────────────────────────
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(_tabs.length, (i) {
                  final t = _tabs[i];
                  final selected = _tab.index == i;
                  final count = t.statuses.isEmpty
                      ? all.length
                      : all.where((o) => t.statuses.contains(o.status)).length;
                  return Padding(
                    padding: EdgeInsets.only(right: i < _tabs.length - 1 ? 8 : 0),
                    child: _PillTab(
                      label: t.label,
                      icon: t.icon,
                      count: count,
                      color: t.color,
                      selected: selected,
                      onTap: () => _tab.animateTo(i),
                    ),
                  );
                }),
              ),
            ),
          ),
          const Divider(height: 1, color: Color(0xFFEAEEF2)),

          // ── Content ───────────────────────────────────────────────────
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: _tabs.map((t) {
                final orders = t.statuses.isEmpty
                    ? all
                    : all.where((o) => t.statuses.contains(o.status)).toList();
                if (orders.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.inbox_outlined,
                            size: 52, color: Colors.grey[300]),
                        const SizedBox(height: 12),
                        Text('No ${t.label.toLowerCase()} orders',
                            style: TextStyle(
                                color: Colors.grey[400], fontSize: 14)),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: orders.length,
                  itemBuilder: (_, i) => _OrderCard(order: orders[i]),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddOrderDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => const _AddOrderSheet(),
    );
  }
}

class _PillTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final int count;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _PillTab({
    required this.label,
    required this.icon,
    required this.count,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? color : Colors.grey.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 14,
                color: selected ? Colors.white : Colors.grey[500]),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                color: selected ? Colors.white : Colors.grey[600],
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 7),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.25)
                      : color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: selected ? Colors.white : color,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OrderCard extends StatefulWidget {
  final OrderModel order;
  const _OrderCard({required this.order});

  @override
  State<_OrderCard> createState() => _OrderCardState();
}

class _OrderCardState extends State<_OrderCard> {
  bool _expanded = false;

  OrderModel get order => widget.order;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final customer = p.getCustomerById(order.customerId);
    final rider = order.riderId != null ? p.getRiderById(order.riderId!) : null;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: InkWell(
        onTap: () => setState(() => _expanded = !_expanded),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Always-visible header ─────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(customer?.name ?? 'Unknown',
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.bold)),
                        Text(
                          DateFormat('MMM dd, yyyy · h:mm a').format(order.createdAt),
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                  if (order.isUnscheduled)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        color: Colors.purple.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text('Unscheduled',
                          style:
                              TextStyle(fontSize: 10, color: Colors.purple)),
                    ),
                  OrderStatusChip(status: order.status),
                  const SizedBox(width: 4),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(Icons.expand_more,
                        size: 20, color: Colors.grey[400]),
                  ),
                ],
              ),

              // ── Collapsed summary row ─────────────────────────────────
              if (!_expanded) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.water_drop, size: 12, color: Colors.grey[400]),
                    const SizedBox(width: 3),
                    Text(order.containerType.label,
                        style: TextStyle(
                            fontSize: 11, color: Colors.grey[500])),
                    if (rider != null) ...[
                      const SizedBox(width: 10),
                      Icon(Icons.delivery_dining,
                          size: 12, color: Colors.grey[400]),
                      const SizedBox(width: 3),
                      Text(rider.name,
                          style: TextStyle(
                              fontSize: 11, color: Colors.grey[500])),
                    ],
                  ],
                ),
              ],

              // ── Expandable details ────────────────────────────────────
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeInOut,
                child: _expanded
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 10),
                          const Divider(height: 1, color: Color(0xFFEAEEF2)),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Icon(Icons.water_drop,
                                  size: 14, color: Colors.grey[600]),
                              const SizedBox(width: 4),
                              Text(order.containerType.label,
                                  style: const TextStyle(fontSize: 12)),
                              if (order.status == OrderStatus.delivered) ...[
                                const SizedBox(width: 6),
                                Text('× ${order.quantity}',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[700])),
                                const SizedBox(width: 4),
                                Text(
                                    '₱${order.amount.toStringAsFixed(0)}',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.success)),
                              ],
                              const SizedBox(width: 16),
                              if (rider != null) ...[
                                Icon(Icons.delivery_dining,
                                    size: 14, color: Colors.grey[600]),
                                const SizedBox(width: 4),
                                Text(rider.name,
                                    style: const TextStyle(fontSize: 12)),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          _SourceBadge(source: order.source),
                          OrderTracker(status: order.status),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              PaymentChip(status: order.paymentStatus),
                              Row(
                                children: [
                                  if (order.status != OrderStatus.delivered)
                                    TextButton(
                                      onPressed: () =>
                                          _advanceStatus(context, order),
                                      child: Text(
                                          _nextStatusLabel(order.status)),
                                    ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        color: AppTheme.danger, size: 20),
                                    onPressed: () =>
                                        _confirmDelete(context, order.id!),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _nextStatusLabel(OrderStatus s) {
    switch (s) {
      case OrderStatus.pending:
        return 'Mark Picked Up';
      case OrderStatus.inTransit:
        return 'Mark Delivered';
      case OrderStatus.delivered:
        return '';
    }
  }

  OrderStatus _nextStatus(OrderStatus s) {
    switch (s) {
      case OrderStatus.pending:
        return OrderStatus.inTransit;
      case OrderStatus.inTransit:
        return OrderStatus.delivered;
      case OrderStatus.delivered:
        return OrderStatus.delivered;
    }
  }

  void _advanceStatus(BuildContext context, OrderModel order) {
    context
        .read<AppProvider>()
        .updateOrderStatus(order, _nextStatus(order.status));
  }

  void _confirmDelete(BuildContext context, int id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Order'),
        content: const Text('Are you sure you want to delete this order?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () {
                context.read<AppProvider>().deleteOrder(id);
                Navigator.pop(context);
              },
              child: const Text('Delete',
                  style: TextStyle(color: AppTheme.danger))),
        ],
      ),
    );
  }
}

class _SourceBadge extends StatelessWidget {
  final OrderSource source;
  const _SourceBadge({required this.source});

  Color get _color {
    switch (source) {
      case OrderSource.route:
        return AppTheme.primary;
      case OrderSource.unscheduled:
        return Colors.purple;
      case OrderSource.newCustomer:
        return AppTheme.success;
      case OrderSource.manual:
        return Colors.orange;
      case OrderSource.customerPortal:
        return Colors.teal;
    }
  }

  IconData get _icon {
    switch (source) {
      case OrderSource.route:
        return Icons.route;
      case OrderSource.unscheduled:
        return Icons.bolt;
      case OrderSource.newCustomer:
        return Icons.person_add;
      case OrderSource.manual:
        return Icons.edit_note;
      case OrderSource.customerPortal:
        return Icons.phone_android;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(_icon, size: 11, color: _color),
        const SizedBox(width: 3),
        Text(
          source.label,
          style: TextStyle(
              fontSize: 10,
              color: _color,
              fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}

class _AddOrderSheet extends StatefulWidget {
  const _AddOrderSheet();

  @override
  State<_AddOrderSheet> createState() => _AddOrderSheetState();
}

class _AddOrderSheetState extends State<_AddOrderSheet> {
  int? _customerId;
  int? _riderId;
  int? _routeId;
  ContainerType _containerType = ContainerType.slimGallon;
  bool _isUnscheduled = false;

  void _onCustomerChanged(int? customerId, AppProvider p) {
    int? autoRoute;
    int? autoRider;
    if (customerId != null) {
      final customer = p.customers.where((c) => c.id == customerId).firstOrNull;
      if (customer?.routeId != null) {
        autoRoute = customer!.routeId;
        final route =
            p.routes.where((r) => r.id == autoRoute).firstOrNull;
        if (route != null && route.riderIds.isNotEmpty) {
          autoRider = route.riderIds.first;
        }
      }
    }
    setState(() {
      _customerId = customerId;
      _routeId = autoRoute;
      _riderId = autoRider;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final selectedRoute =
        _routeId != null ? p.routes.where((r) => r.id == _routeId).firstOrNull : null;
    final selectedRider =
        _riderId != null ? p.getRiderById(_riderId!) : null;

    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('New Order',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          DropdownButtonFormField<int>(
            decoration: const InputDecoration(labelText: 'Customer'),
            initialValue: _customerId,
            items: p.customers
                .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                .toList(),
            onChanged: (v) => _onCustomerChanged(v, p),
          ),
          // Auto-filled route & rider preview
          if (_routeId != null || _riderId != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.auto_fix_high,
                      size: 16, color: AppTheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Auto-filled: '
                      '${selectedRoute != null ? "Route: ${selectedRoute.name}" : ""}'
                      '${selectedRoute != null && selectedRider != null ? " · " : ""}'
                      '${selectedRider != null ? "Rider: ${selectedRider.name}" : ""}',
                      style: const TextStyle(
                          fontSize: 12, color: AppTheme.primary),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          DropdownButtonFormField<ContainerType>(
            decoration: const InputDecoration(labelText: 'Container Type'),
            initialValue: _containerType,
            items: ContainerType.values
                .map((t) => DropdownMenuItem(value: t, child: Text(t.label)))
                .toList(),
            onChanged: (v) => setState(() => _containerType = v!),
          ),
          const SizedBox(height: 12),
          // Allow manual override of rider
          DropdownButtonFormField<int>(
            decoration:
                const InputDecoration(labelText: 'Rider (override if needed)'),
            initialValue: _riderId,
            items: [
              const DropdownMenuItem(value: null, child: Text('— None —')),
              ...p.riders
                  .map((r) => DropdownMenuItem(value: r.id, child: Text(r.name))),
            ],
            onChanged: (v) => setState(() => _riderId = v),
          ),
          const SizedBox(height: 12),
          // Allow manual override of route
          DropdownButtonFormField<int>(
            decoration:
                const InputDecoration(labelText: 'Route (override if needed)'),
            initialValue: _routeId,
            items: [
              const DropdownMenuItem(value: null, child: Text('— None —')),
              ...p.routes
                  .map((r) => DropdownMenuItem(value: r.id, child: Text(r.name))),
            ],
            onChanged: (v) => setState(() => _routeId = v),
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            title: const Text('Unscheduled Pickup'),
            value: _isUnscheduled,
            onChanged: (v) => setState(() => _isUnscheduled = v!),
            contentPadding: EdgeInsets.zero,
          ),
          const SizedBox(height: 4),
          const Text(
            'Payment will be marked by the rider upon delivery.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _customerId == null
                  ? null
                  : () async {
                      await context.read<AppProvider>().addOrder(
                            OrderModel(
                              customerId: _customerId!,
                              riderId: _riderId,
                              routeId: _routeId,
                              containerType: _containerType,
                              isUnscheduled: _isUnscheduled,
                              source: _isUnscheduled
                                  ? OrderSource.unscheduled
                                  : OrderSource.manual,
                            ),
                          );
                      if (context.mounted) Navigator.pop(context);
                    },
              child: const Text('Create Order'),
            ),
          ),
        ],
      ),
    );
  }
}
