import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/app_provider.dart';
import '../../../core/models/container_model.dart';
import '../../../core/models/customer.dart';
import '../../../core/models/route_model.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/water_fab.dart';
import '../../../shared/widgets/water_refresh_indicator.dart';

const _kBlue     = Color(0xFF1565C0);
const _kBlueMid  = Color(0xFF1E88E5);
const _kBlueDark = Color(0xFF0D47A1);
const _kBg       = Color(0xFFEFF6FF);
const _kPerPage  = 8;

enum _Filter { all, isNew, old }

// ══════════════════════════════════════════════════════════════════════════════
// SCREEN
// ══════════════════════════════════════════════════════════════════════════════

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final _searchCtrl = TextEditingController();
  String _search = '';
  _Filter _filter = _Filter.all;
  int _page = 0;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Customer> _applyFilter(List<Customer> all) {
    return all.where((c) {
      final q = _search.toLowerCase();
      final matchSearch = q.isEmpty ||
          c.name.toLowerCase().contains(q) ||
          (c.address?.toLowerCase().contains(q) ?? false);
      final matchFilter = _filter == _Filter.all ||
          (_filter == _Filter.isNew && c.isNew) ||
          (_filter == _Filter.old && !c.isNew);
      return matchSearch && matchFilter;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final all = p.customers;
    final filtered = _applyFilter(all);

    final totalPages = (filtered.length / _kPerPage).ceil().clamp(1, 9999);
    final page      = _page.clamp(0, totalPages - 1);
    final start     = page * _kPerPage;
    final end       = (start + _kPerPage).clamp(0, filtered.length);
    final visible   = filtered.sublist(start, end);

    return Scaffold(
      backgroundColor: _kBg,
      body: Column(
        children: [
          _Header(
            total: all.length,
            newCount: all.where((c) => c.isNew).length,
            oldCount: all.where((c) => !c.isNew).length,
            filtered: filtered.length,
          ),
          _SearchFilterBar(
            controller: _searchCtrl,
            search: _search,
            filter: _filter,
            onSearchChanged: (v) => setState(() { _search = v; _page = 0; }),
            onSearchCleared: () {
              _searchCtrl.clear();
              setState(() { _search = ''; _page = 0; });
            },
            onFilterChanged: (f) => setState(() { _filter = f; _page = 0; }),
          ),
          Expanded(
            child: filtered.isEmpty
                ? _EmptyState(hasFilter: _search.isNotEmpty || _filter != _Filter.all)
                : WaterRefreshIndicator(
                    onRefresh: () async => context.read<AppProvider>().loadAll(),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
                      itemCount: visible.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final c = visible[i];
                        final orders = p.getOrdersForCustomer(c.id!);
                        final route = c.routeId != null
                            ? p.routes.where((r) => r.id == c.routeId).firstOrNull
                            : null;
                        final containers = p.getContainersForCustomerSync(c.id!);
                        return _CustomerCard(
                          customer: c,
                          orderCount: orders.length,
                          routeName: route?.name,
                          containers: containers,
                          onEdit: () => _showEditDialog(context, c),
                          onDelete: () => _confirmDelete(context, c.id!),
                        );
                      },
                    ),
                  ),
          ),
          if (filtered.length > _kPerPage)
            _PaginationBar(
              page: page,
              totalPages: totalPages,
              rangeStart: start + 1,
              rangeEnd: end,
              total: filtered.length,
              onPrev: page > 0 ? () => setState(() => _page = page - 1) : null,
              onNext: page < totalPages - 1 ? () => setState(() => _page = page + 1) : null,
            ),
        ],
      ),
      floatingActionButton: WaterFabExtended(
        onPressed: () => _showAddDialog(context),
        backgroundColor: _kBlue,
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Add Customer'),
      ),
    );
  }

  // ── Dialogs ───────────────────────────────────────────────────────────────

  void _showAddDialog(BuildContext context) {
    final nameCtrl    = TextEditingController();
    final addressCtrl = TextEditingController();
    final selected    = <ContainerType>{ContainerType.slimGallon};
    final quantities  = <ContainerType, int>{ContainerType.slimGallon: 1};
    int?  routeId;
    bool  isNew = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, ss) {
          final p = ctx.read<AppProvider>();
          return AlertDialog(
            title: const Text('Add Customer'),
            content: _CustomerForm(
              nameCtrl: nameCtrl,
              addressCtrl: addressCtrl,
              selectedContainers: selected,
              quantities: quantities,
              routeId: routeId,
              isNew: isNew,
              routes: p.routes,
              onRouteChanged: (v) => ss(() => routeId = v),
              onIsNewChanged: (v) => ss(() => isNew = v),
              onContainerChanged: (t, v) => ss(() {
                if (v) { selected.add(t); quantities[t] = 1; }
                else if (selected.length > 1) { selected.remove(t); quantities.remove(t); }
              }),
              onQtyChanged: (t, v) => ss(() => quantities[t] = v),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel')),
              FilledButton(
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty) return;
                  await context.read<AppProvider>().addCustomer(
                        nameCtrl.text.trim(),
                        selected.toList(),
                        isNew: isNew,
                        routeId: routeId,
                        address: addressCtrl.text.trim().isEmpty ? null : addressCtrl.text.trim(),
                        quantities: Map.of(quantities),
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Add'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showEditDialog(BuildContext context, Customer c) {
    final p           = context.read<AppProvider>();
    final nameCtrl    = TextEditingController(text: c.name);
    final addressCtrl = TextEditingController(text: c.address ?? '');
    final selected    = <ContainerType>{
      ...p.getContainersForCustomerSync(c.id!).map((ct) => ct.type)
    };
    if (selected.isEmpty) selected.add(ContainerType.slimGallon);
    final quantities  = <ContainerType, int>{for (final t in selected) t: 1};
    int?  routeId     = c.routeId;
    bool  isNew       = c.isNew;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, ss) {
          final p2 = ctx.read<AppProvider>();
          return AlertDialog(
            title: const Text('Edit Customer'),
            content: _CustomerForm(
              nameCtrl: nameCtrl,
              addressCtrl: addressCtrl,
              selectedContainers: selected,
              quantities: quantities,
              routeId: routeId,
              isNew: isNew,
              routes: p2.routes,
              onRouteChanged: (v) => ss(() => routeId = v),
              onIsNewChanged: (v) => ss(() => isNew = v),
              onContainerChanged: (t, v) => ss(() {
                if (v) { selected.add(t); quantities[t] = 1; }
                else if (selected.length > 1) { selected.remove(t); quantities.remove(t); }
              }),
              onQtyChanged: (t, v) => ss(() => quantities[t] = v),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel')),
              FilledButton(
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty) return;
                  final addr = addressCtrl.text.trim();
                  await context.read<AppProvider>().updateCustomer(
                        Customer(
                          id: c.id,
                          name: nameCtrl.text.trim(),
                          address: addr.isEmpty ? null : addr,
                          routeId: routeId,
                          isNew: isNew,
                          createdAt: c.createdAt,
                        ),
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmDelete(BuildContext context, int id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Customer'),
        content: const Text('Delete this customer and all their data?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () {
              context.read<AppProvider>().deleteCustomer(id);
              Navigator.pop(context);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// HEADER
// ══════════════════════════════════════════════════════════════════════════════

class _Header extends StatelessWidget {
  final int total, newCount, oldCount, filtered;
  const _Header({
    required this.total,
    required this.newCount,
    required this.oldCount,
    required this.filtered,
  });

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
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('Customers',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold)),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text('$total total',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _StatPill(label: 'New', value: newCount, color: const Color(0xFF4ADE80)),
                  const SizedBox(width: 10),
                  _StatPill(label: 'Old', value: oldCount, color: const Color(0xFF60A5FA)),
                  const SizedBox(width: 10),
                  _StatPill(label: 'Shown', value: filtered, color: const Color(0xFFFBBF24)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  const _StatPill({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Column(
          children: [
            Text('$value',
                style: TextStyle(
                    color: color, fontSize: 20, fontWeight: FontWeight.bold)),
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
// SEARCH + FILTER BAR
// ══════════════════════════════════════════════════════════════════════════════

class _SearchFilterBar extends StatelessWidget {
  final TextEditingController controller;
  final String search;
  final _Filter filter;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onSearchCleared;
  final ValueChanged<_Filter> onFilterChanged;

  const _SearchFilterBar({
    required this.controller,
    required this.search,
    required this.filter,
    required this.onSearchChanged,
    required this.onSearchCleared,
    required this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: controller,
            onChanged: onSearchChanged,
            decoration: InputDecoration(
              hintText: 'Search by name or address…',
              hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
              prefixIcon: Icon(Icons.search_rounded, size: 20, color: Colors.grey.shade400),
              suffixIcon: search.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: onSearchCleared,
                    )
                  : null,
              filled: true,
              fillColor: _kBg,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _kBlue, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _FilterChip(label: 'All',  filter: _Filter.all,   active: filter, onTap: onFilterChanged, color: _kBlue),
              const SizedBox(width: 8),
              _FilterChip(label: 'New',  filter: _Filter.isNew, active: filter, onTap: onFilterChanged, color: AppTheme.success),
              const SizedBox(width: 8),
              _FilterChip(label: 'Old',  filter: _Filter.old,   active: filter, onTap: onFilterChanged, color: _kBlueMid),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final _Filter filter;
  final _Filter active;
  final Color color;
  final ValueChanged<_Filter> onTap;

  const _FilterChip({
    required this.label,
    required this.filter,
    required this.active,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final selected = active == filter;
    return GestureDetector(
      onTap: () => onTap(filter),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? color : _kBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? color : Colors.grey.shade200,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : Colors.grey.shade600,
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// CUSTOMER CARD
// ══════════════════════════════════════════════════════════════════════════════

class _CustomerCard extends StatelessWidget {
  final Customer customer;
  final int orderCount;
  final String? routeName;
  final List<ContainerModel> containers;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _CustomerCard({
    required this.customer,
    required this.orderCount,
    required this.routeName,
    required this.containers,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final c = customer;
    final isNew = c.isNew;
    final accent = isNew ? AppTheme.success : _kBlueMid;
    final initial = c.name.isNotEmpty ? c.name[0].toUpperCase() : '?';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: _kBlue.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),

          // Avatar
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(initial,
                  style: TextStyle(
                      color: accent,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(width: 12),

          // Content
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name + badge
                  Row(
                    children: [
                      Flexible(
                        child: Text(c.name,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.bold),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ),
                      const SizedBox(width: 6),
                      _Badge(isNew: isNew),
                    ],
                  ),
                  const SizedBox(height: 4),

                  // Meta row: orders, route
                  Row(
                    children: [
                      Icon(Icons.receipt_long_outlined,
                          size: 12, color: Colors.grey.shade400),
                      const SizedBox(width: 3),
                      Text('$orderCount orders',
                          style: TextStyle(
                              fontSize: 11, color: Colors.grey.shade500)),
                      const SizedBox(width: 10),
                      Icon(Icons.route_rounded,
                          size: 12, color: Colors.grey.shade400),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          routeName ?? 'No route',
                          style: TextStyle(
                              fontSize: 11, color: Colors.grey.shade500),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),

                  // Address
                  if (c.address != null && c.address!.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Icon(Icons.location_on_outlined,
                            size: 12, color: Colors.grey.shade400),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(c.address!,
                              style: TextStyle(
                                  fontSize: 11, color: Colors.grey.shade500),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                        ),
                      ],
                    ),
                  ],

                  // Container chips
                  if (containers.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: containers
                          .map((ct) => _ContainerTag(label: ct.type.label))
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Actions
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: Icon(Icons.edit_outlined,
                    size: 18, color: Colors.grey.shade500),
                onPressed: onEdit,
                tooltip: 'Edit',
                visualDensity: VisualDensity.compact,
              ),
              IconButton(
                icon: Icon(Icons.delete_outline_rounded,
                    size: 18, color: Colors.red.shade300),
                onPressed: onDelete,
                tooltip: 'Delete',
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final bool isNew;
  const _Badge({required this.isNew});

  @override
  Widget build(BuildContext context) {
    final color = isNew ? AppTheme.success : Colors.grey;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        isNew ? 'New' : 'Old',
        style: TextStyle(
            fontSize: 10, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }
}

class _ContainerTag extends StatelessWidget {
  final String label;
  const _ContainerTag({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: _kBlue.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _kBlue.withValues(alpha: 0.2)),
      ),
      child: Text(label,
          style: const TextStyle(
              fontSize: 10, color: _kBlue, fontWeight: FontWeight.w500)),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// PAGINATION BAR
// ══════════════════════════════════════════════════════════════════════════════

class _PaginationBar extends StatelessWidget {
  final int page, totalPages, rangeStart, rangeEnd, total;
  final VoidCallback? onPrev, onNext;

  const _PaginationBar({
    required this.page,
    required this.totalPages,
    required this.rangeStart,
    required this.rangeEnd,
    required this.total,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          // Range label
          Expanded(
            child: Text(
              'Showing $rangeStart–$rangeEnd of $total',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
            ),
          ),

          // Page dots
          ...List.generate(totalPages, (i) {
            final active = i == page;
            return GestureDetector(
              onTap: () {
                // handled via prev/next for now; dots are visual only
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: active ? 18 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: active ? _kBlue : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            );
          }),

          const SizedBox(width: 12),

          // Prev / Next buttons
          _PageBtn(
            icon: Icons.chevron_left_rounded,
            enabled: onPrev != null,
            onTap: onPrev,
          ),
          const SizedBox(width: 6),
          _PageBtn(
            icon: Icons.chevron_right_rounded,
            enabled: onNext != null,
            onTap: onNext,
          ),
        ],
      ),
    );
  }
}

class _PageBtn extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback? onTap;
  const _PageBtn({required this.icon, required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: enabled ? _kBlue : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon,
            size: 20,
            color: enabled ? Colors.white : Colors.grey.shade400),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// EMPTY STATE
// ══════════════════════════════════════════════════════════════════════════════

class _EmptyState extends StatelessWidget {
  final bool hasFilter;
  const _EmptyState({required this.hasFilter});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            hasFilter ? Icons.search_off_rounded : Icons.people_outline_rounded,
            size: 64,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 16),
          Text(
            hasFilter ? 'No customers match your filter' : 'No customers yet',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade500),
          ),
          const SizedBox(height: 6),
          Text(
            hasFilter ? 'Try a different search or filter.' : 'Tap + to add your first customer.',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade400),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// CUSTOMER FORM (shared between Add and Edit dialogs)
// ══════════════════════════════════════════════════════════════════════════════

class _CustomerForm extends StatelessWidget {
  final TextEditingController nameCtrl, addressCtrl;
  final Set<ContainerType> selectedContainers;
  final Map<ContainerType, int> quantities;
  final int? routeId;
  final bool isNew;
  final List<RouteModel> routes;
  final ValueChanged<int?> onRouteChanged;
  final ValueChanged<bool> onIsNewChanged;
  final void Function(ContainerType, bool) onContainerChanged;
  final void Function(ContainerType, int) onQtyChanged;

  const _CustomerForm({
    required this.nameCtrl,
    required this.addressCtrl,
    required this.selectedContainers,
    required this.quantities,
    required this.routeId,
    required this.isNew,
    required this.routes,
    required this.onRouteChanged,
    required this.onIsNewChanged,
    required this.onContainerChanged,
    required this.onQtyChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Customer Type',
              style: TextStyle(
                  fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _TypeButton(
                  label: 'New Customer',
                  icon: Icons.fiber_new,
                  selected: isNew,
                  color: AppTheme.success,
                  onTap: () => onIsNewChanged(true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TypeButton(
                  label: 'Old Customer',
                  icon: Icons.person,
                  selected: !isNew,
                  color: AppTheme.primary,
                  onTap: () => onIsNewChanged(false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: nameCtrl,
            decoration: const InputDecoration(labelText: 'Customer Name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: addressCtrl,
            decoration: const InputDecoration(
              labelText: 'Address / Location',
              hintText: 'e.g. 123 Mabini St, Brgy. San Jose',
              prefixIcon: Icon(Icons.location_on),
            ),
            maxLines: 2,
          ),
          const SizedBox(height: 12),
          const Text('Container Types',
              style: TextStyle(
                  fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: ContainerType.values.map((t) {
              final sel = selectedContainers.contains(t);
              return FilterChip(
                label: Text(t.label),
                selected: sel,
                onSelected: (v) => onContainerChanged(t, v),
              );
            }).toList(),
          ),
          if (isNew) ...[
            const SizedBox(height: 12),
            const Text('Gallon Purchase Quantity',
                style: TextStyle(
                    fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            ...selectedContainers.map((t) {
              final qty = quantities[t] ?? 1;
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Expanded(
                        child: Text(t.label,
                            style: const TextStyle(fontSize: 13))),
                    _QtyButton(
                      icon: Icons.remove,
                      onTap: qty > 1 ? () => onQtyChanged(t, qty - 1) : null,
                    ),
                    SizedBox(
                      width: 36,
                      child: Text('$qty',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                    _QtyButton(
                      icon: Icons.add,
                      onTap: () => onQtyChanged(t, qty + 1),
                    ),
                  ],
                ),
              );
            }),
          ],
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            decoration: const InputDecoration(labelText: 'Assign to Route'),
            initialValue: routeId,
            items: [
              const DropdownMenuItem(value: null, child: Text('— No route —')),
              ...routes.map((r) =>
                  DropdownMenuItem(value: r.id, child: Text('${r.name} (${r.daysLabel})'))),
            ],
            onChanged: onRouteChanged,
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isNew
                  ? AppTheme.success.withValues(alpha: 0.08)
                  : Colors.grey.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline,
                    size: 14, color: isNew ? AppTheme.success : Colors.grey),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isNew
                        ? 'A pending order will be created for the gallon — recorded as a sale when delivered.'
                        : 'No gallon order created — customer already has their own.',
                    style: TextStyle(
                        fontSize: 12,
                        color: isNew ? AppTheme.success : Colors.grey),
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
// SHARED HELPER WIDGETS
// ══════════════════════════════════════════════════════════════════════════════

class _QtyButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _QtyButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: onTap != null
              ? AppTheme.primary.withValues(alpha: 0.1)
              : Colors.grey.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon,
            size: 16,
            color: onTap != null ? AppTheme.primary : Colors.grey.shade400),
      ),
    );
  }
}

class _TypeButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _TypeButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.12) : Colors.transparent,
          border: Border.all(
            color: selected ? color : Colors.grey.shade300,
            width: selected ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: selected ? color : Colors.grey),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                color: selected ? color : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
