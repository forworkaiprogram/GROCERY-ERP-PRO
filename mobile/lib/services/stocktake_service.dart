import '../core/utils.dart';
import '../models/user.dart';
import 'database_service.dart';
import 'product_service.dart';

class StocktakeService {
  StocktakeService(this.db, this.products);
  final DatabaseService db;
  final ProductService products;
  Future<int> start(AppUser user) async {
    final open = await db.queryOne(
        "SELECT id FROM stocktake WHERE status='open' ORDER BY id DESC LIMIT 1");
    if (open != null) return open['id'] as int;
    return db.transaction((txn) async {
      final id = await txn.insert('stocktake',
          {'user_id': user.id, 'username': user.username, 'status': 'open'});
      final productsRows =
          await txn.rawQuery('SELECT * FROM products WHERE is_active=1');
      for (final product in productsRows)
        await txn.insert('stocktake_items', {
          'stocktake_id': id,
          'product_id': product['id'],
          'product_name': product['name'],
          'system_qty': product['total_units'],
          'counted_qty': product['total_units'],
          'diff_qty': 0,
          'cost_value':
              number(product['total_units']) * number(product['purchase_price'])
        });
      return id;
    });
  }

  Future<List<Map<String, dynamic>>> items(int stocktakeId) => db.query(
      'SELECT * FROM stocktake_items WHERE stocktake_id=? ORDER BY id',
      [stocktakeId]);
  Future<void> count(int itemId, double counted) async {
    final row = await db.queryOne(
        'SELECT system_qty FROM stocktake_items WHERE id=?', [itemId]);
    await db.update(
        'stocktake_items',
        {
          'counted_qty': counted,
          'diff_qty': counted - number(row?['system_qty'])
        },
        'id=?',
        [itemId]);
  }

  Future<void> close(int stocktakeId, AppUser user) async {
    await db.transaction((txn) async {
      final session = await txn
          .rawQuery('SELECT * FROM stocktake WHERE id=?', [stocktakeId]);
      if (session.isEmpty) throw StateError('جلسة الجرد غير موجودة');
      final items = await txn.rawQuery(
          'SELECT * FROM stocktake_items WHERE stocktake_id=?', [stocktakeId]);
      for (final item in items) {
        final diff = number(item['counted_qty']) - number(item['system_qty']);
        if (diff != 0)
          await products.adjustStock(txn, integer(item['product_id']), diff);
      }
      await txn.update('stocktake',
          {'status': 'closed', 'finished_at': DateTime.now().toIso8601String()},
          where: 'id=?', whereArgs: [stocktakeId]);
      await db.audit(user.username, 'إغلاق جرد', 'الجلسة $stocktakeId',
          executor: txn);
    });
  }

  Future<List<Map<String, dynamic>>> sessions() =>
      db.query('SELECT * FROM stocktake ORDER BY id DESC');
}
