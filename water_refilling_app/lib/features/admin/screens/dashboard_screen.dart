import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/app_provider.dart';
import '../../../core/models/order_model.dart';
import '../../../core/models/container_model.dart';
import '../../../core/models/inventory_item.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/water_refresh_indicator.dart';

// ── Palette ───────────────────────────────────────────────────────────────────
const _kBlue     = Color(0xFF1565C0);
const _kBlueMid  = Color(0xFF1E88E5);
const _kBlueDark = Color(0xFF0D47A1);
const _kBg       = Color(0xFFEFF6FF);

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p      = context.watch<AppProvider>();
    final orders = p.orders;
    final today  = DateTime.now();

    final todayOrders = orders.where((o) =>
        o.date.year == today.year &&
        o.date.month == today.month &&
        o.date.day == today.day).toList();

    final pending  = orders.where((o) => o.status == OrderStatus.pending).length;
    final inPickup = orders.where((o) => o.status == OrderStatus.inTransit).length;
    final delivered= orders.where((o) => o.status == OrderStatus.delivered).length;
    final unpaid   = orders.where((o) =>
        o.status == OrderStatus.delivered &&
        o.paymentStatus == PaymentStatus.pending).length;

    final lowStock = p.inventory.where((i) => i.needsRestock).toList();

    // Last 7 days bar chart
    final last7 = List.generate(7, (i) {
      final d = today.subtract(Duration(days: 6 - i));
      final count = orders.where((o) =>
          o.date.year == d.year &&
          o.date.month == d.month &&
          o.date.day == d.day).length;
      return _DayData(date: d, count: count);
    });

    // Recent orders — show up to 20, newest first
    final latest = ([...orders]..sort((a, b) => b.date.compareTo(a.date))).take(20).toList();

    return Scaffold(
      backgroundColor: _kBg,
      body: WaterRefreshIndicator(
        onRefresh: () => context.read<AppProvider>().loadAll(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Purple gradient header ─────────────────────────
              _Header(
                netProfit:     p.netProfit,
                totalSales:    p.totalSales,
                totalExpenses: p.totalExpenses,
                pending:       pending,
                inPickup:      inPickup,
                delivered:     delivered,
                todayCount:    todayOrders.length,
                onRefresh:     () => context.read<AppProvider>().loadAll(),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Alerts
                    ...lowStock.map((i) => _Alert(
                          icon: Icons.warning_amber_rounded,
                          message: 'Low stock: ${i.label}',
                          color: AppTheme.warning,
                        )),
                    if (unpaid > 0) _Alert(
                      icon: Icons.payments_outlined,
                      message: '$unpaid delivered order${unpaid > 1 ? 's' : ''} awaiting payment',
                      color: AppTheme.danger,
                    ),
                    if (lowStock.isNotEmpty || unpaid > 0) const SizedBox(height: 12),

                    // Daily orders bar chart
                    _DailyOrdersCard(data: last7),
                    const SizedBox(height: 14),

                    // Recent orders + breakdown (equal height)
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 3,
                            child: _RecentOrdersCard(orders: latest, provider: p),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            flex: 2,
                            child: _SalesBreakdownCard(
                              data: p.salesByContainerType,
                              total: p.totalSales,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Business overview + Inventory (stacked)
                    _BusinessCard(provider: p),
                    const SizedBox(height: 14),
                    _InventoryCard(items: p.inventory),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// HEADER
// ══════════════════════════════════════════════════════════════════════════════

class _Header extends StatelessWidget {
  final double netProfit, totalSales, totalExpenses;
  final int pending, inPickup, delivered, todayCount;
  final VoidCallback onRefresh;

  const _Header({
    required this.netProfit,
    required this.totalSales,
    required this.totalExpenses,
    required this.pending,
    required this.inPickup,
    required this.delivered,
    required this.todayCount,
    required this.onRefresh,
  });

  String _fmt(double v) {
    if (v.abs() >= 1000000) return '₱${(v / 1000000).toStringAsFixed(1)}M';
    if (v.abs() >= 1000)    return '₱${(v / 1000).toStringAsFixed(1)}k';
    return '₱${v.toStringAsFixed(0)}';
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dateStr = DateFormat('MMM d, yyyy').format(now);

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
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Top bar ──────────────────────────────────────
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.water_drop_rounded,
                        color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 10),
                  const Text('AquaFresh',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold)),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.calendar_today_rounded,
                            color: Colors.white70, size: 12),
                        const SizedBox(width: 5),
                        Text(dateStr,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: onRefresh,
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.refresh_rounded,
                          color: Colors.white, size: 16),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              // ── Net profit big number ─────────────────────────
              const Text('Net Profit',
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 4),
              Text(
                _fmt(netProfit),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.5),
              ),

              const SizedBox(height: 16),

              // ── Sales & Expenses pills ────────────────────────
              Row(
                children: [
                  _HeaderPill(
                    label: 'Sales',
                    value: _fmt(totalSales),
                    icon: Icons.trending_up_rounded,
                    color: const Color(0xFF4ADE80),
                  ),
                  const SizedBox(width: 10),
                  _HeaderPill(
                    label: 'Expenses',
                    value: _fmt(totalExpenses),
                    icon: Icons.trending_down_rounded,
                    color: const Color(0xFFF87171),
                  ),
                  const SizedBox(width: 10),
                  _HeaderPill(
                    label: "Today",
                    value: '$todayCount orders',
                    icon: Icons.today_rounded,
                    color: const Color(0xFFFBBF24),
                  ),
                ],
              ),

              const SizedBox(height: 18),
              const Divider(color: Colors.white24, height: 1),
              const SizedBox(height: 16),

              // ── Order status chips ────────────────────────────
              Row(
                children: [
                  _StatusChip(label: 'Pending',   value: pending,   color: const Color(0xFFFBBF24)),
                  const SizedBox(width: 8),
                  _StatusChip(label: 'Picked Up', value: inPickup,  color: const Color(0xFF60A5FA)),
                  const SizedBox(width: 8),
                  _StatusChip(label: 'Delivered', value: delivered, color: const Color(0xFF4ADE80)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderPill extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;

  const _HeaderPill({
    required this.label, required this.value,
    required this.icon,  required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, color: color, size: 14),
              const SizedBox(width: 4),
              Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
            ]),
            const SizedBox(height: 4),
            Text(value,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _StatusChip({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Column(
          children: [
            Text('$value',
                style: TextStyle(
                    color: color,
                    fontSize: 22,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text(label,
                style: const TextStyle(color: Colors.white70, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// DAILY ORDERS BAR CHART
// ══════════════════════════════════════════════════════════════════════════════

class _DayData {
  final DateTime date;
  final int count;
  const _DayData({required this.date, required this.count});
}

class _DailyOrdersCard extends StatelessWidget {
  final List<_DayData> data;
  const _DailyOrdersCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final total = data.fold(0, (s, d) => s + d.count);
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Daily orders overview',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                  SizedBox(height: 2),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _kBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('$total in 7 days',
                    style: const TextStyle(
                        color: _kBlue, fontSize: 11, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 100,
            child: CustomPaint(
              painter: _BarChartPainter(data: data, today: today),
              size: Size.infinite,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: data.map((d) {
              final isToday = d.date.day == today.day &&
                  d.date.month == today.month &&
                  d.date.year == today.year;
              return Expanded(
                child: Text(
                  _dayAbbr(d.date.weekday),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                    color: isToday ? _kBlue : Colors.grey,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  String _dayAbbr(int w) =>
      const ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][w];
}

class _BarChartPainter extends CustomPainter {
  final List<_DayData> data;
  final DateTime today;

  _BarChartPainter({required this.data, required this.today});

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final maxCount = data.fold(0, (m, d) => d.count > m ? d.count : m);
    final effectiveMax = maxCount < 1 ? 1 : maxCount;

    final barW = size.width / data.length;
    final pad = barW * 0.28;
    final usableH = size.height - 12;

    // Grid lines
    final gridPaint = Paint()
      ..color = Colors.grey.withValues(alpha: 0.12)
      ..strokeWidth = 1;
    for (int i = 1; i <= 4; i++) {
      final y = usableH * (1 - i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    for (int i = 0; i < data.length; i++) {
      final d = data[i];
      final isToday = d.date.day == today.day &&
          d.date.month == today.month &&
          d.date.year == today.year;

      final barH = (d.count / effectiveMax) * usableH;
      final x = i * barW + pad;
      final w = barW - pad * 2;
      final y = usableH - barH;

      final rr = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y + 12, w, barH),
        const Radius.circular(5),
      );

      canvas.drawRRect(
        rr,
        Paint()
          ..color = isToday
              ? _kBlue
              : _kBlueMid.withValues(alpha: 0.25),
      );

      // Value label on top
      if (d.count > 0) {
        final tp = TextPainter(
          text: TextSpan(
            text: '${d.count}',
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: isToday ? _kBlue : Colors.grey,
            ),
          ),
          textDirection: ui.TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          Offset(x + w / 2 - tp.width / 2, y + 12 - tp.height - 2),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BarChartPainter old) => old.data != data;
}

// ══════════════════════════════════════════════════════════════════════════════
// RECENT ORDERS
// ══════════════════════════════════════════════════════════════════════════════

class _RecentOrdersCard extends StatelessWidget {
  final List<OrderModel> orders;
  final AppProvider provider;

  const _RecentOrdersCard({required this.orders, required this.provider});

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Latest orders',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              const Spacer(),
              Text('${orders.length} shown',
                  style: const TextStyle(fontSize: 11, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 12),
          if (orders.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                  child: Text('No orders yet',
                      style: TextStyle(color: Colors.grey, fontSize: 13))),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 420),
              child: SingleChildScrollView(
                child: Column(
                  children: orders
                      .map((o) => _OrderTile(order: o, provider: provider))
                      .toList(),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  final OrderModel order;
  final AppProvider provider;

  const _OrderTile({required this.order, required this.provider});

  @override
  Widget build(BuildContext context) {
    final customer = provider.getCustomerById(order.customerId);
    final name = customer?.name ?? 'Customer #${order.customerId}';
    final dateStr = DateFormat('MMM d · h:mm a').format(order.createdAt);

    Color statusColor;
    IconData statusIcon;
    switch (order.status) {
      case OrderStatus.pending:
        statusColor = const Color(0xFFFBBF24);
        statusIcon = Icons.hourglass_top_rounded;
        break;
      case OrderStatus.inTransit:
        statusColor = const Color(0xFF60A5FA);
        statusIcon = Icons.local_shipping_outlined;
        break;
      case OrderStatus.delivered:
        statusColor = const Color(0xFF4ADE80);
        statusIcon = Icons.check_circle_outline_rounded;
        break;
    }

    final typeColors = {
      ContainerType.bottle: const Color(0xFF60A5FA),
      ContainerType.roundDispenser: _kBlue,
      ContainerType.slimGallon: const Color(0xFF34D399),
    };
    final typeColor = typeColors[order.containerType] ?? _kBlue;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF8FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.12)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 48,
            decoration: BoxDecoration(
              color: typeColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.water_drop_rounded, color: typeColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(name,
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A2332)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ),
                    const SizedBox(width: 8),
                    Text('₱${order.amount.toStringAsFixed(0)}',
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1A2332))),
                  ],
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 6,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${order.containerType.label} × ${order.quantity}',
                      style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w500),
                    ),
                    Text('·',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade400)),
                    Text(dateStr,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, color: statusColor, size: 11),
                      const SizedBox(width: 3),
                      Text(order.status.label,
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: statusColor)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// SALES BREAKDOWN (donut chart)
// ══════════════════════════════════════════════════════════════════════════════

class _SalesBreakdownCard extends StatelessWidget {
  final Map<ContainerType, double> data;
  final double total;

  const _SalesBreakdownCard({required this.data, required this.total});

  static const _typeColors = {
    ContainerType.bottle:         Color(0xFF60A5FA),
    ContainerType.roundDispenser: _kBlue,
    ContainerType.slimGallon:     Color(0xFF34D399),
  };

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Sales breakdown',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),

          // Donut chart
          Center(
            child: SizedBox(
              width: 120,
              height: 120,
              child: CustomPaint(
                painter: _DonutPainter(
                  data: data,
                  total: total,
                  colors: _typeColors,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Total', style: TextStyle(fontSize: 10, color: Colors.grey)),
                      Text(
                        total >= 1000
                            ? '₱${(total / 1000).toStringAsFixed(1)}k'
                            : '₱${total.toStringAsFixed(0)}',
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: _kBlue),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Legend with bars
          ...ContainerType.values.map((type) {
            final amount = data[type] ?? 0;
            final pct = total > 0 ? amount / total : 0.0;
            final color = _typeColors[type] ?? Colors.grey;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                          width: 8, height: 8,
                          decoration: BoxDecoration(
                              color: color, shape: BoxShape.circle)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(type.label,
                            style: const TextStyle(fontSize: 11),
                            overflow: TextOverflow.ellipsis),
                      ),
                      Text('${(pct * 100).toStringAsFixed(0)}%',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: color)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: pct.toDouble(),
                      backgroundColor: color.withValues(alpha: 0.12),
                      color: color,
                      minHeight: 5,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final Map<ContainerType, double> data;
  final double total;
  final Map<ContainerType, Color> colors;

  _DonutPainter({required this.data, required this.total, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final radius = math.min(cx, cy) - 10;
    const strokeW = 18.0;

    if (total <= 0) {
      canvas.drawCircle(
        Offset(cx, cy),
        radius,
        Paint()
          ..color = Colors.grey.shade200
          ..strokeWidth = strokeW
          ..style = PaintingStyle.stroke,
      );
      return;
    }

    double startAngle = -math.pi / 2;
    const gap = 0.04;

    for (final type in ContainerType.values) {
      final amount = data[type] ?? 0;
      if (amount <= 0) continue;
      final sweep = (amount / total) * (2 * math.pi) - gap;
      if (sweep <= 0) continue;

      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, cy), radius: radius),
        startAngle,
        sweep,
        false,
        Paint()
          ..color = colors[type] ?? Colors.grey
          ..strokeWidth = strokeW
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
      startAngle += sweep + gap;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.total != total;
}

// ══════════════════════════════════════════════════════════════════════════════
// BUSINESS OVERVIEW
// ══════════════════════════════════════════════════════════════════════════════

class _BusinessCard extends StatelessWidget {
  final AppProvider provider;
  const _BusinessCard({required this.provider});

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Business overview',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          Row(
            children: [
              _BizStat(
                icon: Icons.people_outline_rounded,
                label: 'Customers',
                value: '${provider.customers.length}',
                color: const Color(0xFF34D399),
              ),
              const SizedBox(width: 10),
              _BizStat(
                icon: Icons.directions_bike_rounded,
                label: 'Riders',
                value: '${provider.riders.length}',
                color: _kBlue,
              ),
              const SizedBox(width: 10),
              _BizStat(
                icon: Icons.route_rounded,
                label: 'Routes',
                value: '${provider.routes.length}',
                color: const Color(0xFFFBBF24),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // ── Summary footer ───────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: _kBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(child: _FooterStat(
                  label: 'Total Orders',
                  value: '${provider.orders.length}',
                  color: _kBlue,
                )),
                Container(width: 1, height: 28, color: Colors.grey.shade200),
                Expanded(child: _FooterStat(
                  label: 'Delivered',
                  value: '${provider.orders.where((o) => o.status == OrderStatus.delivered).length}',
                  color: const Color(0xFF34D399),
                )),
                Container(width: 1, height: 28, color: Colors.grey.shade200),
                Expanded(child: _FooterStat(
                  label: 'Pending',
                  value: '${provider.orders.where((o) => o.status == OrderStatus.pending).length}',
                  color: const Color(0xFFFBBF24),
                )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FooterStat extends StatelessWidget {
  final String label, value;
  final Color color;
  const _FooterStat({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 2),
        Text(label,
            style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
      ],
    );
  }
}

class _BizStat extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final Color color;

  const _BizStat({required this.icon, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.25), width: 1.2),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(value,
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// INVENTORY
// ══════════════════════════════════════════════════════════════════════════════

class _InventoryCard extends StatelessWidget {
  final List<InventoryItem> items;
  const _InventoryCard({required this.items});

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Inventory status',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          ...items.map((item) {
            final ok = !item.needsRestock;
            final color = ok ? const Color(0xFF34D399) : AppTheme.danger;
            final maxStock = item.stock < item.restockThreshold
                ? item.restockThreshold.toDouble()
                : item.stock.toDouble();
            final progress = maxStock > 0 ? (item.stock / maxStock).clamp(0.0, 1.0) : 0.0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.inventory_2_outlined, size: 14, color: color),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(item.label,
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w600)),
                      ),
                      Text('${item.stock} units',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: color)),
                      if (!ok) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.danger.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text('LOW',
                              style: TextStyle(
                                  color: AppTheme.danger,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress.toDouble(),
                      backgroundColor: color.withValues(alpha: 0.12),
                      color: color,
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// SHARED WIDGETS
// ══════════════════════════════════════════════════════════════════════════════

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _kBlue.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _Alert extends StatelessWidget {
  final IconData icon;
  final String message;
  final Color color;

  const _Alert({required this.icon, required this.message, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message,
                style: TextStyle(
                    color: color, fontSize: 12, fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}
