import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/app_provider.dart';
import '../../../core/models/activity_log.dart';
import '../../../shared/widgets/water_refresh_indicator.dart';
import '../../../shared/widgets/gradient_header.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  String? _filter;
  bool _loading = true;
  final _scrollCtrl = ScrollController();

  static const _categories = [
    (label: 'All',       key: null,        icon: Icons.list_alt_rounded,          color: Color(0xFF546E7A)),
    (label: 'Orders',    key: 'order',     icon: Icons.shopping_cart_outlined,    color: Color(0xFF1565C0)),
    (label: 'Riders',    key: 'rider',     icon: Icons.directions_bike_rounded,   color: Color(0xFFE65100)),
    (label: 'Cleaners',  key: 'cleaner',   icon: Icons.cleaning_services_outlined, color: Color(0xFF00838F)),
    (label: 'Remittance', key: 'remittance', icon: Icons.payments_outlined,       color: Color(0xFF2E7D32)),
    (label: 'Customers', key: 'customer',  icon: Icons.person_outline_rounded,    color: Color(0xFF2E7D32)),
    (label: 'Users',     key: 'user',      icon: Icons.manage_accounts_outlined,  color: Color(0xFF6A1B9A)),
    (label: 'Routes',    key: 'route',     icon: Icons.route_rounded,             color: Color(0xFF283593)),
    (label: 'Schedule',  key: 'schedule',  icon: Icons.event_note_rounded,        color: Color(0xFF00695C)),
    (label: 'Inventory', key: 'inventory', icon: Icons.inventory_2_outlined,      color: Color(0xFF4E342E)),
    (label: 'Expense',   key: 'expense',   icon: Icons.receipt_outlined,          color: Color(0xFFC62828)),
    (label: 'Auth',      key: 'auth',      icon: Icons.lock_outline_rounded,      color: Color(0xFF37474F)),
    (label: 'Settings',  key: 'settings',  icon: Icons.tune_rounded,              color: Color(0xFF546E7A)),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    final max = _scrollCtrl.position.maxScrollExtent;
    if (_scrollCtrl.offset >= max - 200) {
      context.read<AppProvider>().loadMoreActivityLogs();
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    await context.read<AppProvider>().loadActivityLogs(category: _filter);
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _confirmClear(BuildContext ctx) async {
    final confirmed = await showDialog<bool>(
      context: ctx,
      builder: (_) => AlertDialog(
        title: const Text('Clear History'),
        content: const Text('This will permanently delete all activity records. Continue?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await context.read<AppProvider>().clearActivityLogs();
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final logs = p.activityLogs;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FC),
      body: Column(
        children: [
          GradientHeader(
            title: 'Activity History',
            icon: Icons.history_rounded,
            showBackButton: true,
            actions: [
              HeaderIconButton(
                icon: Icons.delete_sweep_outlined,
                tooltip: 'Clear history',
                onPressed: () => _confirmClear(context),
              ),
            ],
          ),
          // ── Filter chips ─────────────────────────────────────────
          Container(
            color: Colors.white,
            height: 52,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final cat = _categories[i];
                final selected = _filter == cat.key;
                return GestureDetector(
                  onTap: () {
                    setState(() => _filter = cat.key);
                    _load();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: selected ? cat.color : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(cat.icon,
                            size: 14,
                            color: selected ? Colors.white : Colors.grey.shade600),
                        const SizedBox(width: 5),
                        Text(
                          cat.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected ? Colors.white : Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1),

          // ── List ─────────────────────────────────────────────────
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : logs.isEmpty
                    ? _EmptyState(filter: _filter)
                    : WaterRefreshIndicator(
                        onRefresh: _load,
                        child: _LogList(
                          logs: logs,
                          scrollController: _scrollCtrl,
                          hasMore: p.hasMoreActivityLogs,
                          loadingMore: p.loadingMoreLogs,
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

// ── Grouped timeline list ─────────────────────────────────────────────────────

class _LogList extends StatelessWidget {
  final List<ActivityLog> logs;
  final ScrollController scrollController;
  final bool hasMore;
  final bool loadingMore;

  const _LogList({
    required this.logs,
    required this.scrollController,
    required this.hasMore,
    required this.loadingMore,
  });

  @override
  Widget build(BuildContext context) {
    final grouped = <String, List<ActivityLog>>{};
    for (final log in logs) {
      final label = _dateLabel(log.dateTime);
      grouped.putIfAbsent(label, () => []).add(log);
    }
    final sections = grouped.entries.toList();

    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: sections.length + 1, // +1 for footer
      itemBuilder: (_, i) {
        if (i == sections.length) {
          return _PageFooter(hasMore: hasMore, loadingMore: loadingMore);
        }
        final section = sections[i];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DateHeader(label: section.key),
            ...section.value.map((log) => _LogTile(log: log)),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }

  String _dateLabel(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(d).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff < 7) return _weekdayName(dt.weekday);
    return '${_monthName(dt.month)} ${dt.day}, ${dt.year}';
  }

  String _weekdayName(int w) =>
      const ['', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'][w];

  String _monthName(int m) =>
      const ['', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][m];
}

class _PageFooter extends StatelessWidget {
  final bool hasMore;
  final bool loadingMore;
  const _PageFooter({required this.hasMore, required this.loadingMore});

  @override
  Widget build(BuildContext context) {
    if (loadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (!hasMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(child: Divider(color: Colors.grey.shade200)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'End of history',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade400),
              ),
            ),
            Expanded(child: Divider(color: Colors.grey.shade200)),
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

class _DateHeader extends StatelessWidget {
  final String label;
  const _DateHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Row(
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w700, color: Colors.grey)),
          const SizedBox(width: 8),
          Expanded(child: Divider(color: Colors.grey.shade200, height: 1)),
        ],
      ),
    );
  }
}

// ── Single log tile ───────────────────────────────────────────────────────────

class _LogTile extends StatelessWidget {
  final ActivityLog log;
  const _LogTile({required this.log});

  static const _catMeta = <String, ({IconData icon, Color color})>{
    'order':     (icon: Icons.shopping_cart_outlined,    color: Color(0xFF1565C0)),
    'rider':     (icon: Icons.directions_bike_rounded,   color: Color(0xFFE65100)),
    'customer':  (icon: Icons.person_outline_rounded,    color: Color(0xFF2E7D32)),
    'user':      (icon: Icons.manage_accounts_outlined,  color: Color(0xFF6A1B9A)),
    'route':     (icon: Icons.route_rounded,             color: Color(0xFF283593)),
    'schedule':  (icon: Icons.event_note_rounded,        color: Color(0xFF00695C)),
    'inventory': (icon: Icons.inventory_2_outlined,      color: Color(0xFF4E342E)),
    'expense':   (icon: Icons.receipt_outlined,          color: Color(0xFFC62828)),
    'auth':      (icon: Icons.lock_outline_rounded,      color: Color(0xFF37474F)),
    'settings':  (icon: Icons.tune_rounded,              color: Color(0xFF546E7A)),
  };

  @override
  Widget build(BuildContext context) {
    final meta = _catMeta[log.category] ??
        (icon: Icons.circle_outlined, color: Colors.grey);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),

          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: meta.color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(meta.icon, size: 18, color: meta.color),
          ),
          const SizedBox(width: 12),

          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(log.action,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(log.description,
                      style: TextStyle(
                          fontSize: 12, color: Colors.grey.shade600)),
                ],
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Text(
              _relativeTime(log.dateTime),
              style: TextStyle(fontSize: 11, color: Colors.grey.shade400),
            ),
          ),
        ],
      ),
    );
  }

  String _relativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final String? filter;
  const _EmptyState({this.filter});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history_rounded, size: 56, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            filter == null ? 'No activity yet' : 'No ${filter!} activity',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade500),
          ),
          const SizedBox(height: 6),
          Text(
            'Actions you take will appear here.',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade400),
          ),
        ],
      ),
    );
  }
}
