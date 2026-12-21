import '../models/contacts.dart';
import 'database_service.dart';

class ContactService {
  ContactService(this.db);
  final DatabaseService db;
  Future<List<Customer>> customers(String term) async => (await db.query(
          'SELECT * FROM customers WHERE name LIKE ? OR phone LIKE ? ORDER BY name LIMIT 500',
          ['%${term.trim()}%', '%${term.trim()}%']))
      .map(Customer.fromMap)
      .toList();
  Future<Customer?> customer(int id) async {
    final row = await db.queryOne('SELECT * FROM customers WHERE id=?', [id]);
    return row == null ? null : Customer.fromMap(row);
  }

  Future<int> saveCustomer(Customer customer) async {
    if (customer.id == 0) return db.insert('customers', customer.toMap());
    await db.update('customers', customer.toMap(), 'id=?', [customer.id]);
    return customer.id;
  }

  Future<List<Supplier>> suppliers(String term) async => (await db.query(
          'SELECT * FROM suppliers WHERE name LIKE ? OR phone LIKE ? ORDER BY name LIMIT 500',
          ['%${term.trim()}%', '%${term.trim()}%']))
      .map(Supplier.fromMap)
      .toList();
  Future<int> saveSupplier(Supplier supplier) async {
    if (supplier.id == 0) return db.insert('suppliers', supplier.toMap());
    await db.update('suppliers', supplier.toMap(), 'id=?', [supplier.id]);
    return supplier.id;
  }

  Future<Map<String, dynamic>> customerStatement(int customerId) async {
    final customer = await this.customer(customerId);
    if (customer == null) throw StateError('العميل غير موجود');
    return {
      'customer': customer,
      'sales': await db.query(
          'SELECT * FROM sales WHERE customer_id=? ORDER BY created_at DESC',
          [customerId]),
      'debts': await db.query(
          'SELECT * FROM debts WHERE customer_id=? ORDER BY created_at DESC',
          [customerId]),
      'payments': await db.rawQuery(
          'SELECT p.* FROM debt_payments p JOIN debts d ON p.debt_id=d.id WHERE d.customer_id=? ORDER BY p.created_at DESC',
          [customerId])
    };
  }
}
