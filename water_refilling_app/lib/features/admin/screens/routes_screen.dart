import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/app_provider.dart';
import '../../../core/models/route_model.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/water_fab.dart';
import '../../../shared/widgets/gradient_header.dart';

class RoutesScreen extends StatelessWidget {
  const RoutesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    return Scaffold(
      floatingActionButton: WaterFab(
        onPressed: () => _showDialog(context),
        tooltip: 'Add Route',
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          const GradientHeader(
            title: 'Route Management',
            icon: Icons.route_outlined,
            showBackButton: true,
          ),
          Expanded(
            child: p.routes.isEmpty
                ? const Center(child: Text('No routes yet'))
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 80),
                    itemCount: p.routes.length,
                    itemBuilder: (_, i) {
                      final r = p.routes[i];
                      final riderNames = r.riderIds
                          .map((id) => p.getRiderById(id)?.name ?? '')
                          .where((n) => n.isNotEmpty)
                          .join(', ');
                      return Card(
                        child: ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.deepPurple.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.route,
                              color: Colors.deepPurple,
                            ),
                          ),
                          title: Text(r.name),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.local_shipping,
                                    size: 13,
                                    color: AppTheme.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Delivery: ${r.daysLabel}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.inventory_2,
                                    size: 13,
                                    color: AppTheme.accent,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Pickup: ${r.pickupDaysLabel}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                              Text(
                                riderNames.isEmpty
                                    ? 'No riders assigned'
                                    : 'Riders: $riderNames',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                          isThreeLine: true,
                          trailing: PopupMenuButton<String>(
                            onSelected: (v) {
                              if (v == 'edit') _showDialog(context, route: r);
                              if (v == 'delete') _confirmDelete(context, r.id!);
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'edit', child: Text('Edit')),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete'),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _showDialog(BuildContext context, {RouteModel? route}) {
    showDialog(
      context: context,
      builder: (_) => _RouteDialog(route: route),
    );
  }

  void _confirmDelete(BuildContext context, int id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Route'),
        content: const Text('Delete this route?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              context.read<AppProvider>().deleteRoute(id);
              Navigator.pop(context);
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: AppTheme.danger),
            ),
          ),
        ],
      ),
    );
  }
}

class _RouteDialog extends StatefulWidget {
  final RouteModel? route;
  const _RouteDialog({this.route});

  @override
  State<_RouteDialog> createState() => _RouteDialogState();
}

class _RouteDialogState extends State<_RouteDialog> {
  late final TextEditingController _nameCtrl;
  late List<int> _deliveryDays;
  late List<int> _pickupDays;
  late List<int> _selectedRiders;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.route?.name);
    _deliveryDays = List.from(widget.route?.deliveryDays ?? []);
    _pickupDays = List.from(widget.route?.pickupDays ?? []);
    _selectedRiders = List.from(widget.route?.riderIds ?? []);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    return AlertDialog(
      title: Text(widget.route == null ? 'Add Route' : 'Edit Route'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Route Name'),
            ),
            const SizedBox(height: 16),

            // Delivery days
            Row(
              children: [
                const Icon(
                  Icons.local_shipping,
                  size: 16,
                  color: AppTheme.primary,
                ),
                const SizedBox(width: 6),
                const Text(
                  'Delivery Days',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            _DayChips(
              selected: _deliveryDays,
              color: AppTheme.primary,
              onChanged: (day, on) => setState(() {
                if (on) {
                  _deliveryDays.add(day);
                } else {
                  _deliveryDays.remove(day);
                }
                _deliveryDays.sort();
              }),
            ),
            const SizedBox(height: 16),

            // Pickup days
            Row(
              children: [
                const Icon(Icons.inventory_2, size: 16, color: AppTheme.accent),
                const SizedBox(width: 6),
                const Text(
                  'Pickup Days',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.accent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            _DayChips(
              selected: _pickupDays,
              color: AppTheme.accent,
              onChanged: (day, on) => setState(() {
                if (on) {
                  _pickupDays.add(day);
                } else {
                  _pickupDays.remove(day);
                }
                _pickupDays.sort();
              }),
            ),
            const SizedBox(height: 16),

            // Riders
            const Text(
              'Assign Riders',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            ...p.riders.map(
              (r) => CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(r.name),
                value: _selectedRiders.contains(r.id),
                onChanged: (v) => setState(() {
                  if (v!) {
                    _selectedRiders.add(r.id!);
                  } else {
                    _selectedRiders.remove(r.id);
                  }
                }),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () async {
            if (_nameCtrl.text.trim().isEmpty) return;
            if (_deliveryDays.isEmpty && _pickupDays.isEmpty) return;
            final p = context.read<AppProvider>();
            final r = RouteModel(
              id: widget.route?.id,
              name: _nameCtrl.text.trim(),
              deliveryDays: _deliveryDays,
              pickupDays: _pickupDays,
              riderIds: _selectedRiders,
            );
            if (widget.route == null) {
              await p.addRoute(r);
            } else {
              await p.updateRoute(r);
            }
            if (context.mounted) Navigator.pop(context);
          },
          child: Text(widget.route == null ? 'Add' : 'Save'),
        ),
      ],
    );
  }
}

class _DayChips extends StatelessWidget {
  final List<int> selected;
  final Color color;
  final void Function(int day, bool on) onChanged;

  const _DayChips({
    required this.selected,
    required this.color,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: List.generate(7, (i) {
        final day = i + 1;
        final on = selected.contains(day);
        return FilterChip(
          label: Text(RouteModel.dayLabels[i]),
          selected: on,
          selectedColor: color.withValues(alpha: 0.2),
          checkmarkColor: color,
          side: BorderSide(color: on ? color : Colors.grey.shade300),
          onSelected: (v) => onChanged(day, v),
        );
      }),
    );
  }
}
