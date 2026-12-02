import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/providers/app_provider.dart';
import '../../core/models/wage_period.dart';
import '../../shared/widgets/gradient_header.dart';
import 'rider_home.dart';

class RiderSelectionScreen extends StatelessWidget {
  const RiderSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    return Scaffold(
      body: Column(
        children: [
          GradientHeader(
            title: 'Select Rider Profile',
            icon: Icons.delivery_dining_rounded,
            showBackButton: true,
          ),
          Expanded(
            child: p.riders.isEmpty
                ? const Center(
                    child:
                        Text('No riders found. Ask your admin to add riders.'))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: p.riders.length,
                    itemBuilder: (_, i) {
                      final r = p.riders[i];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.indigo,
                            child: const Icon(Icons.delivery_dining,
                                color: Colors.white),
                          ),
                          title: Text(r.name),
                          subtitle: Text(
                              'Wage: ₱${r.wage.toStringAsFixed(2)}${r.wagePeriod.suffix}'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            context
                                .read<AppProvider>()
                                .setRole(UserRole.rider, userId: r.id);
                            Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                    builder: (_) =>
                                        RiderHome(riderId: r.id!)));
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
