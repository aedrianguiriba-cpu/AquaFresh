import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/providers/app_provider.dart';
import '../../core/models/order_model.dart';
import '../../core/models/container_model.dart';
import '../../core/models/schedule_entry.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/widgets/schedule_view.dart';
import '../../shared/widgets/water_refresh_indicator.dart';
import '../auth/login_screen.dart';

// ── Palette ──────────────────────────────────────────────────────────────────

const _kBlue     = Color(0xFF1565C0);
const _kBlueDark = Color(0xFF0D47A1);
const _kBg       = Color(0xFFEFF6FF);

const _kPending   = Color(0xFFF59E0B); // amber
const _kTransit   = Color(0xFF0EA5E9); // sky
const _kDelivered = Color(0xFF10B981); // emerald

// ══════════════════════════════════════════════════════════════════════════════
// ROOT
// ══════════════════════════════════════════════════════════════════════════════

class RiderHome extends StatefulWidget {
  final int riderId;
  const RiderHome({super.key, required this.riderId});

  @override
  State<RiderHome> createState() => _RiderHomeState();
}

class _RiderHomeState extends State<RiderHome> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final p        = context.watch<AppProvider>();
    final rider    = p.getRiderById(widget.riderId);
    final active   = p.getOrdersForRider(widget.riderId);
    final delivered = p.getDeliveredOrdersForRider(widget.riderId);

    final pendingOrders   = active.where((o) => o.status == OrderStatus.pending).toList();
    final inTransitOrders = active.where((o) => o.status == OrderStatus.inTransit).toList();

    final pages = [
      _DashboardTab(riderId: widget.riderId),
      _ScheduleTab(riderId: widget.riderId),
      _StatusTab(
        orders: pendingOrders,
        statusColor: _kPending,
        statusIcon: Icons.hourglass_empty_rounded,
        statusLabel: 'Pending',
        emptyMessage: 'No pending orders',
        emptyHint: 'New orders will appear here.',
        onRefresh: () => p.loadOrders(),
      ),
      _StatusTab(
        orders: inTransitOrders,
        statusColor: _kTransit,
        statusIcon: Icons.local_shipping_rounded,
        statusLabel: 'Picked Up',
        emptyMessage: 'No picked-up orders',
        emptyHint: 'Mark pending orders as picked up first.',
        onRefresh: () => p.loadOrders(),
      ),
      _DeliveredTab(
        orders: delivered,
        onRefresh: () => p.loadOrders(),
      ),
    ];

    final badges = [
      0,
      0,
      pendingOrders.length,
      inTransitOrders.length,
      delivered.length,
    ];

    return Scaffold(
      backgroundColor: _kBg,
      body: Stack(
        children: [
          Column(
            children: [
              _RiderHeader(
                riderName: rider?.name ?? 'Rider',
                onLogout: () {
                  context.read<AppProvider>().logout();
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (_) => false,
                  );
                },
              ),
              Expanded(
                child: IndexedStack(index: _selectedIndex, children: pages),
              ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _RiderFloatingNavBar(
              selectedIndex: _selectedIndex,
              badges: badges,
              onTap: (i) => setState(() => _selectedIndex = i),
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// HEADER
// ══════════════════════════════════════════════════════════════════════════════

class _RiderHeader extends StatelessWidget {
  final String riderName;
  final VoidCallback onLogout;
  const _RiderHeader({required this.riderName, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_kBlue, _kBlueDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.delivery_dining_rounded,
                    color: Colors.white, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Hi there!',
                        style: TextStyle(color: Colors.white70, fontSize: 12)),
                    Text(riderName,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.logout_rounded,
                    color: Colors.white70, size: 20),
                tooltip: 'Logout',
                onPressed: onLogout,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// STATUS TAB (Pending & Picked Up share this)
// ══════════════════════════════════════════════════════════════════════════════

class _StatusTab extends StatelessWidget {
  final List<OrderModel> orders;
  final Color statusColor;
  final IconData statusIcon;
  final String statusLabel;
  final String emptyMessage;
  final String emptyHint;
  final Future<void> Function() onRefresh;

  const _StatusTab({
    required this.orders,
    required this.statusColor,
    required this.statusIcon,
    required this.statusLabel,
    required this.emptyMessage,
    required this.emptyHint,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return _EmptyTab(
        icon: statusIcon,
        color: statusColor,
        message: emptyMessage,
        hint: emptyHint,
      );
    }

    return WaterRefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
        children: [
          _TabBanner(
            color: statusColor,
            icon: statusIcon,
            label: statusLabel,
            count: orders.length,
          ),
          const SizedBox(height: 14),
          ...orders.map((o) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _RiderOrderCard(order: o),
              )),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// DELIVERED TAB
// ══════════════════════════════════════════════════════════════════════════════

class _DeliveredTab extends StatelessWidget {
  final List<OrderModel> orders;
  final Future<void> Function() onRefresh;
  const _DeliveredTab({required this.orders, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return const _EmptyTab(
        icon: Icons.check_circle_outline_rounded,
        color: _kDelivered,
        message: 'No delivered orders yet',
        hint: 'Completed deliveries will show here.',
      );
    }

    final paid   = orders.where((o) => o.paymentStatus == PaymentStatus.paid).length;
    final unpaid = orders.where((o) => o.paymentStatus == PaymentStatus.pending).length;
    final totalAmt = orders.fold<double>(0, (s, o) => s + o.amount);

    return WaterRefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
        children: [
          // Stats row
          Row(
            children: [
              Expanded(child: _StatCard(label: 'Delivered', value: '${orders.length}',
                  icon: Icons.check_circle_rounded, color: _kDelivered)),
              const SizedBox(width: 10),
              Expanded(child: _StatCard(label: 'Paid', value: '$paid',
                  icon: Icons.payments_rounded, color: _kBlue)),
              const SizedBox(width: 10),
              Expanded(child: _StatCard(label: 'Unpaid', value: '$unpaid',
                  icon: Icons.money_off_rounded, color: AppTheme.danger)),
            ],
          ),
          const SizedBox(height: 10),
          // Total earnings banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_kDelivered, Color(0xFF059669)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.wallet_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('Total Earnings Today',
                      style: TextStyle(color: Colors.white70, fontSize: 12)),
                ),
                Text('₱${totalAmt.toStringAsFixed(0)}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ...orders.map((o) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _RiderOrderCard(order: o),
              )),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _StatCard({required this.label, required this.value,
      required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 1.2),
        boxShadow: [
          BoxShadow(
              color: color.withValues(alpha: 0.10),
              blurRadius: 8,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.bold, color: color)),
          Text(label,
              style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// TAB BANNER (count strip at top of list)
// ══════════════════════════════════════════════════════════════════════════════

class _TabBanner extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String label;
  final int count;
  const _TabBanner(
      {required this.color, required this.icon, required this.label, required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$count order${count == 1 ? '' : 's'}',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold, color: color)),
                Text('$label — tap a card to update',
                    style: TextStyle(fontSize: 11, color: color.withValues(alpha: 0.75))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// ORDER CARD
// ══════════════════════════════════════════════════════════════════════════════

class _RiderOrderCard extends StatelessWidget {
  final OrderModel order;
  const _RiderOrderCard({required this.order});

  static Color _statusColor(OrderStatus s) => switch (s) {
        OrderStatus.pending   => _kPending,
        OrderStatus.inTransit => _kTransit,
        OrderStatus.delivered => _kDelivered,
      };

  static String _statusLabel(OrderStatus s) => switch (s) {
        OrderStatus.pending   => 'Pending',
        OrderStatus.inTransit => 'Picked Up',
        OrderStatus.delivered => 'Delivered',
      };

  static IconData _statusIcon(OrderStatus s) => switch (s) {
        OrderStatus.pending   => Icons.hourglass_empty_rounded,
        OrderStatus.inTransit => Icons.local_shipping_rounded,
        OrderStatus.delivered => Icons.check_circle_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final p          = context.watch<AppProvider>();
    final customer   = p.getCustomerById(order.customerId);
    final name       = customer?.name ?? 'Unknown';
    final initial    = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final sc         = _statusColor(order.status);
    final isDelivered = order.status == OrderStatus.delivered;
    final isPaid      = order.paymentStatus == PaymentStatus.paid;
    final dateStr     = DateFormat('MMM d, yyyy · h:mm a').format(order.createdAt);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: sc.withValues(alpha: 0.10),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          // ── Top section ──────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: sc.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(initial,
                        style: TextStyle(
                            color: sc,
                            fontSize: 18,
                            fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 12),

                // Name + meta
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(name,
                                style: const TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.bold),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          ),
                          if (order.isUnscheduled) ...[
                            const SizedBox(width: 6),
                            _Pill(label: 'Walk-in',
                                color: Colors.purple.shade400, small: true),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(Icons.schedule_rounded,
                              size: 12, color: Colors.grey.shade400),
                          const SizedBox(width: 4),
                          Text(dateStr,
                              style: TextStyle(
                                  fontSize: 11, color: Colors.grey.shade500)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.water_drop_rounded,
                              size: 12, color: sc),
                          const SizedBox(width: 4),
                          Text(order.containerType.label,
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: sc)),
                          if (isDelivered) ...[
                            Text(' × ${order.quantity}',
                                style: TextStyle(
                                    fontSize: 12, color: Colors.grey.shade600)),
                            const SizedBox(width: 8),
                            Text('₱${order.amount.toStringAsFixed(0)}',
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: _kDelivered)),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                // Status chip
                _Pill(label: _statusLabel(order.status), color: sc),
              ],
            ),
          ),

          // ── Divider ──────────────────────────────────────────────────────
          Divider(height: 1, color: Colors.grey.shade100),

          // ── Action row ───────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Row(
              children: [
                // Payment toggle
                GestureDetector(
                  onTap: () {
                    final next = isPaid ? PaymentStatus.pending : PaymentStatus.paid;
                    context.read<AppProvider>().updateOrderPayment(order, next);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: isPaid
                          ? _kDelivered.withValues(alpha: 0.10)
                          : AppTheme.danger.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isPaid
                            ? _kDelivered.withValues(alpha: 0.4)
                            : AppTheme.danger.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isPaid ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                          size: 14,
                          color: isPaid ? _kDelivered : AppTheme.danger,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          isPaid ? 'Paid' : 'Unpaid',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isPaid ? _kDelivered : AppTheme.danger),
                        ),
                      ],
                    ),
                  ),
                ),

                const Spacer(),

                // Advance action button
                if (!isDelivered)
                  _ActionButton(
                    label: order.status == OrderStatus.pending
                        ? 'Mark Picked Up'
                        : 'Deliver',
                    icon: order.status == OrderStatus.pending
                        ? Icons.local_shipping_rounded
                        : Icons.check_rounded,
                    color: sc,
                    onTap: () => _advanceStatus(context, order),
                  )
                else
                  Row(
                    children: [
                      Icon(_statusIcon(order.status), size: 14, color: _kDelivered),
                      const SizedBox(width: 4),
                      Text('Completed',
                          style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade500,
                              fontWeight: FontWeight.w500)),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _advanceStatus(BuildContext context, OrderModel order) {
    switch (order.status) {
      case OrderStatus.pending:
        context.read<AppProvider>().updateOrderStatus(order, OrderStatus.inTransit);
        break;
      case OrderStatus.inTransit:
        showDialog(
            context: context,
            builder: (_) => _DeliveryDialog(order: order));
        break;
      case OrderStatus.delivered:
        break;
    }
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color color;
  final bool small;
  const _Pill({required this.label, required this.color, this.small = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: small ? 7 : 9, vertical: small ? 2 : 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: small ? 9 : 11,
              fontWeight: FontWeight.bold,
              color: color)),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _ActionButton(
      {required this.label, required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
                color: color.withValues(alpha: 0.35),
                blurRadius: 8,
                offset: const Offset(0, 3)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: Colors.white),
            const SizedBox(width: 6),
            Text(label,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.white)),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// EMPTY STATE
// ══════════════════════════════════════════════════════════════════════════════

class _EmptyTab extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String message;
  final String hint;
  const _EmptyTab(
      {required this.icon, required this.color, required this.message, required this.hint});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 48, color: color.withValues(alpha: 0.6)),
          ),
          const SizedBox(height: 16),
          Text(message,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade600)),
          const SizedBox(height: 6),
          Text(hint,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade400)),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// FLOATING NAV BAR
// ══════════════════════════════════════════════════════════════════════════════

class _RiderNavItem {
  final IconData icon, activeIcon;
  final String label;
  final int badge;
  const _RiderNavItem(
      {required this.icon, required this.activeIcon, required this.label, this.badge = 0});
}

class _RiderFloatingNavBar extends StatelessWidget {
  final int selectedIndex;
  final List<int> badges;
  final ValueChanged<int> onTap;

  const _RiderFloatingNavBar(
      {required this.selectedIndex, required this.badges, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final items = [
      _RiderNavItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded,
          label: 'Dashboard', badge: badges[0]),
      _RiderNavItem(icon: Icons.calendar_today_outlined, activeIcon: Icons.calendar_today_rounded,
          label: 'Schedule', badge: badges[1]),
      _RiderNavItem(icon: Icons.hourglass_empty_rounded, activeIcon: Icons.hourglass_full_rounded,
          label: 'Pending', badge: badges[2]),
      _RiderNavItem(icon: Icons.local_shipping_outlined, activeIcon: Icons.local_shipping_rounded,
          label: 'Picked Up', badge: badges[3]),
      _RiderNavItem(icon: Icons.check_circle_outline, activeIcon: Icons.check_circle_rounded,
          label: 'Delivered', badge: badges[4]),
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
        child: Container(
          height: 68,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.10),
                  blurRadius: 20, offset: const Offset(0, 4)),
              BoxShadow(color: _kBlue.withValues(alpha: 0.06),
                  blurRadius: 12, offset: const Offset(0, 2)),
            ],
          ),
            child: Row(
              children: List.generate(items.length, (i) {
                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onTap(i),
                    child: _NavButton(item: items[i], selected: i == selectedIndex),
                  ),
                );
              }),
            ),
          ),
        ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final _RiderNavItem item;
  final bool selected;
  const _NavButton({required this.item, required this.selected});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: selected ? _kBlue.withValues(alpha: 0.13) : Colors.transparent,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(selected ? item.activeIcon : item.icon,
                  size: 22, color: selected ? _kBlue : const Color(0xFFADB5BD)),
            ),
            if (item.badge > 0)
              Positioned(
                top: -2,
                right: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: AppTheme.danger,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  constraints: const BoxConstraints(minWidth: 16),
                  child: Text(
                    item.badge > 99 ? '99+' : '${item.badge}',
                    style: const TextStyle(
                        color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 3),
        AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 200),
          style: TextStyle(
            fontSize: 10,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            color: selected ? _kBlue : const Color(0xFFADB5BD),
          ),
          child: Text(item.label),
        ),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// DELIVERY DIALOG
// ══════════════════════════════════════════════════════════════════════════════

class _DeliveryDialog extends StatefulWidget {
  final OrderModel order;
  const _DeliveryDialog({required this.order});

  @override
  State<_DeliveryDialog> createState() => _DeliveryDialogState();
}

class _DeliveryDialogState extends State<_DeliveryDialog> {
  late final Map<ContainerType, int> _quantities;

  @override
  void initState() {
    super.initState();
    final settings = context.read<AppProvider>().settings;
    final baseType = widget.order.containerType;
    _quantities = {
      for (final t in ContainerType.values)
        t: t == baseType ? settings.minQtyFor(baseType) : 0,
    };
  }

  double _total(AppProvider p) => ContainerType.values.fold(
        0,
        (sum, t) => sum + (_quantities[t]! * p.settings.priceFor(t)),
      );

  bool get _hasAny => _quantities.values.any((q) => q > 0);

  @override
  Widget build(BuildContext context) {
    final p     = context.read<AppProvider>();
    final total = _total(p);

    return AlertDialog(
      title: const Text('Confirm Delivery'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Set quantity per container type:',
                style: TextStyle(fontSize: 13, color: Colors.grey)),
            const SizedBox(height: 12),
            ...ContainerType.values.map((type) {
              final qty    = _quantities[type]!;
              final price  = p.settings.priceFor(type);
              final minQty = p.settings.minQtyFor(type);
              final active = qty > 0;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: active ? AppTheme.primary.withValues(alpha: 0.07) : Colors.transparent,
                  border: Border.all(
                    color: active ? AppTheme.primary : Colors.grey.shade300,
                    width: active ? 1.5 : 1,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(Icons.water_drop,
                        size: 16, color: active ? AppTheme.primary : Colors.grey),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(type.label,
                              style: TextStyle(
                                  fontWeight: active ? FontWeight.bold : FontWeight.normal,
                                  color: active ? AppTheme.primary : null,
                                  fontSize: 13)),
                          Text(
                            minQty > 1
                                ? '₱${price.toStringAsFixed(0)}/pc · min. $minQty'
                                : '₱${price.toStringAsFixed(0)}/pc',
                            style: TextStyle(
                                fontSize: 11,
                                color: active ? AppTheme.primary : Colors.grey[500]),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 32,
                          height: 32,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            icon: const Icon(Icons.remove_circle_outline, size: 22),
                            color: qty > 0 ? AppTheme.danger : Colors.grey[300],
                            onPressed: qty > 0
                                ? () => setState(() =>
                                    _quantities[type] = qty <= minQty ? 0 : qty - 1)
                                : null,
                          ),
                        ),
                        SizedBox(
                          width: 32,
                          child: Text('$qty',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: active ? AppTheme.primary : Colors.grey[400])),
                        ),
                        SizedBox(
                          width: 32,
                          height: 32,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            icon: const Icon(Icons.add_circle_outline, size: 22),
                            color: AppTheme.primary,
                            onPressed: () => setState(() =>
                                _quantities[type] = qty == 0 ? minQty : qty + 1),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
            if (_hasAny) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, color: AppTheme.success)),
                    Text('₱${total.toStringAsFixed(0)}',
                        style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.success)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: _hasAny
              ? () async {
                  await context.read<AppProvider>().deliverMultiple(widget.order, _quantities);
                  if (context.mounted) Navigator.pop(context);
                }
              : null,
          child: const Text('Confirm Delivery'),
        ),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// DASHBOARD TAB
// ══════════════════════════════════════════════════════════════════════════════

class _DashboardTab extends StatelessWidget {
  final int riderId;
  const _DashboardTab({required this.riderId});

  bool _isToday(DateTime dt) {
    final now = DateTime.now();
    return dt.year == now.year && dt.month == now.month && dt.day == now.day;
  }

  @override
  Widget build(BuildContext context) {
    final p           = context.watch<AppProvider>();
    final active      = p.getOrdersForRider(riderId);
    final allDelivered = p.getDeliveredOrdersForRider(riderId);
    final todayDel    = allDelivered.where((o) => _isToday(o.createdAt)).toList();

    final pending   = active.where((o) => o.status == OrderStatus.pending).length;
    final inTransit = active.where((o) => o.status == OrderStatus.inTransit).length;
    final delivered = todayDel.length;
    final total     = pending + inTransit + delivered;

    final todayEarnings  = todayDel.fold<double>(0, (s, o) => s + o.amount);
    final todayCollected = todayDel
        .where((o) => o.paymentStatus == PaymentStatus.paid)
        .fold<double>(0, (s, o) => s + o.amount);
    final todayUncollected = todayEarnings - todayCollected;

    final schedule = p.getScheduleForDay(riderId, DateTime.now().weekday);
    final todayCustomers = schedule
        .where((e) =>
            e.scheduleType == ScheduleType.delivery ||
            e.scheduleType == ScheduleType.both)
        .toList();

    final recentDel = allDelivered.take(5).toList();

    return WaterRefreshIndicator(
      onRefresh: () => p.loadAll(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
        children: [
          // ── Date banner ────────────────────────────────────────────────
          _DateBanner(),
          const SizedBox(height: 14),

          // ── Today's progress ───────────────────────────────────────────
          _SectionLabel(label: "Today's Deliveries"),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _DashStatCard(label: 'Pending',   value: '$pending',   icon: Icons.hourglass_empty_rounded, color: _kPending)),
              const SizedBox(width: 8),
              Expanded(child: _DashStatCard(label: 'Picked Up', value: '$inTransit', icon: Icons.local_shipping_rounded,  color: _kTransit)),
              const SizedBox(width: 8),
              Expanded(child: _DashStatCard(label: 'Delivered', value: '$delivered', icon: Icons.check_circle_rounded,    color: _kDelivered)),
            ],
          ),
          const SizedBox(height: 10),

          // Progress bar
          _ProgressCard(done: delivered, total: total),
          const SizedBox(height: 14),

          // ── Earnings ───────────────────────────────────────────────────
          _SectionLabel(label: "Today's Earnings"),
          const SizedBox(height: 8),
          _EarningsCard(
            total:       todayEarnings,
            collected:   todayCollected,
            uncollected: todayUncollected,
          ),
          const SizedBox(height: 14),

          // ── Today's route customers ────────────────────────────────────
          _SectionLabel(label: "Today's Route (${todayCustomers.length} customers)"),
          const SizedBox(height: 8),
          if (todayCustomers.isEmpty)
            _DashEmpty(label: 'No deliveries scheduled today.')
          else
            ...todayCustomers.map((e) => _RouteCustomerTile(entry: e)),
          const SizedBox(height: 14),

          // ── Recent deliveries ──────────────────────────────────────────
          _SectionLabel(label: 'Recent Deliveries'),
          const SizedBox(height: 8),
          if (recentDel.isEmpty)
            _DashEmpty(label: 'No completed deliveries yet.')
          else
            ...recentDel.map((o) => _RecentDeliveryTile(order: o, p: p)),
        ],
      ),
    );
  }
}

// ── Dashboard sub-widgets ──────────────────────────────────────────────────────

class _DateBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final now    = DateTime.now();
    final dayStr = DateFormat('EEEE').format(now);
    final dateStr = DateFormat('MMMM d, yyyy').format(now);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_kBlue, _kBlueDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.wb_sunny_rounded, color: Colors.white70, size: 28),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(dayStr,
                  style: const TextStyle(
                      color: Colors.white70, fontSize: 12)),
              Text(dateStr,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(label,
        style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: Color(0xFF374151)));
  }
}

class _DashStatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _DashStatCard(
      {required this.label, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 1.2),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 8),
          Text(value,
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: color)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(fontSize: 10, color: Color(0xFF6B7280)),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  final int done, total;
  const _ProgressCard({required this.done, required this.total});

  @override
  Widget build(BuildContext context) {
    final frac = total == 0 ? 0.0 : done / total;
    final pct  = (frac * 100).round();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Delivery Progress',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF374151))),
              Text('$done / $total',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _kBlue)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: frac,
              minHeight: 10,
              backgroundColor: const Color(0xFFE5E7EB),
              valueColor: AlwaysStoppedAnimation(
                  pct >= 100 ? _kDelivered : _kBlue),
            ),
          ),
          const SizedBox(height: 6),
          Text('$pct% complete',
              style: TextStyle(
                  fontSize: 11,
                  color: pct >= 100 ? _kDelivered : const Color(0xFF6B7280))),
        ],
      ),
    );
  }
}

class _EarningsCard extends StatelessWidget {
  final double total, collected, uncollected;
  const _EarningsCard(
      {required this.total, required this.collected, required this.uncollected});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF059669), _kDelivered],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Today's Total",
              style: TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 4),
          Text('₱${total.toStringAsFixed(2)}',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          const Divider(color: Colors.white24, height: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _EarningsChip(
                  icon: Icons.check_circle_rounded,
                  label: 'Collected',
                  value: '₱${collected.toStringAsFixed(0)}',
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _EarningsChip(
                  icon: Icons.access_time_rounded,
                  label: 'Uncollected',
                  value: '₱${uncollected.toStringAsFixed(0)}',
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EarningsChip extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final Color color;
  const _EarningsChip(
      {required this.icon, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 14),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(color: color.withValues(alpha: 0.8), fontSize: 10)),
            Text(value,
                style: TextStyle(
                    color: color, fontSize: 14, fontWeight: FontWeight.bold)),
          ],
        ),
      ],
    );
  }
}

class _RouteCustomerTile extends StatelessWidget {
  final ScheduleEntry entry;
  const _RouteCustomerTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    final hasOrders = entry.orders.isNotEmpty;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: hasOrders
                  ? _kDelivered.withValues(alpha: 0.12)
                  : _kPending.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(
              hasOrders ? Icons.check_rounded : Icons.schedule_rounded,
              size: 16,
              color: hasOrders ? _kDelivered : _kPending,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.customer.name,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
                if (entry.customer.address != null)
                  Text(entry.customer.address!,
                      style: const TextStyle(
                          fontSize: 11, color: Color(0xFF9CA3AF)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          if (hasOrders)
            const _Pill(label: 'Ordered', color: _kDelivered, small: true)
          else
            const _Pill(label: 'Pending', color: _kPending, small: true),
        ],
      ),
    );
  }
}

class _RecentDeliveryTile extends StatelessWidget {
  final OrderModel order;
  final AppProvider p;
  const _RecentDeliveryTile({required this.order, required this.p});

  @override
  Widget build(BuildContext context) {
    final customer = p.getCustomerById(order.customerId);
    final name     = customer?.name ?? 'Customer #${order.customerId}';
    final initial  = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final isPaid   = order.paymentStatus == PaymentStatus.paid;
    final timeStr  = DateFormat('h:mm a').format(order.createdAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: _kDelivered.withValues(alpha: 0.15),
            child: Text(initial,
                style: const TextStyle(
                    color: _kDelivered,
                    fontWeight: FontWeight.bold,
                    fontSize: 14)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
                Text('${order.containerType.label} · $timeStr',
                    style: const TextStyle(
                        fontSize: 11, color: Color(0xFF9CA3AF))),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('₱${order.amount.toStringAsFixed(0)}',
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: _kDelivered)),
              const SizedBox(height: 2),
              Text(isPaid ? 'Paid' : 'Unpaid',
                  style: TextStyle(
                      fontSize: 10,
                      color: isPaid ? _kDelivered : AppTheme.danger)),
            ],
          ),
        ],
      ),
    );
  }
}

class _DashEmpty extends StatelessWidget {
  final String label;
  const _DashEmpty({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      alignment: Alignment.center,
      child: Text(label,
          style: const TextStyle(fontSize: 13, color: Color(0xFF9CA3AF))),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// SCHEDULE TAB
// ══════════════════════════════════════════════════════════════════════════════

class _ScheduleTab extends StatelessWidget {
  final int riderId;
  const _ScheduleTab({required this.riderId});

  @override
  Widget build(BuildContext context) => ScheduleTabView(riderId: riderId);
}
