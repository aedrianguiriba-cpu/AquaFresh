import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../database/database_helper.dart';
import '../models/app_settings.dart';
import '../models/customer.dart';
import '../models/container_model.dart';
import '../models/order_model.dart';
import '../models/rider.dart';
import '../models/cleaner.dart';
import '../models/wage_period.dart';
import '../models/salary_payment.dart';
import '../models/route_model.dart';
import '../models/inventory_item.dart';
import '../models/expense.dart';
import '../models/schedule_entry.dart';
import '../models/user_model.dart';
import '../models/activity_log.dart';

enum UserRole { admin, rider, customer }

class AppProvider extends ChangeNotifier {
  final _db = DatabaseHelper.instance;

  UserRole? _role;
  int? _activeUserId; // riderId or customerId when logged in as rider/customer
  UserModel? _currentUser;

  UserRole? get role => _role;
  int? get activeUserId => _activeUserId;
  UserModel? get currentUser => _currentUser;

  void setRole(UserRole role, {int? userId}) {
    _role = role;
    _activeUserId = userId;
    notifyListeners();
  }

  /// Returns the matched UserModel on success, null on wrong credentials.
  Future<UserModel?> login(String username, String password) async {
    final user = await _db.getUserByUsername(username);
    if (user == null || user.password != password) return null;
    _currentUser = user;
    _role = user.role;
    _activeUserId = user.riderId;
    notifyListeners();
    await _log('Logged In', "'${user.username}' signed in", 'auth');
    return user;
  }

  void logout() {
    _role = null;
    _activeUserId = null;
    _currentUser = null;
    clearSession();
    notifyListeners();
  }

  // ── SESSION (stay logged in) ────────────────────────────────────────────────

  Future<File> get _sessionFile async {
    final dir = await getApplicationSupportDirectory();
    return File(p.join(dir.path, 'aquafresh_session.dat'));
  }

  Future<void> saveSession(int userId) async {
    final file = await _sessionFile;
    await file.writeAsString(userId.toString());
  }

  Future<void> clearSession() async {
    try {
      final file = await _sessionFile;
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  /// Reads the saved session and restores the logged-in user.
  /// Returns the [UserModel] if a valid session exists, null otherwise.
  Future<UserModel?> tryAutoLogin() async {
    try {
      final file = await _sessionFile;
      if (!await file.exists()) return null;
      final idStr = (await file.readAsString()).trim();
      final id = int.tryParse(idStr);
      if (id == null) return null;
      final rows = await _db.getUsers();
      final user = rows.where((u) => u.id == id).firstOrNull;
      if (user == null) return null;
      _currentUser = user;
      _role = user.role;
      _activeUserId = user.riderId;
      notifyListeners();
      return user;
    } catch (_) {
      return null;
    }
  }

  // ── ACTIVITY LOGS ──────────────────────────────────────────────────────────

  static const _logsPageSize = 30;

  List<ActivityLog> _activityLogs = [];
  List<ActivityLog> get activityLogs => _activityLogs;

  bool _hasMoreActivityLogs = false;
  bool get hasMoreActivityLogs => _hasMoreActivityLogs;

  bool _loadingMoreLogs = false;
  bool get loadingMoreLogs => _loadingMoreLogs;

  int _logsOffset = 0;
  String? _logsCategory;

  Future<void> loadActivityLogs({String? category}) async {
    _logsCategory = category;
    _logsOffset = 0;
    final page = await _db.getActivityLogs(
        limit: _logsPageSize + 1, offset: 0, category: category);
    _hasMoreActivityLogs = page.length > _logsPageSize;
    _activityLogs = page.take(_logsPageSize).toList();
    _logsOffset = _logsPageSize;
    notifyListeners();
  }

  Future<void> loadMoreActivityLogs() async {
    if (_loadingMoreLogs || !_hasMoreActivityLogs) return;
    _loadingMoreLogs = true;
    notifyListeners();
    final page = await _db.getActivityLogs(
        limit: _logsPageSize + 1,
        offset: _logsOffset,
        category: _logsCategory);
    _hasMoreActivityLogs = page.length > _logsPageSize;
    _activityLogs = [..._activityLogs, ...page.take(_logsPageSize)];
    _logsOffset += _logsPageSize;
    _loadingMoreLogs = false;
    notifyListeners();
  }

  Future<void> _log(String action, String description, String category) async {
    await _db.insertActivityLog(ActivityLog(
      action: action,
      description: description,
      category: category,
      createdAt: DateTime.now().toIso8601String(),
      userId: _currentUser?.id,
    ));
  }

  Future<void> clearActivityLogs() async {
    await _db.clearActivityLogs();
    _activityLogs = [];
    _hasMoreActivityLogs = false;
    _logsOffset = 0;
    notifyListeners();
  }

  // ── USERS ──────────────────────────────────────────────────────────────────

  List<UserModel> _users = [];
  List<UserModel> get users => _users;

  Future<void> loadUsers() async {
    _users = await _db.getUsers();
    notifyListeners();
  }

  Future<void> addUser(UserModel u) async {
    await _db.insertUser(u);
    await loadUsers();
    await _log('User Added', "Added user '${u.username}' (${u.role.name})", 'user');
  }

  Future<void> updateUser(UserModel u) async {
    await _db.updateUser(u);
    await loadUsers();
    await _log('User Updated', "Updated user '${u.username}'", 'user');
  }

  Future<void> deleteUser(int id) async {
    final target = _users.where((u) => u.id == id).firstOrNull;
    await _db.deleteUser(id);
    await loadUsers();
    await _log('User Removed', "Removed user '${target?.username ?? '#$id'}'", 'user');
  }

  // ── SETTINGS ───────────────────────────────────────────────────────────────

  AppSettings _settings = AppSettings.defaults();
  AppSettings get settings => _settings;

  Future<void> loadSettings() async {
    _settings = await _db.getSettings();
    notifyListeners();
  }

  Future<void> updateContainerPrice(ContainerType type, double price) async {
    await _db.setSetting('price_${type.name}', price.toString());
    _settings = _settings.copyWithPrice(type, price);
    notifyListeners();
    await _log('Price Updated', "${type.name} price set to ₱${price.toStringAsFixed(2)}", 'settings');
  }

  Future<void> updateContainerMinQty(ContainerType type, int qty) async {
    await _db.setSetting('min_qty_${type.name}', qty.toString());
    _settings = _settings.copyWithMinQty(type, qty);
    notifyListeners();
  }

  Future<void> updateNewGallonPrice(ContainerType type, double price) async {
    await _db.setSetting('new_price_${type.name}', price.toString());
    _settings = _settings.copyWithNewGallonPrice(type, price);
    notifyListeners();
    await _log('New Gallon Price Updated',
        "${type.name} new gallon price set to ₱${price.toStringAsFixed(2)}", 'settings');
  }

  // ── CUSTOMERS ──────────────────────────────────────────────────────────────

  List<Customer> _customers = [];
  List<Customer> get customers => _customers;

  Future<void> loadCustomers() async {
    _customers = await _db.getCustomers();
    // Auto-expire the "New" badge after 7 days
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    final expired = _customers.where((c) => c.isNew && c.createdAt.isBefore(cutoff)).toList();
    for (final c in expired) {
      await _db.updateCustomer(c.copyWith(isNew: false));
    }
    if (expired.isNotEmpty) {
      _customers = await _db.getCustomers();
    }
    notifyListeners();
  }

  Future<Customer> addCustomer(
    String name,
    List<ContainerType> containerTypes, {
    bool isNew = true,
    int? routeId,
    String? address,
    Map<ContainerType, int> quantities = const {},
  }) async {
    final customer = Customer(
        name: name, isNew: isNew, routeId: routeId, address: address);
    final id = await _db.insertCustomer(customer);
    final saved = customer.copyWith(id: id);
    for (final type in containerTypes) {
      await _db.insertContainer(ContainerModel(type: type, customerId: id));
    }
    if (isNew) {
      final now = DateTime.now();
      for (final type in containerTypes) {
        final qty = quantities[type] ?? 1;
        await _db.insertOrder(OrderModel(
          customerId: id,
          status: OrderStatus.delivered,
          paymentStatus: PaymentStatus.pending,
          containerType: type,
          quantity: qty,
          unitPrice: _settings.newGallonPriceFor(type),
          date: now,
          source: OrderSource.newCustomer,
        ));
      }
    }
    await loadCustomers();
    await loadContainers();
    await loadOrders();
    await _log('Customer Added', "Added customer '$name'", 'customer');
    return saved;
  }

  // ── CONTAINERS ─────────────────────────────────────────────────────────────

  List<ContainerModel> _containers = [];

  Future<void> loadContainers() async {
    _containers = await _db.getAllContainers();
    notifyListeners();
  }

  List<ContainerModel> getContainersForCustomerSync(int customerId) =>
      _containers.where((c) => c.customerId == customerId).toList();

  Future<void> updateCustomer(Customer c) async {
    await _db.updateCustomer(c);
    await loadCustomers();
    await _log('Customer Updated', "Updated customer '${c.name}'", 'customer');
  }

  Future<void> deleteCustomer(int id) async {
    final target = _customers.where((c) => c.id == id).firstOrNull;
    await _db.deleteCustomer(id);
    await loadCustomers();
    await _log('Customer Removed', "Removed customer '${target?.name ?? '#$id'}'", 'customer');
  }

  // ── RIDERS ─────────────────────────────────────────────────────────────────

  List<Rider> _riders = [];
  List<Rider> get riders => _riders;

  Future<void> loadRiders() async {
    _riders = await _db.getRiders();
    notifyListeners();
  }

  Future<void> addRider(String name, double wage,
      {required String password, WagePeriod wagePeriod = WagePeriod.weekly}) async {
    final riderId = await _db
        .insertRider(Rider(name: name, wage: wage, wagePeriod: wagePeriod));
    // Auto-create a login account for the rider (username = lowercase name)
    final username = name.toLowerCase().replaceAll(' ', '_');
    await _db.insertUser(UserModel(
      username: username,
      password: password,
      role: UserRole.rider,
      riderId: riderId,
    ));
    await loadRiders();
    await loadUsers();
    await _log('Rider Added', "Added rider '$name'", 'rider');
  }

  Future<void> updateRider(Rider r) async {
    await _db.updateRider(r);
    // Sync the linked user's username when the rider's name changes
    final linked = _users.where((u) => u.riderId == r.id).firstOrNull;
    if (linked != null) {
      final newUsername = r.name.toLowerCase().replaceAll(' ', '_');
      await _db.updateUser(linked.copyWith(username: newUsername));
      await loadUsers();
    }
    await loadRiders();
    await _log('Rider Updated', "Updated rider '${r.name}'", 'rider');
  }

  Future<void> deleteRider(int id) async {
    final target = _riders.where((r) => r.id == id).firstOrNull;
    // Delete the linked rider user account first
    final linked = _users.where((u) => u.riderId == id).firstOrNull;
    if (linked != null) await _db.deleteUser(linked.id!);
    await _db.deleteRider(id);
    await loadRiders();
    await loadUsers();
    await _log('Rider Removed', "Removed rider '${target?.name ?? '#$id'}'", 'rider');
  }

  Rider? getRiderById(int id) =>
      _riders.where((r) => r.id == id).firstOrNull;

  Future<void> remitRiderSalary(Rider r, {double? amount}) async {
    final paidAmount = amount ?? r.wage;
    final now = DateTime.now();
    await addExpense(Expense(
      description: 'Salary – ${r.name} (${r.wagePeriod.label})',
      amount: paidAmount,
      category: ExpenseCategory.wages,
    ));
    await _db.insertSalaryPayment(SalaryPayment(
      employeeType: EmployeeType.rider,
      employeeId: r.id!,
      employeeName: r.name,
      amount: paidAmount,
      wagePeriod: r.wagePeriod,
      paidAt: now,
    ));
    await _db.updateRider(r.copyWith(lastPaidAt: now));
    await loadRiders();
    await loadSalaryPayments();
    await _log('Salary Remitted',
        "Paid ₱${paidAmount.toStringAsFixed(2)} to rider '${r.name}'", 'remittance');
  }

  // ── CLEANERS ───────────────────────────────────────────────────────────────

  List<Cleaner> _cleaners = [];
  List<Cleaner> get cleaners => _cleaners;

  Future<void> loadCleaners() async {
    _cleaners = await _db.getCleaners();
    notifyListeners();
  }

  Future<void> addCleaner(String name, double wage,
      {WagePeriod wagePeriod = WagePeriod.weekly}) async {
    await _db
        .insertCleaner(Cleaner(name: name, wage: wage, wagePeriod: wagePeriod));
    await loadCleaners();
    await _log('Cleaner Added', "Added cleaner '$name'", 'cleaner');
  }

  Future<void> updateCleaner(Cleaner c) async {
    await _db.updateCleaner(c);
    await loadCleaners();
    await _log('Cleaner Updated', "Updated cleaner '${c.name}'", 'cleaner');
  }

  Future<void> deleteCleaner(int id) async {
    final target = _cleaners.where((c) => c.id == id).firstOrNull;
    await _db.deleteCleaner(id);
    await loadCleaners();
    await _log('Cleaner Removed', "Removed cleaner '${target?.name ?? '#$id'}'", 'cleaner');
  }

  Future<void> remitCleanerSalary(Cleaner c, {double? amount}) async {
    final paidAmount = amount ?? c.wage;
    final now = DateTime.now();
    await addExpense(Expense(
      description: 'Salary – ${c.name} (${c.wagePeriod.label})',
      amount: paidAmount,
      category: ExpenseCategory.wages,
    ));
    await _db.insertSalaryPayment(SalaryPayment(
      employeeType: EmployeeType.cleaner,
      employeeId: c.id!,
      employeeName: c.name,
      amount: paidAmount,
      wagePeriod: c.wagePeriod,
      paidAt: now,
    ));
    await _db.updateCleaner(c.copyWith(lastPaidAt: now));
    await loadCleaners();
    await loadSalaryPayments();
    await _log('Salary Remitted',
        "Paid ₱${paidAmount.toStringAsFixed(2)} to cleaner '${c.name}'", 'remittance');
  }

  // ── SALARY PAYMENTS ────────────────────────────────────────────────────────

  List<SalaryPayment> _salaryPayments = [];
  List<SalaryPayment> get salaryPayments => _salaryPayments;

  Future<void> loadSalaryPayments() async {
    _salaryPayments = await _db.getSalaryPayments();
    notifyListeners();
  }

  // ── ROUTES ─────────────────────────────────────────────────────────────────

  List<RouteModel> _routes = [];
  List<RouteModel> get routes => _routes;

  Future<void> loadRoutes() async {
    _routes = await _db.getRoutes();
    notifyListeners();
  }

  Future<void> addRoute(RouteModel r) async {
    await _db.insertRoute(r);
    await loadRoutes();
    await _log('Route Added', "Added route '${r.name}'", 'route');
  }

  Future<void> updateRoute(RouteModel r) async {
    await _db.updateRoute(r);
    await loadRoutes();
    await _log('Route Updated', "Updated route '${r.name}'", 'route');
  }

  Future<void> deleteRoute(int id) async {
    final target = _routes.where((r) => r.id == id).firstOrNull;
    await _db.deleteRoute(id);
    await loadRoutes();
    await _log('Route Removed', "Removed route '${target?.name ?? '#$id'}'", 'route');
  }

  // ── ORDERS ─────────────────────────────────────────────────────────────────

  List<OrderModel> _orders = [];
  List<OrderModel> get orders => _orders;

  Future<void> loadOrders() async {
    _orders = await _db.getOrders();
    notifyListeners();
  }

  Future<void> addOrder(OrderModel o) async {
    await _db.insertOrder(o);
    // Deduct safety seal per order
    await _db.decrementSafetySeal();
    await loadOrders();
    await loadInventory();
    final cname = getCustomerById(o.customerId)?.name ?? '#${o.customerId}';
    await _log('Order Created', "New order for '$cname' – ${o.containerType.name} ×${o.quantity}", 'order');
  }

  /// Force-generates a pending order for [customerId] today, bypassing the
  /// one-per-day guard. Used by admins to handle exceptional cases.
  Future<void> forceGenerateOrder({
    required int customerId,
    required int riderId,
    required int? routeId,
    required ContainerType containerType,
  }) async {
    await _db.insertOrder(OrderModel(
      customerId: customerId,
      riderId: riderId,
      routeId: routeId,
      status: OrderStatus.pending,
      paymentStatus: PaymentStatus.pending,
      containerType: containerType,
      source: OrderSource.route,
    ));
    await _db.decrementSafetySeal();
    await loadOrders();
    await loadInventory();
    final cname = getCustomerById(customerId)?.name ?? '#$customerId';
    await _log('Force Generated', "Admin force-generated order for '$cname' – ${containerType.name}", 'order');
  }

  Future<void> updateOrderStatus(OrderModel o, OrderStatus status) async {
    final updated = o.copyWith(status: status);
    await _db.updateOrder(updated);
    await loadOrders();
    final cname = getCustomerById(o.customerId)?.name ?? '#${o.customerId}';
    final label = status == OrderStatus.inTransit ? 'Picked Up' : status.name;
    await _log('Order $label', "Order #${o.id} for '$cname' → $label", 'order');
  }

  Future<void> deliverOrder(
      OrderModel o, ContainerType containerType, int quantity) async {
    final updated = o.copyWith(
      status: OrderStatus.delivered,
      containerType: containerType,
      quantity: quantity,
      unitPrice: _settings.priceFor(containerType),
    );
    await _db.updateOrder(updated);
    await loadOrders();
    final cname = getCustomerById(o.customerId)?.name ?? '#${o.customerId}';
    await _log('Order Delivered', "Delivered $quantity×${containerType.name} to '$cname'", 'order');
  }

  /// Delivers multiple container types from a single confirmation.
  /// Updates the base order for its matching type; creates instant-delivered
  /// orders for any additional types the rider includes.
  Future<void> deliverMultiple(
      OrderModel baseOrder, Map<ContainerType, int> quantities) async {
    for (final entry in quantities.entries) {
      final type = entry.key;
      final qty = entry.value;
      if (qty <= 0) continue;
      final unitPrice = _settings.priceFor(type);
      if (type == baseOrder.containerType) {
        await _db.updateOrder(baseOrder.copyWith(
          status: OrderStatus.delivered,
          quantity: qty,
          unitPrice: unitPrice,
        ));
      } else {
        await _db.insertOrder(OrderModel(
          customerId: baseOrder.customerId,
          riderId: baseOrder.riderId,
          routeId: baseOrder.routeId,
          status: OrderStatus.delivered,
          paymentStatus: baseOrder.paymentStatus,
          containerType: type,
          quantity: qty,
          unitPrice: unitPrice,
          date: baseOrder.date,
          isUnscheduled: baseOrder.isUnscheduled,
          source: baseOrder.source,
        ));
        await _db.decrementSafetySeal();
      }
    }
    await loadOrders();
    await loadInventory();
    final cname2 = getCustomerById(baseOrder.customerId)?.name ?? '#${baseOrder.customerId}';
    final total = quantities.values.fold(0, (s, v) => s + v);
    await _log('Order Delivered', "Delivered $total item(s) to '$cname2'", 'order');
  }

  Future<void> updateOrderPayment(OrderModel o, PaymentStatus payment) async {
    final updated = o.copyWith(paymentStatus: payment);
    await _db.updateOrder(updated);
    await loadOrders();
    final cname = getCustomerById(o.customerId)?.name ?? '#${o.customerId}';
    await _log('Payment Updated', "Order #${o.id} for '$cname' → ${payment.name}", 'order');
  }

  Future<void> deleteOrder(int id) async {
    final target = _orders.where((o) => o.id == id).firstOrNull;
    await _db.deleteOrder(id);
    await loadOrders();
    final cname = target != null ? (getCustomerById(target.customerId)?.name ?? '#${target.customerId}') : '#$id';
    await _log('Order Deleted', "Deleted order #$id for '$cname'", 'order');
  }

  List<OrderModel> getOrdersForCustomer(int customerId) =>
      _orders.where((o) => o.customerId == customerId).toList();

  List<OrderModel> getOrdersForRider(int riderId) =>
      _orders
          .where((o) => o.riderId == riderId && o.status != OrderStatus.delivered)
          .toList();

  List<OrderModel> getDeliveredOrdersForRider(int riderId) =>
      _orders
          .where((o) => o.riderId == riderId && o.status == OrderStatus.delivered)
          .toList();

  // ── INVENTORY ──────────────────────────────────────────────────────────────

  List<InventoryItem> _inventory = [];
  List<InventoryItem> get inventory => _inventory;

  Future<void> loadInventory() async {
    _inventory = await _db.getInventory();
    notifyListeners();
  }

  Future<void> updateInventory(InventoryItem item) async {
    await _db.updateInventory(item);
    await loadInventory();
    await _log('Inventory Updated', "${item.label}: stock set to ${item.stock}", 'inventory');
  }

  Future<void> addInventoryItem(String name,
      {int initialStock = 0, int restockThreshold = 0}) async {
    await _db.insertInventoryItem(InventoryItem(
      type: name,
      stock: initialStock,
      restockThreshold: restockThreshold,
    ));
    await loadInventory();
    await _log('Inventory Item Added', "Added stock item '$name'", 'inventory');
  }

  Future<void> deleteInventoryItem(int id) async {
    final target = _inventory.where((i) => i.id == id).firstOrNull;
    await _db.deleteInventoryItem(id);
    await loadInventory();
    await _log('Inventory Item Removed',
        "Removed stock item '${target?.label ?? '#$id'}'", 'inventory');
  }

  // ── EXPENSES ───────────────────────────────────────────────────────────────

  List<Expense> _expenses = [];
  List<Expense> get expenses => _expenses;

  Future<void> loadExpenses() async {
    _expenses = await _db.getExpenses();
    notifyListeners();
  }

  Future<void> addExpense(Expense e) async {
    await _db.insertExpense(e);
    await loadExpenses();
    await _log('Expense Recorded', "₱${e.amount.toStringAsFixed(2)} – ${e.description}", 'expense');
  }

  Future<void> deleteExpense(int id) async {
    final target = _expenses.where((e) => e.id == id).firstOrNull;
    await _db.deleteExpense(id);
    await loadExpenses();
    await _log('Expense Deleted', "Deleted expense: ${target?.description ?? '#$id'}", 'expense');
  }

  // ── BOOTSTRAP ──────────────────────────────────────────────────────────────

  Future<void> loadAll() async {
    await loadSettings();
    await loadCustomers();
    await loadRiders();
    await loadCleaners();
    await loadSalaryPayments();
    await loadRoutes();
    await loadOrders();
    await loadInventory();
    await loadExpenses();
    await loadContainers();
    await loadUsers();
  }

  // ── HELPERS ────────────────────────────────────────────────────────────────

  Customer? getCustomerById(int id) =>
      _customers.where((c) => c.id == id).firstOrNull;

  // Weekly billing for a customer
  Map<String, List<OrderModel>> getWeeklyBilling(int customerId) {
    final customerOrders = getOrdersForCustomer(customerId);
    final Map<String, List<OrderModel>> weeks = {};
    for (final o in customerOrders) {
      final weekStart = o.date.subtract(Duration(days: o.date.weekday - 1));
      final key =
          '${weekStart.year}-W${_weekNumber(o.date).toString().padLeft(2, '0')}';
      weeks.putIfAbsent(key, () => []).add(o);
    }
    return weeks;
  }

  int _weekNumber(DateTime date) {
    final firstDayOfYear = DateTime(date.year, 1, 1);
    return ((date.difference(firstDayOfYear).inDays + firstDayOfYear.weekday) /
            7)
        .ceil();
  }

  double get totalSales => _orders
      .where((o) => o.status == OrderStatus.delivered)
      .fold(0.0, (sum, o) => sum + o.amount);

  Map<OrderSource, double> get salesBySource {
    final Map<OrderSource, double> totals = {};
    for (final o in _orders.where((o) => o.status == OrderStatus.delivered)) {
      totals[o.source] = (totals[o.source] ?? 0) + o.amount;
    }
    return totals;
  }

  Map<ContainerType, double> get salesByContainerType {
    final Map<ContainerType, double> totals = {};
    for (final o in _orders.where((o) => o.status == OrderStatus.delivered)) {
      totals[o.containerType] = (totals[o.containerType] ?? 0) + o.amount;
    }
    return totals;
  }

  /// Returns customers sorted by total sales, descending.
  List<MapEntry<Customer, double>> get topCustomersBySales {
    final Map<int, double> byId = {};
    for (final o in _orders.where((o) => o.status == OrderStatus.delivered)) {
      byId[o.customerId] = (byId[o.customerId] ?? 0) + o.amount;
    }
    final entries = byId.entries
        .map((e) {
          final c = getCustomerById(e.key);
          return c != null ? MapEntry(c, e.value) : null;
        })
        .whereType<MapEntry<Customer, double>>()
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries;
  }

  double get totalExpenses =>
      _expenses.fold(0.0, (sum, e) => sum + e.amount);

  double get netProfit => totalSales - totalExpenses;

  // Total expenses by category
  Map<ExpenseCategory, double> get expensesByCategory {
    final Map<ExpenseCategory, double> totals = {};
    for (final e in _expenses) {
      totals[e.category] = (totals[e.category] ?? 0) + e.amount;
    }
    return totals;
  }

  // ── SCHEDULE QUEUE ─────────────────────────────────────────────────────────

  /// Returns the schedule queue for a rider on a given weekday (1=Mon…7=Sun).
  /// Active orders are matched strictly to the target calendar date so that
  /// leftover orders from a previous week never suppress today's generation.
  List<ScheduleEntry> getScheduleForDay(int riderId, int weekday) {
    // Compute the calendar date that corresponds to [weekday].
    final now  = DateTime.now();
    final diff = (weekday - now.weekday) % 7;
    final targetDate = DateTime(now.year, now.month, now.day + diff);

    final entries = <ScheduleEntry>[];
    for (final route in _routes) {
      if (!route.riderIds.contains(riderId)) continue;
      final isDelivery = route.deliveryDays.contains(weekday);
      final isPickup   = route.pickupDays.contains(weekday);
      if (!isDelivery && !isPickup) continue;

      final type = (isDelivery && isPickup)
          ? ScheduleType.both
          : isDelivery
              ? ScheduleType.delivery
              : ScheduleType.pickup;

      for (final customer in _customers.where((c) => c.routeId == route.id)) {
        // Strict date match: ALL orders for [targetDate], including delivered.
        // This enforces one-generation-per-day — a delivered order still
        // occupies the slot and prevents re-generation.
        final activeOrders = _orders
            .where((o) =>
                o.customerId == customer.id! &&
                o.date.year  == targetDate.year &&
                o.date.month == targetDate.month &&
                o.date.day   == targetDate.day)
            .toList();
        final containerTypes = getContainersForCustomerSync(customer.id!)
            .map((c) => c.type)
            .toList();
        entries.add(ScheduleEntry(
          route: route,
          customer: customer,
          orders: activeOrders,
          scheduleType: type,
          containerTypes: containerTypes,
        ));
      }
    }
    return entries;
  }

  List<ScheduleEntry> getTodaySchedule(int riderId) =>
      getScheduleForDay(riderId, DateTime.now().weekday);

  /// Auto-creates a pending order for every scheduled customer on [weekday]
  /// who has no active order yet for today. Returns the number of orders created.
  /// Strictly refuses to generate for any weekday other than the current one.
  Future<int> generateScheduleOrders(int riderId, int weekday,
      {ScheduleType? onlyType}) async {
    // Hard guard: generation is only allowed for the actual current day.
    if (weekday != DateTime.now().weekday) return 0;

    final schedule = getScheduleForDay(riderId, weekday);
    final filtered = onlyType == null
        ? schedule
        : schedule.where((e) =>
            e.scheduleType == onlyType ||
            e.scheduleType == ScheduleType.both);
    final needsOrders = filtered.where((e) => e.hasMissingOrders).toList();
    if (needsOrders.isEmpty) return 0;

    int created = 0;
    for (final entry in needsOrders) {
      if (entry.containerTypes.isEmpty) continue;
      final activeTypes = entry.orders.map((o) => o.containerType).toSet();
      for (final type in entry.containerTypes) {
        if (activeTypes.contains(type)) continue;
        await _db.insertOrder(OrderModel(
          customerId: entry.customer.id!,
          riderId: riderId,
          routeId: entry.route.id,
          status: OrderStatus.pending,
          paymentStatus: PaymentStatus.pending,
          containerType: type,
          source: OrderSource.route,
        ));
        await _db.decrementSafetySeal();
        created++;
      }
    }
    if (created > 0) {
      await loadOrders();
      await loadInventory();
      final rname = getRiderById(riderId)?.name ?? '#$riderId';
      await _log('Orders Generated', "Generated $created order(s) for rider '$rname'", 'schedule');
    }
    return created;
  }
}
