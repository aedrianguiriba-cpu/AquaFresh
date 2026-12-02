import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/app_provider.dart';
import '../../../core/models/rider.dart';
import '../../../shared/widgets/schedule_view.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/gradient_header.dart';

class AdminScheduleScreen extends StatefulWidget {
  const AdminScheduleScreen({super.key});

  @override
  State<AdminScheduleScreen> createState() => _AdminScheduleScreenState();
}

class _AdminScheduleScreenState extends State<AdminScheduleScreen> {
  int? _selectedRiderId;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final riders = p.riders;

    // Auto-select first rider if none chosen yet
    if (_selectedRiderId == null && riders.isNotEmpty) {
      _selectedRiderId = riders.first.id;
    }

    return Scaffold(
      body: Column(
        children: [
          const GradientHeader(
              title: 'Delivery Schedule', icon: Icons.calendar_month_rounded),
          _RiderPicker(
            riders: riders,
            selectedId: _selectedRiderId,
            onChanged: (id) => setState(() => _selectedRiderId = id),
          ),
          Expanded(
            child: riders.isEmpty
                ? const Center(child: Text('No riders added yet.'))
                : _selectedRiderId == null
                    ? const Center(child: Text('Select a rider above.'))
                    : ScheduleTabView(
                        key: ValueKey(_selectedRiderId),
                        riderId: _selectedRiderId!,
                        isAdmin: true),
          ),
        ],
      ),
    );
  }
}

class _RiderPicker extends StatelessWidget {
  final List<Rider> riders;
  final int? selectedId;
  final ValueChanged<int?> onChanged;

  const _RiderPicker(
      {required this.riders,
      required this.selectedId,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFEAEEF2))),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          const Icon(Icons.delivery_dining,
              color: AppTheme.primary, size: 18),
          const SizedBox(width: 8),
          Text('Rider:',
              style: TextStyle(fontSize: 13, color: Colors.grey[500])),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: selectedId,
                style: const TextStyle(
                    color: Color(0xFF1A2332),
                    fontWeight: FontWeight.bold,
                    fontSize: 14),
                isExpanded: true,
                items: riders
                    .map((r) => DropdownMenuItem(
                        value: r.id, child: Text(r.name)))
                    .toList(),
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
