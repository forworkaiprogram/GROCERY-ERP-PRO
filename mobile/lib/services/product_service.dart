import 'package:sqflite/sqflite.dart';
import '../models/product.dart';
import 'database_service.dart';

class ProductService {
  ProductService(this.db);
  final DatabaseService db;
  Future<List<Product>> search(String term,
      {bool includeInactive = false,
      bool lowStock = false,
      bool nearExpiry = false}) async {
    final where = <String>[];
    final args = <Object?>[];
    if (!includeInactive) where.add('is_active=1');
    if (term.trim().isNotEmpty) {
      where.add('(name LIKE ? OR code LIKE ? OR barcode LIKE ?)');
      final like = '%${term.trim()}%';
      args.addAll([like, like, like]);
    }
    if (lowStock) where.add('total_units<=reorder_level');
    if (nearExpiry)
      where.add(
          "expiry_date IS NOT NULL AND expiry_date!='' AND date(expiry_date) BETWEEN date('now') AND date('now','+90 days')");
    final rows = await db.query(
        'SELECT * FROM products ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'} ORDER BY name LIMIT 1000',
        args);
    return rows.map(Product.fromMap).toList();
  }

  Future<Product?> byId(int id) async {
    final row = await db.queryOne('SELECT * FROM products WHERE id=?', [id]);
    return row == null ? null : Product.fromMap(row);
  }

  Future<Product?> byBarcode(String barcode) async {
    final row = await db.queryOne(
        'SELECT * FROM products WHERE barcode=? AND is_active=1', [barcode]);
    return row == null ? null : Product.fromMap(row);
  }

  Future<String> nextCode() async {
    final row =
        await db.queryOne('SELECT COALESCE(MAX(id),0)+1 AS next FROM products');
    return 'PRD-${(row?['next'] as int? ?? 1).toString().padLeft(4, '0')}';
  }

  Future<int> saveProduct(Product product, {String? originalCode}) async {
    final values = product.toMap();
    values['total_units'] = product.calculatedTotalUnits;
    if (product.id == 0) {
      values['code'] = originalCode == null || originalCode.isEmpty
          ? await nextCode()
          : originalCode;
      return db.insert('products', values);
    }
    await db.update('products', values, 'id=?', [product.id]);
    return product.id;
  }

  Future<void> setActive(int id, bool active) =>
      db.update('products', {'is_active': active ? 1 : 0}, 'id=?', [id]);
  Future<void> deleteProduct(int id) async {
    final movement = await db.queryOne(
        'SELECT (SELECT COUNT(*) FROM sale_items WHERE product_id=?) + (SELECT COUNT(*) FROM purchase_items WHERE product_id=?) AS count',
        [id, id]);
    if ((movement?['count'] as int? ?? 0) > 0)
      throw StateError('لا يمكن حذف صنف له حركة مالية');
    await db.delete('products', 'id=?', [id]);
  }

  Future<void> adjustStock(
      DatabaseExecutor executor, int productId, num unitsDelta) async {
    final rows = await executor
        .rawQuery('SELECT * FROM products WHERE id=?', [productId]);
    if (rows.isEmpty) throw StateError('الصنف غير موجود');
    final product = Product.fromMap(Map<String, dynamic>.from(rows.first));
    final total = product.totalUnits + unitsDelta;
    if (total < 0) throw StateError('المخزون غير كافٍ للصنف ${product.name}');
    final normalized = product.withTotalUnits(total);
    await executor.update(
        'products',
        {
          'packages_count': normalized.packagesCount,
          'loose_packages': normalized.loosePackages,
          'loose_units': normalized.looseUnits,
          'total_units': total
        },
        where: 'id=?',
        whereArgs: [productId]);
  }

  Future<List<String>> customTypes(String kind) async => (await db.query(
          'SELECT name FROM custom_types WHERE kind=? ORDER BY name', [kind]))
      .map((row) => row['name'].toString())
      .toList();
  Future<void> saveCustomType(String kind, String name) =>
      db.insert('custom_types', {'kind': kind, 'name': name.trim()});
  Future<void> deleteCustomType(int id) =>
      db.delete('custom_types', 'id=?', [id]);
}
