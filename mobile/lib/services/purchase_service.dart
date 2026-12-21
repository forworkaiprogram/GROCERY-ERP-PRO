import '../core/utils.dart';
import '../models/product.dart';
import '../models/purchase.dart';
import '../models/user.dart';
import 'database_service.dart';
import 'product_service.dart';

class PurchaseService {
  PurchaseService(this.db, this.products);
  final DatabaseService db;
  final ProductService products;
  Future<String> nextInvoiceNumber() async {
    final row = await db.queryOne('SELECT COUNT(*) AS count FROM purchases');
    return 'PUR-${DateTime.now().year}${(row?['count'] as int? ?? 0) + 1}';
  }

  Future<Purchase> savePurchase(
      {required Purchase original,
      required int? supplierId,
      required String supplierName,
      required List<PurchaseItem> items,
      required double paidAmount,
      required String notes,
      required AppUser user}) async {
    if (items.isEmpty) throw StateError('أضف صنفًا واحدًا على الأقل');
    if (items.any((item) => item.quantity <= 0 || item.unitsEquivalent <= 0))
      throw StateError('كمية غير صحيحة');
    final total = items.fold<double>(0, (sum, item) => sum + item.totalCost);
    final paid = paidAmount.clamp(0, total).toDouble();
    final status = paid >= total
        ? 'paid'
        : paid > 0
            ? 'partial'
            : 'unpaid';
    final invoiceNumber =
        original.id == 0 ? await nextInvoiceNumber() : original.invoiceNumber;
    return db.transaction((txn) async {
      final deltas = <int, double>{};
      if (original.id != 0) {
        final oldItems = await txn.rawQuery(
            'SELECT * FROM purchase_items WHERE purchase_id=?', [original.id]);
        for (final item in oldItems) {
          final id = integer(item['product_id']);
          deltas[id] = (deltas[id] ?? 0) - number(item['units_equivalent']);
        }
        await txn.delete('purchase_items',
            where: 'purchase_id=?', whereArgs: [original.id]);
      }
      for (final item in items)
        deltas[item.productId] =
            (deltas[item.productId] ?? 0) + item.unitsEquivalent;
      for (final entry in deltas.entries)
        if (entry.value != 0)
          await products.adjustStock(txn, entry.key, entry.value);
      final purchaseId = original.id == 0
          ? await txn.insert('purchases', {
              'invoice_number': invoiceNumber,
              'supplier_id': supplierId,
              'supplier_name': supplierName,
              'user_id': user.id,
              'username': user.username,
              'total': total,
              'paid_amount': paid,
              'status': status,
              'notes': notes
            })
          : original.id;
      if (original.id != 0)
        await txn.update(
            'purchases',
            {
              'supplier_id': supplierId,
              'supplier_name': supplierName,
              'total': total,
              'paid_amount': paid,
              'status': status,
              'notes': notes
            },
            where: 'id=?',
            whereArgs: [original.id]);
      for (final item in items) {
        await txn.insert('purchase_items', item.toMap(purchaseId));
        final productRows = await txn
            .rawQuery('SELECT * FROM products WHERE id=?', [item.productId]);
        if (productRows.isNotEmpty) {
          final product =
              Product.fromMap(Map<String, dynamic>.from(productRows.first));
          final packageCost = item.unitCost *
              product.packageBaseUnits /
              product.unitFactor(item.saleUnit);
          await txn.update('products', {'purchase_price': packageCost},
              where: 'id=?', whereArgs: [item.productId]);
        }
        await txn.update('product_waitlist',
            {'notified_at': DateTime.now().toIso8601String()},
            where: 'product_id=? AND notified_at IS NULL',
            whereArgs: [item.productId]);
      }
      await db.audit(user.username, original.id == 0 ? 'توريد' : 'تعديل توريد',
          invoiceNumber,
          executor: txn);
      return Purchase(
          id: purchaseId,
          invoiceNumber: invoiceNumber,
          supplierId: supplierId,
          supplierName: supplierName,
          userId: user.id,
          username: user.username,
          total: total,
          paidAmount: paid,
          status: status,
          notes: notes,
          items: items);
    });
  }

  Future<List<Purchase>> purchases({String term = ''}) async {
    final rows = await db.query(
        'SELECT * FROM purchases WHERE invoice_number LIKE ? OR supplier_name LIKE ? ORDER BY id DESC LIMIT 1000',
        ['%${term.trim()}%', '%${term.trim()}%']);
    return Future.wait(rows.map((row) async {
      final items = await db.query(
          'SELECT * FROM purchase_items WHERE purchase_id=?', [row['id']]);
      return Purchase.fromMap(row, items.map(PurchaseItem.fromMap).toList());
    }));
  }

  Future<Purchase?> purchase(int id) async {
    final row = await db.queryOne('SELECT * FROM purchases WHERE id=?', [id]);
    if (row == null) return null;
    final items = await db
        .query('SELECT * FROM purchase_items WHERE purchase_id=?', [id]);
    return Purchase.fromMap(row, items.map(PurchaseItem.fromMap).toList());
  }

  Future<void> paySupplier(int purchaseId, double amount, AppUser user) async {
    if (amount <= 0) throw StateError('المبلغ غير صحيح');
    await db.transaction((txn) async {
      final rows = await txn
          .rawQuery('SELECT * FROM purchases WHERE id=?', [purchaseId]);
      if (rows.isEmpty) throw StateError('فاتورة التوريد غير موجودة');
      final purchase = Purchase.fromMap(Map<String, dynamic>.from(rows.first));
      if (amount > purchase.remaining + 0.001)
        throw StateError('الدفع يزيد عن المتبقي');
      final paid = purchase.paidAmount + amount;
      await txn.update(
          'purchases',
          {
            'paid_amount': paid,
            'status': paid >= purchase.total ? 'paid' : 'partial'
          },
          where: 'id=?',
          whereArgs: [purchaseId]);
      await db.audit(
          user.username, 'سداد مورد', '${purchase.invoiceNumber}: $amount',
          executor: txn);
    });
  }
}
