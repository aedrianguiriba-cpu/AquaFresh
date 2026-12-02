import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/app_provider.dart';
import '../../../core/models/order_model.dart';
import '../../../core/models/container_model.dart';
import '../../../core/models/expense.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/gradient_header.dart';

const _pageSize = 20;

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  late int _year;
  late int _month;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    final now = DateTime.now();
    _year = now.year;
    _month = now.month;
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  void _shiftMonth(int delta) {
    setState(() {
      final shifted = DateTime(_year, _month + delta);
      _year = shifted.year;
      _month = shifted.month;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final now = DateTime.now();
    final isCurrentMonth = _year == now.year && _month == now.month;

    final sales = p.orders
        .where((o) =>
            o.status == OrderStatus.delivered &&
            o.date.year == _year &&
            o.date.month == _month)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final periodTotal = sales.fold(0.0, (sum, o) => sum + o.amount);
    final monthLabel = DateFormat('MMMM yyyy').format(DateTime(_year, _month));

    return Scaffold(
      body: Column(
        children: [
          GradientHeader(
            title: 'Sales Tracker',
            icon: Icons.bar_chart_rounded,
            showBackButton: true,
            actions: [
              HeaderTextButton(
                icon: Icons.remove_circle_outline,
                label: 'Expense',
                onPressed: () => _AddExpenseButton.show(context),
              ),
            ],
            bottom: HeaderTabBar(
              controller: _tab,
              tabs: const [
                Tab(text: 'Transactions'),
                Tab(text: 'Breakdown'),
              ],
            ),
          ),
          // Month / year navigator
          Container(
            color: AppTheme.primary.withValues(alpha: 0.06),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left, size: 22),
                  color: AppTheme.primary,
                  splashRadius: 20,
                  onPressed: () => _shiftMonth(-1),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      // Let user jump to any month via a year/month picker dialog
                      final picked = await _pickMonthYear(
                          context, _year, _month);
                      if (picked != null) {
                        setState(() {
                          _year = picked.year;
                          _month = picked.month;
                        });
                      }
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          monthLabel,
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primary),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_drop_down,
                            color: AppTheme.primary, size: 18),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right, size: 22),
                  color: isCurrentMonth
                      ? Colors.grey.shade300
                      : AppTheme.primary,
                  splashRadius: 20,
                  onPressed:
                      isCurrentMonth ? null : () => _shiftMonth(1),
                ),
              ],
            ),
          ),

          // Total header
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$monthLabel Sales',
                          style: const TextStyle(
                              fontSize: 12, color: Colors.grey)),
                      Text(
                        '₱${periodTotal.toStringAsFixed(2)}',
                        style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.success),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${sales.length} transaction${sales.length == 1 ? '' : 's'}',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    Text(
                      '${sales.map((o) => o.quantity).fold(0, (a, b) => a + b)} units',
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primary),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          Expanded(
            child: TabBarView(
              controller: _tab,
              children: [
                _TransactionsTab(
                    sales: sales, provider: p, year: _year, month: _month),
                _BreakdownTab(year: _year, month: _month),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<DateTime?> _pickMonthYear(
    BuildContext context, int currentYear, int currentMonth) async {
  int year = currentYear;
  final now = DateTime.now();

  return showDialog<DateTime>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final canGoForward = year < now.year;

        return AlertDialog(
          title: const Text('Select Month & Year'),
          contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Year row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    color: AppTheme.primary,
                    splashRadius: 20,
                    onPressed: () => setState(() => year--),
                  ),
                  Text('$year',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold)),
                  IconButton(
                    icon: Icon(Icons.chevron_right,
                        color: canGoForward
                            ? AppTheme.primary
                            : Colors.grey.shade300),
                    splashRadius: 20,
                    onPressed: canGoForward
                        ? () => setState(() => year++)
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              // ── Month grid — 3 rows × 4 cols built manually (no GridView)
              ...List.generate(3, (row) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: List.generate(4, (col) {
                      final m = row * 4 + col + 1;
                      final isFuture = year == now.year && m > now.month;
                      final isSelected =
                          m == currentMonth && year == currentYear;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(left: col > 0 ? 6 : 0),
                          child: _MonthCell(
                            label: DateFormat('MMM')
                                .format(DateTime(year, m)),
                            selected: isSelected,
                            disabled: isFuture,
                            onTap: isFuture
                                ? null
                                : () => Navigator.pop(
                                    ctx, DateTime(year, m)),
                          ),
                        ),
                      );
                    }),
                  ),
                );
              }),
              const SizedBox(height: 4),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
          ],
        );
      },
    ),
  );
}

class _MonthCell extends StatelessWidget {
  final String label;
  final bool selected;
  final bool disabled;
  final VoidCallback? onTap;

  const _MonthCell({
    required this.label,
    required this.selected,
    required this.disabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? AppTheme.primary
        : disabled
            ? Colors.grey.shade100
            : AppTheme.primary.withValues(alpha: 0.07);
    final fg = selected
        ? Colors.white
        : disabled
            ? Colors.grey.shade400
            : AppTheme.primary;

    return ClipRRect(
      borderRadius: BorderRadius.circular(7),
      child: Material(
        color: bg,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 36,
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: fg),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── TRANSACTIONS TAB ─────────────────────────────────────────────────────────

class _TransactionsTab extends StatefulWidget {
  final List<OrderModel> sales;
  final AppProvider provider;
  final int year;
  final int month;
  const _TransactionsTab(
      {required this.sales,
      required this.provider,
      required this.year,
      required this.month});

  @override
  State<_TransactionsTab> createState() => _TransactionsTabState();
}

class _TransactionsTabState extends State<_TransactionsTab> {
  int _page = 0;

  @override
  void didUpdateWidget(_TransactionsTab old) {
    super.didUpdateWidget(old);
    // Reset to first page when month/year changes
    if (old.year != widget.year || old.month != widget.month) {
      _page = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sales = widget.sales;

    if (sales.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.receipt_long_outlined, size: 48, color: Colors.grey),
            SizedBox(height: 10),
            Text('No sales this month',
                style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    final pageStart = _page * _pageSize;
    final pageEnd = (pageStart + _pageSize).clamp(0, sales.length);
    final pageSales = sales.sublist(pageStart, pageEnd);

    // Group this page's items by date
    final grouped = <String, List<OrderModel>>{};
    for (final o in pageSales) {
      final key = DateFormat('EEEE, MMM dd').format(o.date);
      grouped.putIfAbsent(key, () => []).add(o);
    }

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: 8),
            itemCount: grouped.length,
            itemBuilder: (_, i) {
              final dateLabel = grouped.keys.elementAt(i);
              final dayOrders = grouped[dateLabel]!;
              final dayTotal = dayOrders.fold(0.0, (s, o) => s + o.amount);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                    child: Row(
                      children: [
                        Text(dateLabel,
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey)),
                        const Spacer(),
                        Text('₱${dayTotal.toStringAsFixed(0)}',
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.success)),
                      ],
                    ),
                  ),
                  ...dayOrders.map((o) {
                    final customer =
                        widget.provider.getCustomerById(o.customerId);
                    return Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 3),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _sourceColor(o.source)
                                    .withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(_sourceIcon(o.source),
                                  size: 16, color: _sourceColor(o.source)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(customer?.name ?? 'Unknown',
                                      style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      Text(o.containerType.label,
                                          style: const TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey)),
                                      const SizedBox(width: 6),
                                      Text('×${o.quantity}',
                                          style: const TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey)),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 5, vertical: 1),
                                        decoration: BoxDecoration(
                                          color: _sourceColor(o.source)
                                              .withValues(alpha: 0.10),
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        child: Text(o.source.label,
                                            style: TextStyle(
                                                fontSize: 10,
                                                color:
                                                    _sourceColor(o.source))),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '₱${o.amount.toStringAsFixed(0)}',
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.success),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              );
            },
          ),
        ),
        // ── Pagination bar
        _PaginationBar(
          page: _page,
          totalPages: (sales.length / _pageSize).ceil(),
          totalItems: sales.length,
          onPrev: _page > 0 ? () => setState(() => _page--) : null,
          onNext: (_page + 1) * _pageSize < sales.length
              ? () => setState(() => _page++)
              : null,
        ),
      ],
    );
  }
}

class _PaginationBar extends StatelessWidget {
  final int page;
  final int totalPages;
  final int totalItems;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  const _PaginationBar({
    required this.page,
    required this.totalPages,
    required this.totalItems,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final start = page * _pageSize + 1;
    final end = ((page + 1) * _pageSize).clamp(0, totalItems);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Text(
            '$start–$end of $totalItems',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const Spacer(),
          _PageBtn(
            icon: Icons.chevron_left,
            onTap: onPrev,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              '${page + 1} / $totalPages',
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
          _PageBtn(
            icon: Icons.chevron_right,
            onTap: onNext,
          ),
        ],
      ),
    );
  }
}

class _PageBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _PageBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: enabled
              ? AppTheme.primary.withValues(alpha: 0.08)
              : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon,
            size: 18,
            color: enabled ? AppTheme.primary : Colors.grey.shade400),
      ),
    );
  }
}

// ── BREAKDOWN TAB ────────────────────────────────────────────────────────────

class _BreakdownTab extends StatelessWidget {
  final int year;
  final int month;
  const _BreakdownTab({required this.year, required this.month});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();

    final filteredSales = p.orders
        .where((o) =>
            o.status == OrderStatus.delivered &&
            o.date.year == year &&
            o.date.month == month)
        .toList();

    final periodTotal =
        filteredSales.fold(0.0, (s, o) => s + o.amount);

    // By source
    final bySource = <OrderSource, double>{};
    for (final o in filteredSales) {
      bySource[o.source] = (bySource[o.source] ?? 0) + o.amount;
    }

    // By container type
    final byType = <ContainerType, double>{};
    for (final o in filteredSales) {
      byType[o.containerType] = (byType[o.containerType] ?? 0) + o.amount;
    }

    // Top customers
    final byCustomer = <int, double>{};
    for (final o in filteredSales) {
      byCustomer[o.customerId] =
          (byCustomer[o.customerId] ?? 0) + o.amount;
    }
    final topCustomers = byCustomer.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        // ── P&L snapshot
        Row(
          children: [
            Expanded(
              child: _KpiCard(
                label: 'Sales',
                value: '₱${periodTotal.toStringAsFixed(0)}',
                icon: Icons.trending_up_rounded,
                color: AppTheme.success,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _KpiCard(
                label: 'Expenses',
                value: '₱${p.totalExpenses.toStringAsFixed(0)}',
                icon: Icons.trending_down_rounded,
                color: AppTheme.danger,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _KpiCard(
                label: 'Profit',
                value:
                    '₱${(periodTotal - p.totalExpenses).toStringAsFixed(0)}',
                icon: Icons.account_balance_wallet_outlined,
                color: (periodTotal - p.totalExpenses) >= 0
                    ? AppTheme.primary
                    : AppTheme.danger,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // ── By source
        const _BreakdownHeader(
            icon: Icons.layers_outlined, title: 'Sales by Source'),
        const SizedBox(height: 8),
        if (bySource.isEmpty)
          const _EmptyBreakdown()
        else
          ...OrderSource.values
              .where((src) => (bySource[src] ?? 0) > 0)
              .map((src) => _BreakdownRow(
                    icon: _sourceIcon(src),
                    label: src.label,
                    amount: bySource[src]!,
                    total: periodTotal,
                    color: _sourceColor(src),
                  )),

        const SizedBox(height: 20),

        // ── By container type
        const _BreakdownHeader(
            icon: Icons.water_drop_outlined, title: 'Sales by Product'),
        const SizedBox(height: 8),
        if (byType.isEmpty)
          const _EmptyBreakdown()
        else
          ...ContainerType.values
              .where((t) => (byType[t] ?? 0) > 0)
              .map((t) => _BreakdownRow(
                    icon: Icons.water_drop,
                    label: t.label,
                    amount: byType[t]!,
                    total: periodTotal,
                    color: _containerColor(t),
                  )),

        const SizedBox(height: 20),

        // ── Top customers
        const _BreakdownHeader(
            icon: Icons.people_outline, title: 'Top Customers'),
        const SizedBox(height: 8),
        if (topCustomers.isEmpty)
          const _EmptyBreakdown()
        else
          ...topCustomers.take(5).map((e) {
            final customer = p.getCustomerById(e.key);
            return _BreakdownRow(
              icon: Icons.person_outline,
              label: customer?.name ?? 'Unknown',
              amount: e.value,
              total: periodTotal,
              color: AppTheme.primary,
              subtitle:
                  '${filteredSales.where((o) => o.customerId == e.key).length} orders',
            );
          }),

        const SizedBox(height: 20),

        // ── Expense breakdown (compact)
        const _BreakdownHeader(
            icon: Icons.receipt_outlined, title: 'Expense Breakdown'),
        const SizedBox(height: 8),
        if (p.expenses.isEmpty)
          const _EmptyBreakdown()
        else
          ...ExpenseCategory.values
              .where((cat) => (p.expensesByCategory[cat] ?? 0) > 0)
              .map((cat) => _BreakdownRow(
                    icon: _expenseIcon(cat),
                    label: cat.label,
                    amount: p.expensesByCategory[cat]!,
                    total: p.totalExpenses,
                    color: _expenseColor(cat),
                  )),
      ],
    );
  }
}

class _AddExpenseButton {
  static void show(BuildContext context) {
    final descCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    ExpenseCategory category = ExpenseCategory.gas;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Record Expense'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: descCtrl,
                decoration:
                    const InputDecoration(labelText: 'Description'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountCtrl,
                decoration: const InputDecoration(
                    labelText: 'Amount (₱)', prefixText: '₱'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<ExpenseCategory>(
                decoration: const InputDecoration(labelText: 'Category'),
                initialValue: category,
                items: ExpenseCategory.values
                    .map((c) => DropdownMenuItem(
                        value: c, child: Text(c.label)))
                    .toList(),
                onChanged: (v) => setState(() => category = v!),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final desc = descCtrl.text.trim();
                final amount = double.tryParse(amountCtrl.text) ?? 0;
                if (desc.isEmpty || amount <= 0) return;
                await context.read<AppProvider>().addExpense(Expense(
                      description: desc,
                      amount: amount,
                      category: category,
                    ));
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── SHARED WIDGETS ───────────────────────────────────────────────────────────

class _KpiCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _KpiCard(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(height: 6),
          Text(value,
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.bold, color: color)),
          Text(label,
              style: const TextStyle(fontSize: 10, color: Colors.grey)),
        ],
      ),
    );
  }
}

class _BreakdownHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  const _BreakdownHeader({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 16,
          decoration: BoxDecoration(
            color: AppTheme.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Icon(icon, size: 15, color: AppTheme.primary),
        const SizedBox(width: 6),
        Text(title,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Colors.black87)),
      ],
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final double amount;
  final double total;
  final Color color;
  final String? subtitle;
  const _BreakdownRow({
    required this.icon,
    required this.label,
    required this.amount,
    required this.total,
    required this.color,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final pct = total > 0 ? (amount / total).clamp(0.0, 1.0) : 0.0;
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 4,
              offset: const Offset(0, 1)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w500)),
                    if (subtitle != null)
                      Text(subtitle!,
                          style: const TextStyle(
                              fontSize: 10, color: Colors.grey)),
                  ],
                ),
              ),
              Text('₱${amount.toStringAsFixed(0)}',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: color)),
              const SizedBox(width: 8),
              SizedBox(
                width: 34,
                child: Text(
                  '${(pct * 100).toStringAsFixed(0)}%',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                      fontSize: 10, color: Colors.grey),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: pct,
              backgroundColor: Colors.grey[100],
              color: color,
              minHeight: 3,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyBreakdown extends StatelessWidget {
  const _EmptyBreakdown();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Text('No data',
          style: TextStyle(fontSize: 12, color: Colors.grey[400])),
    );
  }
}

// ── HELPERS ──────────────────────────────────────────────────────────────────

Color _sourceColor(OrderSource src) {
  switch (src) {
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

IconData _sourceIcon(OrderSource src) {
  switch (src) {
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

Color _containerColor(ContainerType t) {
  switch (t) {
    case ContainerType.bottle:
      return Colors.lightBlue;
    case ContainerType.roundDispenser:
      return Colors.indigo;
    case ContainerType.slimGallon:
      return AppTheme.primary;
  }
}

Color _expenseColor(ExpenseCategory cat) {
  switch (cat) {
    case ExpenseCategory.gas:
      return Colors.orange;
    case ExpenseCategory.maintenance:
      return AppTheme.warning;
    case ExpenseCategory.electricity:
      return Colors.amber.shade700;
    case ExpenseCategory.wages:
      return Colors.indigo;
    case ExpenseCategory.materials:
      return Colors.deepPurple;
  }
}

IconData _expenseIcon(ExpenseCategory cat) {
  switch (cat) {
    case ExpenseCategory.gas:
      return Icons.local_gas_station;
    case ExpenseCategory.maintenance:
      return Icons.build;
    case ExpenseCategory.electricity:
      return Icons.bolt;
    case ExpenseCategory.wages:
      return Icons.payments;
    case ExpenseCategory.materials:
      return Icons.inventory_2;
  }
}
