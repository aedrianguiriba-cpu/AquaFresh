import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/app_provider.dart';
import '../../../core/models/inventory_item.dart';
import '../../../core/models/expense.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/gradient_header.dart';

class InventoryScreen extends StatelessWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    return Scaffold(
      body: Column(
        children: [
          const GradientHeader(
              title: 'Inventory',
              icon: Icons.inventory_2_outlined,
              showBackButton: true),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ...p.inventory.map((item) => _InventoryCard(item: item)),
                const SizedBox(height: 24),
                const Text('Restock History',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ...p.expenses
                    .where((e) => e.category == ExpenseCategory.materials)
                    .map((e) => Card(
                          child: ListTile(
                            leading: const Icon(Icons.inventory_2,
                                color: AppTheme.primary),
                            title: Text(e.description),
                            subtitle: Text(
                                DateFormat('MMM dd, yyyy').format(e.date)),
                            trailing:
                                Text('₱${e.amount.toStringAsFixed(2)}'),
                          ),
                        )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InventoryCard extends StatelessWidget {
  final InventoryItem item;
  const _InventoryCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final needsRestock = item.needsRestock;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.inventory_2,
                    color: needsRestock ? AppTheme.danger : AppTheme.success),
                const SizedBox(width: 8),
                Text(item.label,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                const Spacer(),
                if (needsRestock)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.danger.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text('RESTOCK NEEDED',
                        style: TextStyle(
                            color: AppTheme.danger,
                            fontSize: 10,
                            fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _InfoChip(
                    label: 'Stock', value: '${item.stock} units'),
                const SizedBox(width: 12),
                _InfoChip(
                    label: 'Threshold',
                    value: '${item.restockThreshold} units'),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.remove),
                    label: const Text('Use 1'),
                    onPressed: item.stock <= 0
                        ? null
                        : () => _adjustStock(context, -1),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.add),
                    label: const Text('Restock'),
                    onPressed: () => _showRestockDialog(context),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _adjustStock(BuildContext context, int delta) async {
    final p = context.read<AppProvider>();
    final updated = item.copyWith(stock: item.stock + delta);
    await p.updateInventory(updated);
  }

  void _showRestockDialog(BuildContext context) {
    final ctrl = TextEditingController();
    final costCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Restock ${item.label}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ctrl,
              decoration: const InputDecoration(labelText: 'Quantity to add'),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: costCtrl,
              decoration: const InputDecoration(
                  labelText: 'Cost (₱)', prefixText: '₱'),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final qty = int.tryParse(ctrl.text) ?? 0;
              final cost = double.tryParse(costCtrl.text) ?? 0;
              if (qty <= 0) return;
              final p = context.read<AppProvider>();
              final updated = item.copyWith(
                stock: item.stock + qty,
                lastRestocked: DateTime.now(),
              );
              await p.updateInventory(updated);
              if (cost > 0) {
                await p.addExpense(Expense(
                  description:
                      'Restock ${item.label} (+$qty units)',
                  amount: cost,
                  category: ExpenseCategory.materials,
                ));
              }
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Restock'),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  final String value;
  const _InfoChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(value,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          Text(label,
              style: TextStyle(fontSize: 11, color: Colors.grey[600])),
        ],
      ),
    );
  }
}
