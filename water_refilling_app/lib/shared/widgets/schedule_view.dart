import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/providers/app_provider.dart';
import '../../core/models/container_model.dart';
import '../../core/models/customer.dart';
import '../../core/models/order_model.dart';
import '../../core/models/schedule_entry.dart' show ScheduleType;
import '../../shared/theme/app_theme.dart';
import '../../shared/widgets/water_fab.dart';
import '../../shared/widgets/water_refresh_indicator.dart';

// Public widget — used by both rider and admin.
class ScheduleTabView extends StatefulWidget {
  final int riderId;
  final bool isAdmin;
  const ScheduleTabView({super.key, required this.riderId, this.isAdmin = false});

  @override
  State<ScheduleTabView> createState() => _ScheduleTabViewState();
}

class _ScheduleTabViewState extends State<ScheduleTabView>
    with SingleTickerProviderStateMixin {
  late TabController _dayTab;

  static const _labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void initState() {
    super.initState();
    _dayTab = TabController(
      length: 7,
      vsync: this,
      initialIndex: DateTime.now().weekday - 1,
    );
  }

  @override
  void dispose() {
    _dayTab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final todayIdx = DateTime.now().weekday - 1;
    final p = context.watch<AppProvider>();

    return Column(
      children: [
        Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: Color(0xFFEAEEF2))),
          ),
          child: TabBar(
            controller: _dayTab,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: AppTheme.primary,
            unselectedLabelColor: Colors.grey,
            indicatorColor: AppTheme.primary,
            indicatorWeight: 2,
            tabs: List.generate(7, (i) {
              final entries = p.getScheduleForDay(widget.riderId, i + 1);
              final isToday = i == todayIdx;
              final hasDelivery = entries.any((e) =>
                  e.scheduleType == ScheduleType.delivery ||
                  e.scheduleType == ScheduleType.both);
              final hasPickup = entries.any((e) =>
                  e.scheduleType == ScheduleType.pickup ||
                  e.scheduleType == ScheduleType.both);
              return Tab(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(_labels[i],
                        style: TextStyle(
                            fontWeight: isToday
                                ? FontWeight.bold
                                : FontWeight.normal,
                            fontSize: 13)),
                    if (hasDelivery || hasPickup) ...[
                      const SizedBox(height: 3),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (hasDelivery)
                            _TabTypeChip(
                              label: 'Delivery',
                              color: AppTheme.primary,
                            ),
                          if (hasDelivery && hasPickup)
                            const SizedBox(width: 3),
                          if (hasPickup)
                            _TabTypeChip(
                              label: 'Pickup',
                              color: Color(0xFFE65100),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            }),
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _dayTab,
            children: List.generate(
              7,
              (i) => ScheduleDayView(
                  riderId: widget.riderId,
                  weekday: i + 1,
                  isAdmin: widget.isAdmin),
            ),
          ),
        ),
      ],
    );
  }
}

// Per-day list — also public so AdminScheduleScreen can use it standalone.
class ScheduleDayView extends StatefulWidget {
  final int riderId;
  final int weekday; // 1=Mon…7=Sun
  final bool isAdmin;

  const ScheduleDayView({
    super.key,
    required this.riderId,
    required this.weekday,
    this.isAdmin = false,
  });

  @override
  State<ScheduleDayView> createState() => _ScheduleDayViewState();
}

class _ScheduleDayViewState extends State<ScheduleDayView> {
  bool _generatingPickup = false;
  bool _generatingDelivery = false;
  bool _forcingGenerate = false;

  static const _fullDay = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday',
    'Friday', 'Saturday', 'Sunday'
  ];

  Future<void> _showForceGenerateDialog(AppProvider p) async {
    int? selectedCustomerId;
    ContainerType selectedType = ContainerType.values.first;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Force Generate Order'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                decoration: const InputDecoration(
                  labelText: 'Customer',
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                initialValue: selectedCustomerId,
                items: p.customers
                    .map((c) => DropdownMenuItem(
                          value: c.id,
                          child: Text(c.name,
                              overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (v) => setDlg(() => selectedCustomerId = v),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<ContainerType>(
                decoration: const InputDecoration(
                  labelText: 'Container Type',
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                initialValue: selectedType,
                items: ContainerType.values
                    .map((t) => DropdownMenuItem(
                          value: t,
                          child: Text(t.label),
                        ))
                    .toList(),
                onChanged: (v) =>
                    setDlg(() => selectedType = v ?? selectedType),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: selectedCustomerId == null
                  ? null
                  : () => Navigator.pop(ctx, true),
              child: const Text('Generate'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || selectedCustomerId == null) return;

    setState(() => _forcingGenerate = true);
    final customer = p.getCustomerById(selectedCustomerId!);
    await p.forceGenerateOrder(
      customerId: selectedCustomerId!,
      riderId: widget.riderId,
      routeId: customer?.routeId,
      containerType: selectedType,
    );
    if (!mounted) return;
    setState(() => _forcingGenerate = false);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Order force-generated successfully.'),
      behavior: SnackBarBehavior.floating,
    ));
  }

  Future<void> _generate(AppProvider p, ScheduleType type) async {
    if (type == ScheduleType.pickup) {
      setState(() => _generatingPickup = true);
    } else {
      setState(() => _generatingDelivery = true);
    }
    final count = await p.generateScheduleOrders(
        widget.riderId, widget.weekday,
        onlyType: type);
    if (!mounted) return;
    setState(() {
      _generatingPickup = false;
      _generatingDelivery = false;
    });
    if (count > 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('$count order${count == 1 ? '' : 's'} created.'),
        backgroundColor: AppTheme.success,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final schedule =
        p.getScheduleForDay(widget.riderId, widget.weekday);
    final isToday = DateTime.now().weekday == widget.weekday;

    final missingPickups = schedule
        .where((e) =>
            (e.scheduleType == ScheduleType.pickup ||
                e.scheduleType == ScheduleType.both) &&
            e.hasMissingOrders)
        .length;
    final missingDeliveries = schedule
        .where((e) =>
            (e.scheduleType == ScheduleType.delivery ||
                e.scheduleType == ScheduleType.both) &&
            e.hasMissingOrders)
        .length;

    // Delivery generation is only shown when at least one pickup has been
    // processed (i.e. an order for this rider is already inTransit).
    final hasProcessedPickup = p.orders.any(
        (o) => o.riderId == widget.riderId && o.status == OrderStatus.inTransit);


    if (schedule.isEmpty) {
      return Stack(
        children: [
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.event_available, size: 56, color: Colors.grey[300]),
                const SizedBox(height: 12),
                Text(
                  'No routes on ${_fullDay[widget.weekday - 1]}',
                  style: const TextStyle(color: Colors.grey, fontSize: 14),
                ),
              ],
            ),
          ),
          if (widget.isAdmin)
            Positioned(
              bottom: 16,
              right: 16,
              child: _forcingGenerate
                  ? FloatingActionButton.extended(
                      onPressed: null,
                      backgroundColor: const Color(0xFF7C3AED),
                      icon: const SizedBox(
                        width: 18, height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      ),
                      label: const Text('Force Generate',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.bold)),
                    )
                  : WaterFabExtended(
                      backgroundColor: const Color(0xFF7C3AED),
                      onPressed: () => _showForceGenerateDialog(p),
                      icon: const Icon(Icons.add_task, size: 18),
                      label: const Text('Force Generate'),
                    ),
            ),
        ],
      );
    }

    final Map<int, List<_ScheduleRow>> byRoute = {};
    for (final entry in schedule) {
      byRoute.putIfAbsent(entry.route.id!, () => []);
      byRoute[entry.route.id!]!.add(_ScheduleRow(
        customer: entry.customer,
        orders: entry.orders,
        routeName: entry.route.name,
        scheduleType: entry.scheduleType,
      ));
    }

    int q = 0;

    return Stack(
      children: [
        WaterRefreshIndicator(
      onRefresh: () => p.loadAll(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        children: [
          // Header row
          Row(
            children: [
              if (isToday)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text('TODAY',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold)),
                ),
              if (isToday) const SizedBox(width: 8),
              Text(_fullDay[widget.weekday - 1],
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15)),
              const Spacer(),
              _CountChip(
                icon: Icons.local_shipping_rounded,
                label: '${schedule.where((e) => e.scheduleType == ScheduleType.delivery || e.scheduleType == ScheduleType.both).length}',
                color: AppTheme.primary,
                tooltip: 'Deliveries',
              ),
              const SizedBox(width: 6),
              _CountChip(
                icon: Icons.move_to_inbox_rounded,
                label: '${schedule.where((e) => e.scheduleType == ScheduleType.pickup || e.scheduleType == ScheduleType.both).length}',
                color: const Color(0xFFE65100),
                tooltip: 'Pickups',
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Generate banners — only shown for today
          if (isToday) ...[
            if (missingPickups > 0)
              _GenerateBanner(
                icon: Icons.move_to_inbox_rounded,
                color: const Color(0xFFE65100),
                message: '$missingPickups pickup'
                    '${missingPickups == 1 ? '' : 's'} not yet generated.',
                loading: _generatingPickup,
                locked: false,
                onGenerate: () => _generate(p, ScheduleType.pickup),
              ),
            if (missingDeliveries > 0 && hasProcessedPickup)
              _GenerateBanner(
                icon: Icons.local_shipping_rounded,
                color: AppTheme.primary,
                message: '$missingDeliveries deliver'
                    '${missingDeliveries == 1 ? 'y' : 'ies'} not yet generated.',
                loading: _generatingDelivery,
                locked: false,
                onGenerate: () => _generate(p, ScheduleType.delivery),
              ),
          ],

          for (final routeId in byRoute.keys) ...[
            _RouteHeader(
              name: byRoute[routeId]!.first.routeName,
              count: byRoute[routeId]!.length,
            ),
            for (final row in byRoute[routeId]!) ...[
              Builder(builder: (_) {
                q++;
                return _ScheduleCard(queueNumber: q, row: row);
              }),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 4),
          ],
        ],
      ),
        ),
        if (widget.isAdmin)
          Positioned(
            bottom: 16,
            right: 16,
            child: _forcingGenerate
                ? FloatingActionButton.extended(
                    onPressed: null,
                    backgroundColor: const Color(0xFF7C3AED),
                    icon: const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    ),
                    label: const Text('Force Generate',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.bold)),
                  )
                : WaterFabExtended(
                    backgroundColor: const Color(0xFF7C3AED),
                    onPressed: () => _showForceGenerateDialog(p),
                    icon: const Icon(Icons.add_task, size: 18),
                    label: const Text('Force Generate'),
                  ),
          ),
      ],
    );
  }
}

// ── Private helpers ────────────────────────────────────────────────────────────


class _TabTypeChip extends StatelessWidget {
  final String label;
  final Color color;
  const _TabTypeChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 8,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final String? tooltip;
  const _CountChip(
      {required this.icon, required this.label, required this.color, this.tooltip});

  @override
  Widget build(BuildContext context) {
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  fontSize: 11,
                  color: color,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
    return tooltip != null ? Tooltip(message: tooltip!, child: chip) : chip;
  }
}

class _GenerateBanner extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String message;
  final bool loading;
  final bool locked;
  final VoidCallback onGenerate;

  const _GenerateBanner({
    required this.icon,
    required this.color,
    required this.message,
    required this.loading,
    required this.locked,
    required this.onGenerate,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = locked ? Colors.grey : color;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: effectiveColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: effectiveColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(locked ? Icons.lock_outline : icon,
              size: 18, color: effectiveColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message,
                style: TextStyle(fontSize: 12, color: effectiveColor)),
          ),
          if (!locked) ...[
            const SizedBox(width: 8),
            loading
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: color))
                : TextButton(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      foregroundColor: color,
                      backgroundColor: color.withValues(alpha: 0.12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6)),
                    ),
                    onPressed: onGenerate,
                    child: const Text('Generate',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
          ],
        ],
      ),
    );
  }
}

class _RouteHeader extends StatelessWidget {
  final String name;
  final int count;
  const _RouteHeader({required this.name, required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.deepPurple.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.route, size: 16, color: Colors.deepPurple),
          const SizedBox(width: 6),
          Text(name,
              style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.deepPurple,
                  fontSize: 13)),
          const Spacer(),
          Text('$count customers',
              style: TextStyle(fontSize: 11, color: Colors.grey[600])),
        ],
      ),
    );
  }
}

class _ScheduleRow {
  final Customer customer;
  final List<OrderModel> orders;
  final String routeName;
  final ScheduleType scheduleType;
  const _ScheduleRow(
      {required this.customer,
      required this.orders,
      required this.routeName,
      this.scheduleType = ScheduleType.delivery});
}

class _ScheduleCard extends StatelessWidget {
  final int queueNumber;
  final _ScheduleRow row;
  const _ScheduleCard({required this.queueNumber, required this.row});

  static const _deliveryColor = AppTheme.primary;
  static const _pickupColor = Color(0xFFE65100);

  @override
  Widget build(BuildContext context) {
    final customer = row.customer;
    final orders = row.orders;
    final hasOrders = orders.isNotEmpty;
    final type = row.scheduleType;

    final accentColor = type == ScheduleType.pickup
        ? _pickupColor
        : type == ScheduleType.both
            ? AppTheme.success
            : _deliveryColor;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.18)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: queue number + customer name + type badges
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: hasOrders
                      ? accentColor.withValues(alpha: 0.12)
                      : Colors.grey[100],
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  '$queueNumber',
                  style: TextStyle(
                    color: hasOrders ? accentColor : Colors.grey[400],
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(customer.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14)),
              ),
              const SizedBox(width: 8),
              // Type badge(s)
              if (type == ScheduleType.both) ...[
                _TypeBadge(
                  icon: Icons.local_shipping_rounded,
                  label: 'Deliver',
                  color: _deliveryColor,
                ),
                const SizedBox(width: 4),
                _TypeBadge(
                  icon: Icons.move_to_inbox_rounded,
                  label: 'Pickup',
                  color: _pickupColor,
                ),
              ] else
                _TypeBadge(
                  icon: type == ScheduleType.pickup
                      ? Icons.move_to_inbox_rounded
                      : Icons.local_shipping_rounded,
                  label: type == ScheduleType.pickup ? 'Pickup' : 'Deliver',
                  color: accentColor,
                ),
            ],
          ),

          // Address
          if (customer.address != null) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.location_on_outlined,
                    size: 12, color: Colors.grey[400]),
                const SizedBox(width: 3),
                Expanded(
                  child: Text(
                    customer.address!,
                    style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 8),

          // Orders / container chips
          if (!hasOrders)
            Text('No pending orders',
                style: TextStyle(fontSize: 11, color: Colors.grey[400]))
          else
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final o in orders) _OrderChip(order: o),
              ],
            ),
        ],
      ),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _TypeBadge(
      {required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  fontSize: 11,
                  color: color,
                  fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _OrderChip extends StatelessWidget {
  final OrderModel order;
  const _OrderChip({required this.order});

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (order.status) {
      OrderStatus.pending => Colors.orange,
      OrderStatus.inTransit => AppTheme.accent,
      OrderStatus.delivered => AppTheme.success,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: statusColor.withValues(alpha: 0.3)),
      ),
      child: Text(
        order.containerType.label,
        style: TextStyle(
            fontSize: 11, color: statusColor, fontWeight: FontWeight.w500),
      ),
    );
  }
}
