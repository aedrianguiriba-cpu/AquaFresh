import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/app_provider.dart';
import '../../../core/models/container_model.dart';
import '../../../core/models/rider.dart';
import '../../../core/models/wage_period.dart';
import '../../../core/models/inventory_item.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/gradient_header.dart';

class PricingScreen extends StatelessWidget {
  const PricingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        body: Column(
          children: [
            GradientHeader(
              title: 'Settings',
              icon: Icons.tune_rounded,
              showBackButton: true,
              bottom: const HeaderTabBar(
                tabs: [
                  Tab(
                      icon: Icon(Icons.price_change_outlined, size: 18),
                      text: 'Pricing'),
                  Tab(icon: Icon(Icons.tune_rounded, size: 18), text: 'General'),
                ],
              ),
            ),
            const Expanded(
              child: TabBarView(
                children: [
                  _PricingTab(),
                  _GeneralTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── PRICING TAB ──────────────────────────────────────────────────────────────

class _PricingTab extends StatelessWidget {
  const _PricingTab();

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _SectionHeader(
          icon: Icons.price_change,
          title: 'Refill Pricing',
          subtitle: 'Price charged per gallon / bottle delivered',
        ),
        const SizedBox(height: 12),
        ...ContainerType.values.map((type) => _PriceCard(
              type: type,
              currentPrice: p.settings.priceFor(type),
              currentMinQty: p.settings.minQtyFor(type),
            )),
        const SizedBox(height: 20),
        _SectionHeader(
          icon: Icons.shopping_bag_outlined,
          title: 'New Gallon Pricing',
          subtitle: 'One-time price when a new customer buys a container',
        ),
        const SizedBox(height: 12),
        ...ContainerType.values.map((type) => _NewGallonPriceCard(
              type: type,
              currentPrice: p.settings.newGallonPriceFor(type),
            )),
        const SizedBox(height: 20),
        _SectionHeader(
          icon: Icons.payments,
          title: 'Rider Wages',
          subtitle: 'Wage per rider — daily, weekly, or monthly',
        ),
        const SizedBox(height: 12),
        if (p.riders.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text('No riders yet', style: TextStyle(color: Colors.grey)),
            ),
          )
        else
          ...p.riders.map((r) => _WageCard(rider: r)),
      ],
    );
  }
}

class _PriceCard extends StatelessWidget {
  final ContainerType type;
  final double currentPrice;
  final int currentMinQty;
  const _PriceCard(
      {required this.type,
      required this.currentPrice,
      required this.currentMinQty});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.water_drop,
                  color: AppTheme.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(type.label,
                      style:
                          const TextStyle(fontWeight: FontWeight.w600)),
                  Text(
                    'min. order: $currentMinQty pc${currentMinQty > 1 ? 's' : ''}',
                    style:
                        TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            // Price
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₱${currentPrice.toStringAsFixed(2)}',
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primary),
                ),
                const Text('per unit',
                    style:
                        TextStyle(fontSize: 10, color: Colors.grey)),
              ],
            ),
            IconButton(
              icon: const Icon(Icons.edit_outlined, size: 20),
              onPressed: () => _showEditDialog(context),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditDialog(BuildContext context) {
    final priceCtrl =
        TextEditingController(text: currentPrice.toStringAsFixed(2));
    final minQtyCtrl =
        TextEditingController(text: currentMinQty.toString());
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Edit — ${type.label}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: priceCtrl,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Price per unit',
                prefixText: '₱',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: minQtyCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Minimum order quantity',
                suffixText: 'pcs',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final price = double.tryParse(priceCtrl.text);
              final minQty = int.tryParse(minQtyCtrl.text);
              if (price == null || price < 0) return;
              if (minQty == null || minQty < 1) return;
              final p = context.read<AppProvider>();
              await p.updateContainerPrice(type, price);
              await p.updateContainerMinQty(type, minQty);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _NewGallonPriceCard extends StatelessWidget {
  final ContainerType type;
  final double currentPrice;
  const _NewGallonPriceCard({required this.type, required this.currentPrice});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.shopping_bag_outlined,
                  color: Colors.orange, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(type.label,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(
                    'charged once when customer buys new container',
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₱${currentPrice.toStringAsFixed(2)}',
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange),
                ),
                const Text('per unit',
                    style: TextStyle(fontSize: 10, color: Colors.grey)),
              ],
            ),
            IconButton(
              icon: const Icon(Icons.edit_outlined, size: 20),
              onPressed: () => _showEditDialog(context),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditDialog(BuildContext context) {
    final ctrl = TextEditingController(text: currentPrice.toStringAsFixed(2));
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('New Gallon Price — ${type.label}'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Price per new container',
            prefixText: '₱',
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final price = double.tryParse(ctrl.text);
              if (price == null || price < 0) return;
              await context.read<AppProvider>().updateNewGallonPrice(type, price);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _WageCard extends StatelessWidget {
  final Rider rider;
  const _WageCard({required this.rider});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.indigo.withValues(alpha: 0.15),
          child: const Icon(Icons.delivery_dining,
              color: Colors.indigo, size: 20),
        ),
        title: Text(rider.name,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('${rider.wagePeriod.label.toLowerCase()} wage'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '₱${rider.wage.toStringAsFixed(2)}${rider.wagePeriod.suffix}',
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.indigo),
            ),
            const SizedBox(width: 4),
            IconButton(
              icon: const Icon(Icons.edit_outlined, size: 20),
              onPressed: () => _showEditDialog(context),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditDialog(BuildContext context) {
    final ctrl =
        TextEditingController(text: rider.wage.toStringAsFixed(2));
    WagePeriod period = rider.wagePeriod;
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('Set Wage — ${rider.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Wage',
                  prefixText: '₱',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<WagePeriod>(
                initialValue: period,
                decoration: const InputDecoration(
                  labelText: 'Period',
                ),
                items: WagePeriod.values
                    .map((p) =>
                        DropdownMenuItem(value: p, child: Text(p.label)))
                    .toList(),
                onChanged: (v) => setState(() => period = v!),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final wage = double.tryParse(ctrl.text);
                if (wage == null || wage < 0) return;
                await context.read<AppProvider>().updateRider(
                    rider.copyWith(wage: wage, wagePeriod: period));
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── GENERAL TAB ───────────────────────────────────────────────────────────────

class _GeneralTab extends StatelessWidget {
  const _GeneralTab();

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _SectionHeader(
                icon: Icons.inventory_2,
                title: 'Inventory Thresholds',
                subtitle: 'Alert when stock falls at or below this level',
              ),
            ),
            TextButton.icon(
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Item'),
              onPressed: () => _showAddItemDialog(context),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...p.inventory.map((item) => _ThresholdCard(item: item)),
        const SizedBox(height: 24),
        _SectionHeader(
          icon: Icons.add_box,
          title: 'Restock',
          subtitle: 'Add stock to inventory items',
        ),
        const SizedBox(height: 12),
        ...p.inventory.map((item) => _RestockCard(item: item)),
      ],
    );
  }

  void _showAddItemDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final stockCtrl = TextEditingController(text: '0');
    final thresholdCtrl = TextEditingController(text: '0');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Add Stock Item'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: nameCtrl,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Item name',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: stockCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Initial stock',
                suffixText: 'units',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: thresholdCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Restock alert threshold',
                suffixText: 'units',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              final stock = int.tryParse(stockCtrl.text) ?? 0;
              final threshold = int.tryParse(thresholdCtrl.text) ?? 0;
              await context.read<AppProvider>().addInventoryItem(
                    name,
                    initialStock: stock,
                    restockThreshold: threshold,
                  );
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

class _ThresholdCard extends StatelessWidget {
  final InventoryItem item;
  const _ThresholdCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final needsRestock = item.needsRestock;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: needsRestock
                ? AppTheme.danger.withValues(alpha: 0.1)
                : AppTheme.success.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(Icons.inventory_2,
              color: needsRestock ? AppTheme.danger : AppTheme.success,
              size: 20),
        ),
        title: Text(item.label,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('Stock: ${item.stock} units'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'Alert at ${item.restockThreshold}',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: needsRestock
                          ? AppTheme.danger
                          : Colors.grey[700]),
                ),
                if (needsRestock)
                  const Text('Low stock!',
                      style: TextStyle(
                          fontSize: 10, color: AppTheme.danger)),
              ],
            ),
            IconButton(
              icon: const Icon(Icons.edit_outlined, size: 20),
              onPressed: () => _showEditDialog(context),
            ),
            if (item.type != 'safetySeal' && item.type != 'waterFilter')
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 20),
                color: AppTheme.danger,
                onPressed: () => _confirmDelete(context),
              ),
          ],
        ),
      ),
    );
  }

  void _showEditDialog(BuildContext context) {
    final ctrl = TextEditingController(
        text: item.restockThreshold.toString());
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Alert Threshold — ${item.label}'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Alert when stock ≤',
            suffixText: 'units',
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final threshold = int.tryParse(ctrl.text);
              if (threshold == null || threshold < 0) return;
              await context
                  .read<AppProvider>()
                  .updateInventory(item.copyWith(restockThreshold: threshold));
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    final p = context.read<AppProvider>();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Stock Item'),
        content: Text('Remove "${item.label}" from inventory?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () async {
              Navigator.pop(ctx);
              await p.deleteInventoryItem(item.id!);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class _RestockCard extends StatelessWidget {
  final InventoryItem item;
  const _RestockCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppTheme.accent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.add_box, color: AppTheme.accent, size: 20),
        ),
        title: Text(item.label,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('Current: ${item.stock} units'),
        trailing: FilledButton.tonal(
          onPressed: () => _showRestockDialog(context),
          child: const Text('Add Stock'),
        ),
      ),
    );
  }

  void _showRestockDialog(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Restock — ${item.label}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Current stock: ${item.stock} units',
                style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Units to add',
                suffixText: 'units',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final add = int.tryParse(ctrl.text);
              if (add == null || add <= 0) return;
              await context.read<AppProvider>().updateInventory(
                    item.copyWith(stock: item.stock + add),
                  );
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

// ── Shared ────────────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _SectionHeader(
      {required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: AppTheme.primary, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold)),
              Text(subtitle,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600])),
            ],
          ),
        ),
      ],
    );
  }
}
