import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import '../models/customer.dart';
import '../models/container_model.dart';
import '../models/order_model.dart';
import '../models/rider.dart';
import '../models/cleaner.dart';
import '../models/salary_payment.dart';
import '../models/route_model.dart';
import '../models/inventory_item.dart';
import '../models/app_settings.dart';
import '../models/expense.dart';
import '../models/user_model.dart';
import '../models/activity_log.dart';
import '../providers/app_provider.dart' show UserRole;

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  static Future<Database>? _dbFuture;

  DatabaseHelper._internal();

  Future<Database> get db {
    _dbFuture ??= _initDb();
    return _dbFuture!;
  }

  Future<Database> _initDb() async {
    final String dbPath;
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      final dir = await getApplicationSupportDirectory();
      dbPath = join(dir.path, 'aquafresh.db');
    } else {
      dbPath = join(await getDatabasesPath(), 'aquafresh.db');
    }
    return databaseFactoryFfi.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 16,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE customers ADD COLUMN route_id INTEGER');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE customers ADD COLUMN address TEXT');
    }
    if (oldVersion < 4) {
      await db.execute(
          "ALTER TABLE routes ADD COLUMN pickup_days TEXT NOT NULL DEFAULT ''");
    }
    if (oldVersion < 5) {
      await db.execute(
          'ALTER TABLE orders ADD COLUMN quantity INTEGER NOT NULL DEFAULT 1');
    }
    if (oldVersion < 6) {
      await db.execute(
          'ALTER TABLE orders ADD COLUMN unit_price REAL NOT NULL DEFAULT 25.0');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS settings (
          key TEXT PRIMARY KEY,
          value TEXT NOT NULL
        )
      ''');
      await db.insert('settings', {'key': 'price_bottle', 'value': '25.0'},
          conflictAlgorithm: ConflictAlgorithm.ignore);
      await db.insert(
          'settings', {'key': 'price_roundDispenser', 'value': '25.0'},
          conflictAlgorithm: ConflictAlgorithm.ignore);
      await db.insert(
          'settings', {'key': 'price_slimGallon', 'value': '25.0'},
          conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    if (oldVersion < 7) {
      await db.update('settings', {'value': '7.0'},
          where: 'key = ?', whereArgs: ['price_bottle']);
      await db.insert(
          'settings', {'key': 'min_qty_bottle', 'value': '200'},
          conflictAlgorithm: ConflictAlgorithm.ignore);
      await db.insert(
          'settings', {'key': 'min_qty_roundDispenser', 'value': '1'},
          conflictAlgorithm: ConflictAlgorithm.ignore);
      await db.insert(
          'settings', {'key': 'min_qty_slimGallon', 'value': '1'},
          conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    if (oldVersion < 8) {
      await db.execute(
          "ALTER TABLE orders ADD COLUMN source TEXT NOT NULL DEFAULT 'manual'");
    }
    if (oldVersion < 9) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS users (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          username TEXT NOT NULL UNIQUE,
          password TEXT NOT NULL,
          role TEXT NOT NULL,
          rider_id INTEGER
        )
      ''');
      await db.insert('users', {
        'username': 'admin',
        'password': 'admin1234',
        'role': UserRole.admin.name,
        'rider_id': null,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    if (oldVersion < 10) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS activity_logs (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          action TEXT NOT NULL,
          description TEXT NOT NULL,
          category TEXT NOT NULL,
          created_at TEXT NOT NULL,
          user_id INTEGER
        )
      ''');
    }
    if (oldVersion < 11) {
      await db.execute(
          'ALTER TABLE orders ADD COLUMN created_at TEXT');
    }
    if (oldVersion < 12) {
      await db.insert('settings',
          {'key': 'new_price_bottle', 'value': '50.0'},
          conflictAlgorithm: ConflictAlgorithm.ignore);
      await db.insert('settings',
          {'key': 'new_price_roundDispenser', 'value': '300.0'},
          conflictAlgorithm: ConflictAlgorithm.ignore);
      await db.insert('settings',
          {'key': 'new_price_slimGallon', 'value': '280.0'},
          conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    if (oldVersion < 13) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS cleaners (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          wage REAL NOT NULL
        )
      ''');
    }
    if (oldVersion < 14) {
      await db.execute(
          "ALTER TABLE riders ADD COLUMN wage_period TEXT NOT NULL DEFAULT 'weekly'");
      await db.execute(
          "ALTER TABLE cleaners ADD COLUMN wage_period TEXT NOT NULL DEFAULT 'weekly'");
    }
    if (oldVersion < 15) {
      await db.execute('ALTER TABLE riders ADD COLUMN last_paid_at TEXT');
      await db.execute('ALTER TABLE cleaners ADD COLUMN last_paid_at TEXT');
    }
    if (oldVersion < 16) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS salary_payments (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          employee_type TEXT NOT NULL,
          employee_id INTEGER NOT NULL,
          employee_name TEXT NOT NULL,
          amount REAL NOT NULL,
          wage_period TEXT NOT NULL,
          paid_at TEXT NOT NULL
        )
      ''');
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE customers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        is_new INTEGER DEFAULT 1,
        created_at TEXT NOT NULL,
        route_id INTEGER,
        address TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE containers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        customer_id INTEGER NOT NULL,
        FOREIGN KEY (customer_id) REFERENCES customers(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE riders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        wage REAL NOT NULL,
        wage_period TEXT NOT NULL DEFAULT 'weekly',
        last_paid_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE cleaners (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        wage REAL NOT NULL,
        wage_period TEXT NOT NULL DEFAULT 'weekly',
        last_paid_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE routes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        days TEXT NOT NULL DEFAULT '',
        pickup_days TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE route_riders (
        route_id INTEGER NOT NULL,
        rider_id INTEGER NOT NULL,
        PRIMARY KEY (route_id, rider_id),
        FOREIGN KEY (route_id) REFERENCES routes(id),
        FOREIGN KEY (rider_id) REFERENCES riders(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE orders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customer_id INTEGER NOT NULL,
        rider_id INTEGER,
        route_id INTEGER,
        status TEXT NOT NULL DEFAULT 'pending',
        payment_status TEXT NOT NULL DEFAULT 'pending',
        container_type TEXT NOT NULL,
        date TEXT NOT NULL,
        created_at TEXT,
        is_biglaang INTEGER DEFAULT 0,
        quantity INTEGER NOT NULL DEFAULT 1,
        unit_price REAL NOT NULL DEFAULT 25.0,
        source TEXT NOT NULL DEFAULT 'manual',
        FOREIGN KEY (customer_id) REFERENCES customers(id),
        FOREIGN KEY (rider_id) REFERENCES riders(id),
        FOREIGN KEY (route_id) REFERENCES routes(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE inventory_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        stock INTEGER NOT NULL,
        restock_threshold INTEGER NOT NULL,
        last_restocked TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE salary_payments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        employee_type TEXT NOT NULL,
        employee_id INTEGER NOT NULL,
        employee_name TEXT NOT NULL,
        amount REAL NOT NULL,
        wage_period TEXT NOT NULL,
        paid_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL,
        role TEXT NOT NULL,
        rider_id INTEGER
      )
    ''');
    await db.insert('users', {
      'username': 'admin',
      'password': 'admin1234',
      'role': UserRole.admin.name,
      'rider_id': null,
    });

    await db.execute('''
      CREATE TABLE activity_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        action TEXT NOT NULL,
        description TEXT NOT NULL,
        category TEXT NOT NULL,
        created_at TEXT NOT NULL,
        user_id INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        description TEXT NOT NULL,
        amount REAL NOT NULL,
        category TEXT NOT NULL,
        date TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
    await db.insert('settings', {'key': 'price_bottle', 'value': '7.0'});
    await db.insert(
        'settings', {'key': 'price_roundDispenser', 'value': '25.0'});
    await db.insert('settings', {'key': 'price_slimGallon', 'value': '25.0'});
    await db.insert('settings', {'key': 'min_qty_bottle', 'value': '200'});
    await db.insert(
        'settings', {'key': 'min_qty_roundDispenser', 'value': '1'});
    await db.insert('settings', {'key': 'min_qty_slimGallon', 'value': '1'});
    await db.insert(
        'settings', {'key': 'new_price_bottle', 'value': '50.0'});
    await db.insert(
        'settings', {'key': 'new_price_roundDispenser', 'value': '300.0'});
    await db.insert(
        'settings', {'key': 'new_price_slimGallon', 'value': '280.0'});

    // Seed inventory items
    await db.insert('inventory_items', {
      'type': 'safetySeal',
      'stock': 100,
      'restock_threshold': 20,
      'last_restocked': null,
    });
    await db.insert('inventory_items', {
      'type': 'waterFilter',
      'stock': 5,
      'restock_threshold': 1,
      'last_restocked': null,
    });
  }

  // ── CUSTOMERS ──────────────────────────────────────────────────────────────

  Future<int> insertCustomer(Customer c) async =>
      (await db).insert('customers', c.toMap());

  Future<List<Customer>> getCustomers() async {
    final rows = await (await db).query('customers', orderBy: 'name ASC');
    return rows.map(Customer.fromMap).toList();
  }

  Future<Customer?> getCustomer(int id) async {
    final rows =
        await (await db).query('customers', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Customer.fromMap(rows.first);
  }

  Future<void> updateCustomer(Customer c) async =>
      (await db).update('customers', c.toMap(), where: 'id = ?', whereArgs: [c.id]);

  Future<void> deleteCustomer(int id) async =>
      (await db).delete('customers', where: 'id = ?', whereArgs: [id]);

  // ── CONTAINERS ─────────────────────────────────────────────────────────────

  Future<int> insertContainer(ContainerModel c) async =>
      (await db).insert('containers', c.toMap());

  Future<List<ContainerModel>> getContainersForCustomer(int customerId) async {
    final rows = await (await db).query('containers',
        where: 'customer_id = ?', whereArgs: [customerId]);
    return rows.map(ContainerModel.fromMap).toList();
  }

  Future<List<ContainerModel>> getAllContainers() async {
    final rows = await (await db).query('containers');
    return rows.map(ContainerModel.fromMap).toList();
  }

  // ── RIDERS ─────────────────────────────────────────────────────────────────

  Future<int> insertRider(Rider r) async =>
      (await db).insert('riders', r.toMap());

  Future<List<Rider>> getRiders() async {
    final rows = await (await db).query('riders', orderBy: 'name ASC');
    return rows.map(Rider.fromMap).toList();
  }

  Future<void> updateRider(Rider r) async =>
      (await db).update('riders', r.toMap(), where: 'id = ?', whereArgs: [r.id]);

  Future<void> deleteRider(int id) async =>
      (await db).delete('riders', where: 'id = ?', whereArgs: [id]);

  // ── CLEANERS ───────────────────────────────────────────────────────────────

  Future<int> insertCleaner(Cleaner c) async =>
      (await db).insert('cleaners', c.toMap());

  Future<List<Cleaner>> getCleaners() async {
    final rows = await (await db).query('cleaners', orderBy: 'name ASC');
    return rows.map(Cleaner.fromMap).toList();
  }

  Future<void> updateCleaner(Cleaner c) async =>
      (await db).update('cleaners', c.toMap(), where: 'id = ?', whereArgs: [c.id]);

  Future<void> deleteCleaner(int id) async =>
      (await db).delete('cleaners', where: 'id = ?', whereArgs: [id]);

  // ── SALARY PAYMENTS ────────────────────────────────────────────────────────

  Future<int> insertSalaryPayment(SalaryPayment p) async =>
      (await db).insert('salary_payments', p.toMap());

  Future<List<SalaryPayment>> getSalaryPayments() async {
    final rows =
        await (await db).query('salary_payments', orderBy: 'paid_at DESC');
    return rows.map(SalaryPayment.fromMap).toList();
  }

  // ── ROUTES ─────────────────────────────────────────────────────────────────

  Future<int> insertRoute(RouteModel r) async {
    final database = await db;
    final id = await database.insert('routes', r.toMap());
    for (final riderId in r.riderIds) {
      await database.insert(
          'route_riders', {'route_id': id, 'rider_id': riderId});
    }
    return id;
  }

  Future<List<RouteModel>> getRoutes() async {
    final database = await db;
    final rows = await database.query('routes');
    final routes = <RouteModel>[];
    for (final row in rows) {
      final route = RouteModel.fromMap(row);
      final riderRows = await database.query('route_riders',
          where: 'route_id = ?', whereArgs: [route.id]);
      route.riderIds = riderRows.map((r) => r['rider_id'] as int).toList();
      routes.add(route);
    }
    return routes;
  }

  Future<void> updateRoute(RouteModel r) async {
    final database = await db;
    await database.update('routes', r.toMap(),
        where: 'id = ?', whereArgs: [r.id]);
    await database.delete('route_riders',
        where: 'route_id = ?', whereArgs: [r.id]);
    for (final riderId in r.riderIds) {
      await database.insert(
          'route_riders', {'route_id': r.id, 'rider_id': riderId});
    }
  }

  Future<void> deleteRoute(int id) async {
    final database = await db;
    await database.delete('route_riders',
        where: 'route_id = ?', whereArgs: [id]);
    await database.delete('routes', where: 'id = ?', whereArgs: [id]);
  }

  // ── ORDERS ─────────────────────────────────────────────────────────────────

  Future<int> insertOrder(OrderModel o) async =>
      (await db).insert('orders', o.toMap());

  Future<List<OrderModel>> getOrders() async {
    final rows = await (await db).query('orders', orderBy: 'date DESC');
    return rows.map(OrderModel.fromMap).toList();
  }

  Future<List<OrderModel>> getOrdersForCustomer(int customerId) async {
    final rows = await (await db).query('orders',
        where: 'customer_id = ?',
        whereArgs: [customerId],
        orderBy: 'date DESC');
    return rows.map(OrderModel.fromMap).toList();
  }

  Future<List<OrderModel>> getOrdersForRider(int riderId) async {
    final rows = await (await db).query('orders',
        where: 'rider_id = ? AND status != ?',
        whereArgs: [riderId, 'delivered'],
        orderBy: 'date DESC');
    return rows.map(OrderModel.fromMap).toList();
  }

  Future<void> updateOrder(OrderModel o) async =>
      (await db).update('orders', o.toMap(), where: 'id = ?', whereArgs: [o.id]);

  Future<void> deleteOrder(int id) async =>
      (await db).delete('orders', where: 'id = ?', whereArgs: [id]);

  // ── INVENTORY ──────────────────────────────────────────────────────────────

  Future<List<InventoryItem>> getInventory() async {
    final rows = await (await db).query('inventory_items');
    return rows.map(InventoryItem.fromMap).toList();
  }

  Future<void> updateInventory(InventoryItem item) async =>
      (await db).update('inventory_items', item.toMap(),
          where: 'id = ?', whereArgs: [item.id]);

  Future<int> insertInventoryItem(InventoryItem item) async =>
      (await db).insert('inventory_items', item.toMap());

  Future<void> deleteInventoryItem(int id) async =>
      (await db).delete('inventory_items', where: 'id = ?', whereArgs: [id]);

  Future<void> decrementSafetySeal() async {
    final database = await db;
    await database.rawUpdate(
        'UPDATE inventory_items SET stock = MAX(stock - 1, 0) WHERE type = ?',
        ['safetySeal']);
  }

  // ── EXPENSES ───────────────────────────────────────────────────────────────

  Future<int> insertExpense(Expense e) async =>
      (await db).insert('expenses', e.toMap());

  Future<List<Expense>> getExpenses() async {
    final rows = await (await db).query('expenses', orderBy: 'date DESC');
    return rows.map(Expense.fromMap).toList();
  }

  Future<void> deleteExpense(int id) async =>
      (await db).delete('expenses', where: 'id = ?', whereArgs: [id]);

  // ── SETTINGS ───────────────────────────────────────────────────────────────

  Future<AppSettings> getSettings() async {
    final rows = await (await db).query('settings');
    final map = {for (final r in rows) r['key'] as String: r['value'] as String};
    return AppSettings(
      prices: {
        ContainerType.bottle:
            double.tryParse(map['price_bottle'] ?? '') ?? 7.0,
        ContainerType.roundDispenser:
            double.tryParse(map['price_roundDispenser'] ?? '') ?? 25.0,
        ContainerType.slimGallon:
            double.tryParse(map['price_slimGallon'] ?? '') ?? 25.0,
      },
      newGallonPrices: {
        ContainerType.bottle:
            double.tryParse(map['new_price_bottle'] ?? '') ?? 50.0,
        ContainerType.roundDispenser:
            double.tryParse(map['new_price_roundDispenser'] ?? '') ?? 300.0,
        ContainerType.slimGallon:
            double.tryParse(map['new_price_slimGallon'] ?? '') ?? 280.0,
      },
      minQuantities: {
        ContainerType.bottle:
            int.tryParse(map['min_qty_bottle'] ?? '') ?? 200,
        ContainerType.roundDispenser:
            int.tryParse(map['min_qty_roundDispenser'] ?? '') ?? 1,
        ContainerType.slimGallon:
            int.tryParse(map['min_qty_slimGallon'] ?? '') ?? 1,
      },
    );
  }

  Future<void> setSetting(String key, String value) async {
    await (await db).insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ── USERS ──────────────────────────────────────────────────────────────────

  Future<int> insertUser(UserModel u) async =>
      (await db).insert('users', u.toMap()..remove('id'));

  Future<List<UserModel>> getUsers() async {
    final rows = await (await db).query('users', orderBy: 'username ASC');
    return rows.map(UserModel.fromMap).toList();
  }

  Future<UserModel?> getUserByUsername(String username) async {
    final rows = await (await db)
        .query('users', where: 'username = ?', whereArgs: [username]);
    return rows.isEmpty ? null : UserModel.fromMap(rows.first);
  }

  Future<void> updateUser(UserModel u) async =>
      (await db).update('users', u.toMap(), where: 'id = ?', whereArgs: [u.id]);

  Future<void> deleteUser(int id) async =>
      (await db).delete('users', where: 'id = ?', whereArgs: [id]);

  // ── ACTIVITY LOGS ──────────────────────────────────────────────────────────

  Future<void> insertActivityLog(ActivityLog log) async =>
      (await db).insert('activity_logs', log.toMap());

  Future<List<ActivityLog>> getActivityLogs({
    int limit = 100,
    int offset = 0,
    String? category,
  }) async {
    final d = await db;
    final rows = await d.query(
      'activity_logs',
      where: category != null ? 'category = ?' : null,
      whereArgs: category != null ? [category] : null,
      orderBy: 'created_at DESC',
      limit: limit,
      offset: offset,
    );
    return rows.map(ActivityLog.fromMap).toList();
  }

  Future<void> clearActivityLogs() async =>
      (await db).delete('activity_logs');
}
