import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/providers/app_provider.dart';
import '../../shared/widgets/gradient_header.dart';
import 'customer_home.dart';

class CustomerSelectionScreen extends StatelessWidget {
  const CustomerSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    return Scaffold(
      body: Column(
        children: [
          GradientHeader(
            title: 'Select Your Profile',
            icon: Icons.person_rounded,
            showBackButton: true,
          ),
          Expanded(
            child: p.customers.isEmpty
                ? const Center(
                    child: Text(
                        'No customers found. Ask your admin to register you.'))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: p.customers.length,
                    itemBuilder: (_, i) {
                      final c = p.customers[i];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            child: Text(c.name[0].toUpperCase()),
                          ),
                          title: Text(c.name),
                          subtitle: Text(c.isNew ? 'New Customer' : 'Existing'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            context
                                .read<AppProvider>()
                                .setRole(UserRole.customer, userId: c.id);
                            Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                    builder: (_) =>
                                        CustomerHome(customerId: c.id!)));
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
