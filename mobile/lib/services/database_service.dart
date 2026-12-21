import 'dart:convert';
import 'dart:math';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../core/utils.dart';

class DatabaseService {
  DatabaseService({this.databaseName = 'mazraati_plus.db'});
  final String databaseName;
  Database? _database;

  Future<Database> get database async => _database ??= await open();

  Future<Database> open({String? path}) async => openDatabase(
        path ?? join(await getDatabasesPath(), databaseName),
        version: 1,
        onCreate: (db, version) => createSchema(db),
        onUpgrade: (db, oldVersion, newVersion) => migrate(db),
      );

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }

  Future<void> createSchema(Database db) async {
    final statements = <String>[
      '''CREATE TABLE users (id INTEGER PRIMARY KEY AUTOINCREMENT, username TEXT NOT NULL UNIQUE, password_hash TEXT NOT NULL, salt TEXT NOT NULL, full_name TEXT NOT NULL, role TEXT NOT NULL CHECK(role IN ('admin','manager','cashier')), is_active INTEGER NOT NULL DEFAULT 1, created_at TEXT NOT NULL DEFAULT (datetime('now','localtime')), last_seen_at TEXT)''',
      '''CREATE TABLE products (id INTEGER PRIMARY KEY AUTOINCREMENT, code TEXT NOT NULL UNIQUE, name TEXT NOT NULL, barcode TEXT, category TEXT, product_type TEXT, description TEXT, packages_count INTEGER NOT NULL DEFAULT 0, loose_packages INTEGER NOT NULL DEFAULT 0, loose_units REAL NOT NULL DEFAULT 0, total_units REAL NOT NULL DEFAULT 0, units_per_package REAL NOT NULL DEFAULT 1, weight_per_unit REAL NOT NULL DEFAULT 1, base_unit TEXT NOT NULL DEFAULT 'قطعة', carton_units REAL NOT NULL DEFAULT 1, units_per_pack REAL NOT NULL DEFAULT 1, unit_custom TEXT, purchase_price REAL NOT NULL DEFAULT 0, sale_price REAL NOT NULL DEFAULT 0, offer_price REAL NOT NULL DEFAULT 0, discount_percent REAL NOT NULL DEFAULT 0, expiry_date TEXT, batch_number TEXT, supplier_id INTEGER, reorder_level REAL NOT NULL DEFAULT 0, is_active INTEGER NOT NULL DEFAULT 1, image_path TEXT, offer_start TEXT, offer_end TEXT)''',
      '''CREATE TABLE customers (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, phone TEXT, address TEXT, note TEXT, debt REAL NOT NULL DEFAULT 0, created_at TEXT NOT NULL DEFAULT (datetime('now','localtime')))''',
      '''CREATE TABLE suppliers (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, phone TEXT, address TEXT, note TEXT)''',
      '''CREATE TABLE sales (id INTEGER PRIMARY KEY AUTOINCREMENT, invoice_number TEXT NOT NULL UNIQUE, customer_id INTEGER, customer_name TEXT, user_id INTEGER NOT NULL, username TEXT NOT NULL, total REAL NOT NULL DEFAULT 0, discount REAL NOT NULL DEFAULT 0, tax REAL NOT NULL DEFAULT 0, final_total REAL NOT NULL DEFAULT 0, payment_method TEXT NOT NULL, paid_amount REAL NOT NULL DEFAULT 0, status TEXT NOT NULL DEFAULT 'completed' CHECK(status IN ('completed','void')), created_at TEXT NOT NULL DEFAULT (datetime('now','localtime')))''',
      '''CREATE TABLE sale_items (id INTEGER PRIMARY KEY AUTOINCREMENT, sale_id INTEGER NOT NULL, product_id INTEGER, product_name TEXT NOT NULL, sale_unit TEXT NOT NULL, quantity REAL NOT NULL, units_equivalent REAL NOT NULL, unit_price REAL NOT NULL, total_price REAL NOT NULL, cost_price REAL NOT NULL DEFAULT 0, FOREIGN KEY(sale_id) REFERENCES sales(id) ON DELETE CASCADE)''',
      '''CREATE TABLE purchases (id INTEGER PRIMARY KEY AUTOINCREMENT, invoice_number TEXT NOT NULL UNIQUE, supplier_id INTEGER, supplier_name TEXT, user_id INTEGER NOT NULL, username TEXT NOT NULL, total REAL NOT NULL DEFAULT 0, paid_amount REAL NOT NULL DEFAULT 0, status TEXT NOT NULL DEFAULT 'unpaid' CHECK(status IN ('unpaid','partial','paid')), notes TEXT, created_at TEXT NOT NULL DEFAULT (datetime('now','localtime')))''',
      '''CREATE TABLE purchase_items (id INTEGER PRIMARY KEY AUTOINCREMENT, purchase_id INTEGER NOT NULL, product_id INTEGER, product_name TEXT NOT NULL, sale_unit TEXT NOT NULL, quantity REAL NOT NULL, units_equivalent REAL NOT NULL, unit_cost REAL NOT NULL, total_cost REAL NOT NULL, FOREIGN KEY(purchase_id) REFERENCES purchases(id) ON DELETE CASCADE)''',
      '''CREATE TABLE debts (id INTEGER PRIMARY KEY AUTOINCREMENT, customer_id INTEGER NOT NULL, customer_name TEXT NOT NULL, customer_phone TEXT, amount REAL NOT NULL, paid_amount REAL NOT NULL DEFAULT 0, description TEXT, due_date TEXT, status TEXT NOT NULL DEFAULT 'unpaid' CHECK(status IN ('unpaid','partial','paid')), created_at TEXT NOT NULL DEFAULT (datetime('now','localtime')))''',
      '''CREATE TABLE debt_payments (id INTEGER PRIMARY KEY AUTOINCREMENT, debt_id INTEGER NOT NULL, amount REAL NOT NULL, username TEXT NOT NULL, created_at TEXT NOT NULL DEFAULT (datetime('now','localtime')), FOREIGN KEY(debt_id) REFERENCES debts(id) ON DELETE CASCADE)''',
      '''CREATE TABLE returns (id INTEGER PRIMARY KEY AUTOINCREMENT, sale_id INTEGER NOT NULL, invoice_number TEXT NOT NULL, customer_id INTEGER, customer_name TEXT, username TEXT NOT NULL, total_refund REAL NOT NULL, reason TEXT, created_at TEXT NOT NULL DEFAULT (datetime('now','localtime')))''',
      '''CREATE TABLE return_items (id INTEGER PRIMARY KEY AUTOINCREMENT, return_id INTEGER NOT NULL, sale_item_id INTEGER, product_id INTEGER, product_name TEXT NOT NULL, sale_unit TEXT NOT NULL, quantity REAL NOT NULL, units_equivalent REAL NOT NULL, unit_price REAL NOT NULL, amount REAL NOT NULL, FOREIGN KEY(return_id) REFERENCES returns(id) ON DELETE CASCADE)''',
      '''CREATE TABLE stocktake (id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL, username TEXT NOT NULL, started_at TEXT NOT NULL DEFAULT (datetime('now','localtime')), finished_at TEXT, status TEXT NOT NULL DEFAULT 'open')''',
      '''CREATE TABLE stocktake_items (id INTEGER PRIMARY KEY AUTOINCREMENT, stocktake_id INTEGER NOT NULL, product_id INTEGER NOT NULL, product_name TEXT NOT NULL, system_qty REAL NOT NULL, counted_qty REAL NOT NULL DEFAULT 0, diff_qty REAL NOT NULL DEFAULT 0, cost_value REAL NOT NULL DEFAULT 0, FOREIGN KEY(stocktake_id) REFERENCES stocktake(id) ON DELETE CASCADE)''',
      '''CREATE TABLE audit_log (id INTEGER PRIMARY KEY AUTOINCREMENT, username TEXT NOT NULL, action TEXT NOT NULL, details TEXT, created_at TEXT NOT NULL DEFAULT (datetime('now','localtime')))''',
      'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT)',
      '''CREATE TABLE product_waitlist (id INTEGER PRIMARY KEY AUTOINCREMENT, customer_name TEXT NOT NULL, phone TEXT NOT NULL, product_id INTEGER NOT NULL, product_name TEXT NOT NULL, created_at TEXT NOT NULL DEFAULT (datetime('now','localtime')), notified_at TEXT)''',
      '''CREATE TABLE shifts (id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL, username TEXT NOT NULL, started_at TEXT NOT NULL DEFAULT (datetime('now','localtime')), ended_at TEXT, opening_cash REAL NOT NULL DEFAULT 0, closing_cash REAL NOT NULL DEFAULT 0, expected_cash REAL NOT NULL DEFAULT 0, diff REAL NOT NULL DEFAULT 0, notes TEXT)''',
      '''CREATE TABLE custom_types (id INTEGER PRIMARY KEY AUTOINCREMENT, kind TEXT NOT NULL CHECK(kind IN ('product_type','category')), name TEXT NOT NULL, UNIQUE(kind, name))''',
      'CREATE INDEX idx_products_name ON products(name)',
      'CREATE INDEX idx_products_barcode ON products(barcode)',
      'CREATE INDEX idx_sales_created ON sales(created_at)',
      'CREATE INDEX idx_sales_invoice ON sales(invoice_number)',
      'CREATE INDEX idx_sale_items_sale ON sale_items(sale_id)',
      'CREATE INDEX idx_purchases_created ON purchases(created_at)',
      'CREATE INDEX idx_debts_customer ON debts(customer_id)',
      'CREATE INDEX idx_audit_created ON audit_log(created_at)',
    ];
    await db.transaction((txn) async {
      for (final statement in statements) await txn.execute(statement);
      final random = Random.secure();
      final salt =
          base64.encode(List<int>.generate(16, (_) => random.nextInt(256)));
      await txn.insert('users', {
        'username': 'admin',
        'password_hash': pbkdf2('admin123', salt),
        'salt': salt,
        'full_name': 'مدير النظام',
        'role': 'admin',
        'is_active': 1
      });
      final defaults = <String, String>{
        'shop_name': 'مزرعتي بلس',
        'shop_phone': '',
        'shop_address': '',
        'shop_logo': '',
        'registration_number': '',
        'currency': 'ريال يمني',
        'tax_percent': '0',
        'discount_approval_percent': '20',
        'notification_days': '90',
        'vip_discount_percent': '5',
        'theme_primary': '#2E7D32',
        'theme_secondary': '#1B5E20',
        'theme_success': '#43A047',
        'theme_danger': '#E74C3C',
        'theme_mode': 'light',
        'trial_started_at': '',
        'trial_started_username': '',
        'activated_at': '',
        'expires_at': '',
        'activation_code_hash': '',
        'last_seen_at': '',
        'device_fingerprint_hash': '',
      };
      for (final entry in defaults.entries)
        await txn.insert('settings', {'key': entry.key, 'value': entry.value});
      for (final type in ['بذور', 'شتلات', 'أسمدة', 'مبيدات', 'أدوات', 'أعلاف'])
        await txn
            .insert('custom_types', {'kind': 'product_type', 'name': type});
      for (final category in [
        'خضروات',
        'فواكه',
        'حبوب',
        'مستلزمات ري',
        'مستلزمات عامة'
      ])
        await txn
            .insert('custom_types', {'kind': 'category', 'name': category});
    });
  }

  Future<void> migrate(Database db) async {
    final additions = <String, Map<String, String>>{
      'users': {'salt': "TEXT NOT NULL DEFAULT ''", 'last_seen_at': 'TEXT'},
      'products': {
        'unit_custom': 'TEXT',
        'carton_units': 'REAL NOT NULL DEFAULT 1',
        'units_per_pack': 'REAL NOT NULL DEFAULT 1',
        'offer_start': 'TEXT',
        'offer_end': 'TEXT'
      },
      'sales': {
        'paid_amount': 'REAL NOT NULL DEFAULT 0',
        'tax': 'REAL NOT NULL DEFAULT 0'
      },
      'sale_items': {'cost_price': 'REAL NOT NULL DEFAULT 0'},
      'returns': {'total_refund': 'REAL NOT NULL DEFAULT 0'},
      'stocktake': {'finished_at': 'TEXT'},
      'shifts': {'notes': 'TEXT'},
    };
    await db.transaction((txn) async {
      for (final table in additions.entries) {
        final columns = await txn.rawQuery('PRAGMA table_info(${table.key})');
        final names =
            columns.map((column) => column['name'].toString()).toSet();
        for (final column in table.value.entries) {
          if (!names.contains(column.key)) {
            try {
              await txn.execute(
                  'ALTER TABLE ${table.key} ADD COLUMN ${column.key} ${column.value}');
            } catch (_) {}
          }
        }
      }
    });
  }

  Future<List<Map<String, dynamic>>> query(String sql,
      [List<Object?> args = const []]) async {
    final rows = await (await database).rawQuery(sql, args);
    return rows.map((row) => Map<String, dynamic>.from(row)).toList();
  }

  Future<List<Map<String, dynamic>>> rawQuery(String sql,
          [List<Object?> args = const []]) =>
      query(sql, args);
  Future<Map<String, dynamic>?> queryOne(String sql,
      [List<Object?> args = const []]) async {
    final rows = await query(sql, args);
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> insert(String table, Map<String, Object?> values,
      {DatabaseExecutor? executor}) async {
    final db = executor ?? await database;
    return db.insert(table, values);
  }

  Future<int> update(String table, Map<String, Object?> values, String where,
      [List<Object?> args = const []]) async {
    final db = await database;
    return db.update(table, values, where: where, whereArgs: args);
  }

  Future<int> delete(String table, String where,
      [List<Object?> args = const []]) async {
    final db = await database;
    return db.delete(table, where: where, whereArgs: args);
  }

  Future<T> transaction<T>(Future<T> Function(Transaction txn) action) async {
    final db = await database;
    return db.transaction(action);
  }

  Future<String> getSetting(String key, [String fallback = '']) async {
    final row = await queryOne('SELECT value FROM settings WHERE key=?', [key]);
    return row?['value']?.toString() ?? fallback;
  }

  Future<void> setSetting(String key, Object? value,
      {DatabaseExecutor? executor}) async {
    final db = executor ?? await database;
    await db.rawInsert(
        'INSERT INTO settings(key,value) VALUES(?,?) ON CONFLICT(key) DO UPDATE SET value=excluded.value',
        [key, value?.toString() ?? '']);
  }

  Future<void> audit(String username, String action, String details,
      {DatabaseExecutor? executor}) async {
    final db = executor ?? await database;
    await db.insert('audit_log',
        {'username': username, 'action': action, 'details': details});
  }

  Future<Map<String, List<Map<String, dynamic>>>> exportAll() async {
    const tables = [
      'users',
      'products',
      'customers',
      'suppliers',
      'sales',
      'sale_items',
      'purchases',
      'purchase_items',
      'debts',
      'debt_payments',
      'returns',
      'return_items',
      'stocktake',
      'stocktake_items',
      'audit_log',
      'settings',
      'product_waitlist',
      'shifts',
      'custom_types'
    ];
    final result = <String, List<Map<String, dynamic>>>{};
    for (final table in tables)
      result[table] = await query('SELECT * FROM $table');
    return result;
  }

  Future<void> restoreAll(Map<String, dynamic> data) async {
    const tables = [
      'return_items',
      'returns',
      'sale_items',
      'sales',
      'purchase_items',
      'purchases',
      'debt_payments',
      'debts',
      'stocktake_items',
      'stocktake',
      'product_waitlist',
      'shifts',
      'audit_log',
      'custom_types',
      'products',
      'customers',
      'suppliers',
      'users',
      'settings'
    ];
    await transaction((txn) async {
      for (final table in tables) await txn.delete(table);
      for (final table in tables.reversed) {
        final rows = data[table];
        if (rows is! List) continue;
        for (final row in rows)
          if (row is Map)
            await txn.insert(
                table,
                row
                    .map((key, value) => MapEntry(key.toString(), value))
                    .cast<String, Object?>());
      }
    });
  }

  static String newSalt() {
    final random = Random.secure();
    return base64.encode(List<int>.generate(16, (_) => random.nextInt(256)));
  }
}
