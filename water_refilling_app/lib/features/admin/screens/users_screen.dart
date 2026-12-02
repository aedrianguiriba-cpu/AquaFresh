import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/app_provider.dart';
import '../../../core/models/user_model.dart';
import '../../../core/models/rider.dart';
import '../../../core/models/cleaner.dart';
import '../../../core/models/wage_period.dart';
import '../../../core/models/salary_payment.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/gradient_header.dart';
import 'package:intl/intl.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen>
    with SingleTickerProviderStateMixin {
  late final _tabController = TabController(length: 2, vsync: this);

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FC),
      body: Column(
        children: [
          GradientHeader(
            title: 'Users & Employees',
            icon: Icons.manage_accounts_outlined,
            showBackButton: true,
            actions: [
              AnimatedBuilder(
                animation: _tabController,
                builder: (_, _) => _tabController.index == 0
                    ? HeaderTextButton(
                        icon: Icons.person_add_outlined,
                        label: 'Add',
                        onPressed: () => _showDialog(context, null),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
            bottom: HeaderTabBar(
              controller: _tabController,
              tabs: const [
                Tab(text: 'Accounts'),
                Tab(text: 'Remittance'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _AccountsTab(
                  showDialog: _showDialog,
                  confirmDelete: _confirmDelete,
                  showCleanerDialog: _showCleanerDialog,
                  confirmDeleteCleaner: _confirmDeleteCleaner,
                ),
                _RemittanceTab(
                  remitRider: _remitRider,
                  remitCleaner: _remitCleaner,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _remitRider(BuildContext context, Rider rider) {
    final p = context.read<AppProvider>();
    showDialog(
      context: context,
      builder: (_) => _RemitSalaryDialog(
        name: rider.name,
        wage: rider.wage,
        wagePeriod: rider.wagePeriod,
        lastPaidAt: rider.lastPaidAt,
        onConfirm: (amount) => p.remitRiderSalary(rider, amount: amount),
      ),
    );
  }

  void _remitCleaner(BuildContext context, Cleaner cleaner) {
    final p = context.read<AppProvider>();
    showDialog(
      context: context,
      builder: (_) => _RemitSalaryDialog(
        name: cleaner.name,
        wage: cleaner.wage,
        wagePeriod: cleaner.wagePeriod,
        lastPaidAt: cleaner.lastPaidAt,
        onConfirm: (amount) => p.remitCleanerSalary(cleaner, amount: amount),
      ),
    );
  }

  void _showCleanerDialog(BuildContext context, Cleaner? cleaner) {
    showDialog(
      context: context,
      builder: (_) => _CleanerDialog(cleaner: cleaner),
    );
  }

  void _confirmDeleteCleaner(BuildContext context, Cleaner cleaner) {
    final p = context.read<AppProvider>();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Cleaner'),
        content: Text('Remove cleaner "${cleaner.name}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () async {
              Navigator.pop(ctx);
              await p.deleteCleaner(cleaner.id!);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showDialog(BuildContext context, UserModel? existing,
      {Rider? linkedRider}) {
    showDialog(
      context: context,
      builder: (_) =>
          _UserDialog(existing: existing, linkedRider: linkedRider),
    );
  }

  void _confirmDelete(
      BuildContext context, UserModel user, Rider? linkedRider) {
    final p = context.read<AppProvider>();
    if (user.id == p.currentUser?.id) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Cannot delete the currently logged-in account.')));
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(linkedRider != null
                ? 'Remove rider "${linkedRider.name}" and their login account?'
                : 'Remove account "${user.username}"?'),
            const SizedBox(height: 4),
            Text('This cannot be undone.',
                style: TextStyle(fontSize: 12, color: Colors.grey[500])),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () async {
              Navigator.pop(ctx);
              if (linkedRider != null) {
                await p.deleteRider(linkedRider.id!);
              } else {
                await p.deleteUser(user.id!);
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

// ── ACCOUNTS TAB ──────────────────────────────────────────────────────────────

class _AccountsTab extends StatelessWidget {
  final void Function(BuildContext, UserModel?, {Rider? linkedRider}) showDialog;
  final void Function(BuildContext, UserModel, Rider?) confirmDelete;
  final void Function(BuildContext, Cleaner?) showCleanerDialog;
  final void Function(BuildContext, Cleaner) confirmDeleteCleaner;

  const _AccountsTab({
    required this.showDialog,
    required this.confirmDelete,
    required this.showCleanerDialog,
    required this.confirmDeleteCleaner,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, p, _) {
        final users = p.users;
        final cleaners = p.cleaners;
        if (users.isEmpty && cleaners.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.people_outline, size: 56, color: Colors.grey),
                SizedBox(height: 12),
                Text('No accounts yet',
                    style: TextStyle(color: Colors.grey, fontSize: 16)),
              ],
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final u in users) ...[
              _UserTile(
                user: u,
                linkedRider: u.riderId != null
                    ? p.riders.where((r) => r.id == u.riderId).firstOrNull
                    : null,
                currentUserId: p.currentUser?.id,
                onEdit: () => showDialog(context, u,
                    linkedRider: u.riderId != null
                        ? p.riders.where((r) => r.id == u.riderId).firstOrNull
                        : null),
                onDelete: () => confirmDelete(
                    context,
                    u,
                    u.riderId != null
                        ? p.riders.where((r) => r.id == u.riderId).firstOrNull
                        : null),
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Cleaners',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: Color(0xFF546E7A))),
                TextButton.icon(
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add Cleaner'),
                  onPressed: () => showCleanerDialog(context, null),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (cleaners.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('No cleaners yet',
                    style: TextStyle(color: Colors.grey, fontSize: 13)),
              )
            else
              for (final c in cleaners) ...[
                _CleanerTile(
                  cleaner: c,
                  onEdit: () => showCleanerDialog(context, c),
                  onDelete: () => confirmDeleteCleaner(context, c),
                ),
                const SizedBox(height: 8),
              ],
          ],
        );
      },
    );
  }
}

// ── REMITTANCE TAB ────────────────────────────────────────────────────────────

class _RemittanceTab extends StatelessWidget {
  final void Function(BuildContext, Rider) remitRider;
  final void Function(BuildContext, Cleaner) remitCleaner;

  const _RemittanceTab({required this.remitRider, required this.remitCleaner});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, p, _) {
        final riders = p.riders;
        final cleaners = p.cleaners;
        final payments = p.salaryPayments;
        final total = payments.fold<double>(0, (sum, pm) => sum + pm.amount);

        if (riders.isEmpty && cleaners.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.people_outline, size: 56, color: Colors.grey),
                SizedBox(height: 12),
                Text('No employees to pay yet',
                    style: TextStyle(color: Colors.grey, fontSize: 16)),
              ],
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Employees',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: Color(0xFF546E7A))),
            const SizedBox(height: 8),
            for (final r in riders) ...[
              _EmployeePayTile(
                name: r.name,
                icon: Icons.delivery_dining,
                color: Colors.deepPurple,
                roleLabel: 'Rider',
                wage: r.wage,
                wagePeriod: r.wagePeriod,
                lastPaidAt: r.lastPaidAt,
                onRemit: () => remitRider(context, r),
              ),
              const SizedBox(height: 8),
            ],
            for (final c in cleaners) ...[
              _EmployeePayTile(
                name: c.name,
                icon: Icons.cleaning_services_outlined,
                color: Colors.teal,
                roleLabel: 'Cleaner',
                wage: c.wage,
                wagePeriod: c.wagePeriod,
                lastPaidAt: c.lastPaidAt,
                onRemit: () => remitCleaner(context, c),
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 16),
            const Text('History',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: Color(0xFF546E7A))),
            const SizedBox(height: 8),
            if (payments.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('No salary remittances yet',
                    style: TextStyle(color: Colors.grey, fontSize: 13)),
              )
            else ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total Remitted',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 14)),
                    Text('₱${total.toStringAsFixed(2)}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: AppTheme.primary)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              for (final payment in payments) ...[
                _RemittanceTile(payment: payment),
                const SizedBox(height: 8),
              ],
            ],
          ],
        );
      },
    );
  }
}

class _EmployeePayTile extends StatelessWidget {
  final String name;
  final IconData icon;
  final Color color;
  final String roleLabel;
  final double wage;
  final WagePeriod wagePeriod;
  final DateTime? lastPaidAt;
  final VoidCallback onRemit;

  const _EmployeePayTile({
    required this.name,
    required this.icon,
    required this.color,
    required this.roleLabel,
    required this.wage,
    required this.wagePeriod,
    required this.lastPaidAt,
    required this.onRemit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.12)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14)),
                const SizedBox(height: 3),
                Text(
                  '$roleLabel · ₱${wage.toStringAsFixed(2)}${wagePeriod.suffix}',
                  style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                ),
                if (lastPaidAt != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Last paid ${DateFormat('MMM dd, yyyy').format(lastPaidAt!)}',
                    style: TextStyle(fontSize: 10, color: Colors.grey[400]),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: onRemit,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            child: const Text('Remit'),
          ),
        ],
      ),
    );
  }
}

class _RemittanceTile extends StatelessWidget {
  final SalaryPayment payment;
  const _RemittanceTile({required this.payment});

  @override
  Widget build(BuildContext context) {
    final isRider = payment.employeeType == EmployeeType.rider;
    final color = isRider ? Colors.deepPurple : Colors.teal;
    final icon = isRider ? Icons.delivery_dining : Icons.cleaning_services_outlined;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.12)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(payment.employeeName,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14)),
                const SizedBox(height: 3),
                Text(
                  '${isRider ? 'Rider' : 'Cleaner'} · ${payment.wagePeriod.label} · ${DateFormat('MMM dd, yyyy').format(payment.paidAt)}',
                  style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                ),
              ],
            ),
          ),
          Text('₱${payment.amount.toStringAsFixed(2)}',
              style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppTheme.primary)),
        ],
      ),
    );
  }
}

// ── USER TILE ─────────────────────────────────────────────────────────────────

class _UserTile extends StatelessWidget {
  final UserModel user;
  final Rider? linkedRider;
  final int? currentUserId;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _UserTile({
    required this.user,
    required this.linkedRider,
    required this.currentUserId,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isMe = user.id == currentUserId;
    final isRider = user.role == UserRole.rider;
    final roleColor = isRider ? Colors.deepPurple : AppTheme.primary;
    final roleIcon = isRider
        ? Icons.delivery_dining
        : Icons.admin_panel_settings_outlined;

    final title = isRider ? (linkedRider?.name ?? user.username) : user.username;
    final wageText = linkedRider != null
        ? '₱${linkedRider!.wage.toStringAsFixed(2)}${linkedRider!.wagePeriod.suffix}'
        : null;
    final lastPaidText = linkedRider?.lastPaidAt != null
        ? 'Paid ${DateFormat('MMM dd, yyyy').format(linkedRider!.lastPaidAt!)}'
        : null;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isMe
                  ? AppTheme.primary.withValues(alpha: 0.3)
                  : Colors.grey.withValues(alpha: 0.12),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: roleColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(roleIcon, color: roleColor, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(title,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 14),
                              overflow: TextOverflow.ellipsis),
                        ),
                        if (isMe) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text('You',
                                style: TextStyle(
                                    fontSize: 10,
                                    color: AppTheme.primary,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Text(
                          isRider ? 'Rider' : 'Admin',
                          style: TextStyle(
                              fontSize: 11,
                              color: roleColor,
                              fontWeight: FontWeight.w500),
                        ),
                        if (isRider) ...[
                          _dot(),
                          Text(
                            user.username,
                            style: TextStyle(
                                fontSize: 11, color: Colors.grey[500]),
                          ),
                        ],
                        if (wageText != null) ...[
                          _dot(),
                          Text(wageText,
                              style: TextStyle(
                                  fontSize: 11, color: Colors.grey[500])),
                        ],
                      ],
                    ),
                    if (lastPaidText != null) ...[
                      const SizedBox(height: 2),
                      Text(lastPaidText,
                          style: TextStyle(
                              fontSize: 10, color: Colors.grey[400])),
                    ],
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'edit') onEdit();
                  if (v == 'delete') onDelete();
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete',
                        style: TextStyle(color: AppTheme.danger)),
                  ),
                ],
                icon: const Icon(Icons.more_vert, size: 20, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dot() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5),
        child: Container(
          width: 3,
          height: 3,
          decoration: BoxDecoration(
            color: Colors.grey[400],
            shape: BoxShape.circle,
          ),
        ),
      );
}

// ── USER DIALOG ───────────────────────────────────────────────────────────────

class _UserDialog extends StatefulWidget {
  final UserModel? existing;
  final Rider? linkedRider;

  const _UserDialog({this.existing, this.linkedRider});

  @override
  State<_UserDialog> createState() => _UserDialogState();
}

class _UserDialogState extends State<_UserDialog> {
  final _formKey = GlobalKey<FormState>();

  // shared
  late UserRole _role;
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _saving = false;
  String? _error;

  // admin-only
  final _usernameCtrl = TextEditingController();

  // rider-only
  final _nameCtrl = TextEditingController();
  final _wageCtrl = TextEditingController();
  WagePeriod _wagePeriod = WagePeriod.weekly;

  bool get isEdit => widget.existing != null;
  bool get isRider => _role == UserRole.rider;

  String get _autoUsername =>
      _nameCtrl.text.trim().toLowerCase().replaceAll(' ', '_');

  @override
  void initState() {
    super.initState();
    _role = widget.existing?.role ?? UserRole.rider;
    _usernameCtrl.text = widget.existing?.username ?? '';
    _nameCtrl.text = widget.linkedRider?.name ?? '';
    _wageCtrl.text = widget.linkedRider != null
        ? widget.linkedRider!.wage.toStringAsFixed(2)
        : '';
    _wagePeriod = widget.linkedRider?.wagePeriod ?? WagePeriod.weekly;
    _nameCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _passCtrl.dispose();
    _usernameCtrl.dispose();
    _nameCtrl.dispose();
    _wageCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final p = context.read<AppProvider>();
    try {
      if (isRider) {
        final name = _nameCtrl.text.trim();
        final wage =
            double.tryParse(_wageCtrl.text.replaceAll(',', '')) ?? 0;
        if (isEdit) {
          // Update rider record (syncs username automatically)
          await p.updateRider(widget.linkedRider!
              .copyWith(name: name, wage: wage, wagePeriod: _wagePeriod));
          // Update password if provided
          if (_passCtrl.text.isNotEmpty) {
            final updated =
                widget.existing!.copyWith(password: _passCtrl.text);
            await p.updateUser(updated);
          }
        } else {
          await p.addRider(name, wage,
              password: _passCtrl.text, wagePeriod: _wagePeriod);
        }
      } else {
        // Admin
        if (isEdit) {
          final updated = widget.existing!.copyWith(
            username: _usernameCtrl.text.trim(),
            password: _passCtrl.text.isNotEmpty
                ? _passCtrl.text
                : widget.existing!.password,
            role: _role,
          );
          await p.updateUser(updated);
        } else {
          await p.addUser(UserModel(
            username: _usernameCtrl.text.trim(),
            password: _passCtrl.text,
            role: _role,
          ));
        }
      }
      if (mounted) Navigator.pop(context);
    } catch (_) {
      setState(() => _error = 'Username already taken. Try a different one.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(isEdit
          ? (isRider ? 'Edit Rider' : 'Edit Admin')
          : 'Add Account'),
      content: SizedBox(
        width: 360,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Role picker — only shown when adding
              if (!isEdit) ...[
                DropdownButtonFormField<UserRole>(
                  initialValue: _role,
                  decoration: const InputDecoration(
                    labelText: 'Role',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  items: [UserRole.admin, UserRole.rider]
                      .map((r) => DropdownMenuItem(
                            value: r,
                            child: Text(
                                r == UserRole.rider ? 'Delivery Rider' : 'Administrator'),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _role = v!),
                ),
                const SizedBox(height: 16),
              ],

              // ── RIDER FIELDS ──────────────────────────────────────────
              if (isRider) ...[
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  textCapitalization: TextCapitalization.words,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _wageCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Wage',
                          prefixText: '₱ ',
                          prefixIcon: Icon(Icons.payments_outlined),
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Required';
                          if (double.tryParse(v.replaceAll(',', '')) == null) {
                            return 'Enter a valid amount';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<WagePeriod>(
                        initialValue: _wagePeriod,
                        decoration: const InputDecoration(labelText: 'Period'),
                        items: WagePeriod.values
                            .map((p) => DropdownMenuItem(
                                  value: p,
                                  child: Text(p.label),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _wagePeriod = v!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passCtrl,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    labelText: isEdit
                        ? 'New Password (leave blank to keep)'
                        : 'Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(_obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  validator: (v) {
                    if (!isEdit && (v == null || v.isEmpty)) return 'Required';
                    return null;
                  },
                ),
                if (!isEdit) ...[
                  const SizedBox(height: 14),
                  _InfoBox(
                    icon: Icons.person_outline,
                    label: 'Login username',
                    value: _autoUsername.isEmpty ? '(enter name above)' : _autoUsername,
                  ),
                ],
              ],

              // ── ADMIN FIELDS ──────────────────────────────────────────
              if (!isRider) ...[
                TextFormField(
                  controller: _usernameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Username',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passCtrl,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    labelText: isEdit
                        ? 'New Password (leave blank to keep)'
                        : 'Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(_obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  validator: (v) {
                    if (!isEdit && (v == null || v.isEmpty)) return 'Required';
                    return null;
                  },
                ),
              ],

              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!,
                    style:
                        const TextStyle(color: AppTheme.danger, fontSize: 13)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : Text(isEdit ? 'Save' : 'Add'),
        ),
      ],
    );
  }
}

class _InfoBox extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoBox(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4FF),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.indigo.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 15, color: Colors.indigo[400]),
          const SizedBox(width: 8),
          Text('$label: ',
              style: TextStyle(fontSize: 12, color: Colors.grey[600])),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A2332)),
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}

// ── CLEANER TILE ──────────────────────────────────────────────────────────────

class _CleanerTile extends StatelessWidget {
  final Cleaner cleaner;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _CleanerTile({
    required this.cleaner,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.withValues(alpha: 0.12)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.teal.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(Icons.cleaning_services_outlined,
                    color: Colors.teal, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(cleaner.name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 14)),
                    const SizedBox(height: 3),
                    Text(
                      '₱${cleaner.wage.toStringAsFixed(2)}${cleaner.wagePeriod.suffix}',
                      style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                    ),
                    if (cleaner.lastPaidAt != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Paid ${DateFormat('MMM dd, yyyy').format(cleaner.lastPaidAt!)}',
                        style: TextStyle(fontSize: 10, color: Colors.grey[400]),
                      ),
                    ],
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'edit') onEdit();
                  if (v == 'delete') onDelete();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete', style: TextStyle(color: AppTheme.danger)),
                  ),
                ],
                icon: const Icon(Icons.more_vert, size: 20, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── CLEANER DIALOG ────────────────────────────────────────────────────────────

class _CleanerDialog extends StatefulWidget {
  final Cleaner? cleaner;
  const _CleanerDialog({this.cleaner});

  @override
  State<_CleanerDialog> createState() => _CleanerDialogState();
}

class _CleanerDialogState extends State<_CleanerDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _wageCtrl = TextEditingController();
  WagePeriod _wagePeriod = WagePeriod.weekly;
  bool _saving = false;

  bool get isEdit => widget.cleaner != null;

  @override
  void initState() {
    super.initState();
    _nameCtrl.text = widget.cleaner?.name ?? '';
    _wageCtrl.text =
        widget.cleaner != null ? widget.cleaner!.wage.toStringAsFixed(2) : '';
    _wagePeriod = widget.cleaner?.wagePeriod ?? WagePeriod.weekly;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _wageCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final p = context.read<AppProvider>();
    final name = _nameCtrl.text.trim();
    final wage = double.tryParse(_wageCtrl.text.replaceAll(',', '')) ?? 0;
    if (isEdit) {
      await p.updateCleaner(widget.cleaner!
          .copyWith(name: name, wage: wage, wagePeriod: _wagePeriod));
    } else {
      await p.addCleaner(name, wage, wagePeriod: _wagePeriod);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(isEdit ? 'Edit Cleaner' : 'Add Cleaner'),
      content: SizedBox(
        width: 340,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                textCapitalization: TextCapitalization.words,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _wageCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Wage',
                        prefixText: '₱ ',
                        prefixIcon: Icon(Icons.payments_outlined),
                      ),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Required';
                        if (double.tryParse(v.replaceAll(',', '')) == null) {
                          return 'Enter a valid amount';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<WagePeriod>(
                      initialValue: _wagePeriod,
                      decoration: const InputDecoration(labelText: 'Period'),
                      items: WagePeriod.values
                          .map((p) => DropdownMenuItem(
                                value: p,
                                child: Text(p.label),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _wagePeriod = v!),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : Text(isEdit ? 'Save' : 'Add'),
        ),
      ],
    );
  }
}

// ── REMIT SALARY DIALOG ───────────────────────────────────────────────────────

class _RemitSalaryDialog extends StatefulWidget {
  final String name;
  final double wage;
  final WagePeriod wagePeriod;
  final DateTime? lastPaidAt;
  final Future<void> Function(double amount) onConfirm;

  const _RemitSalaryDialog({
    required this.name,
    required this.wage,
    required this.wagePeriod,
    required this.lastPaidAt,
    required this.onConfirm,
  });

  @override
  State<_RemitSalaryDialog> createState() => _RemitSalaryDialogState();
}

class _RemitSalaryDialogState extends State<_RemitSalaryDialog> {
  late final _amountCtrl =
      TextEditingController(text: widget.wage.toStringAsFixed(2));
  bool _saving = false;

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final amount = double.tryParse(_amountCtrl.text.replaceAll(',', ''));
    if (amount == null || amount <= 0) return;
    setState(() => _saving = true);
    await widget.onConfirm(amount);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Remit Salary — ${widget.name}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.lastPaidAt != null) ...[
            Text(
              'Last paid: ${DateFormat('MMM dd, yyyy').format(widget.lastPaidAt!)}',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _amountCtrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: '${widget.wagePeriod.label} Amount',
              prefixText: '₱ ',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(
          onPressed: _saving ? null : _confirm,
          child: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : const Text('Remit'),
        ),
      ],
    );
  }
}
