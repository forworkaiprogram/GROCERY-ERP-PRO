import '../core/utils.dart';
import '../models/sale.dart';
import '../models/user.dart';
import 'database_service.dart';
import 'product_service.dart';

class ReturnService {
  ReturnService(this.db, this.products);
  final DatabaseService db;
  final ProductService products;
  Future<void> createReturn(
      {required Sale sale,
      required List<SaleItem> returnedItems,
      required String reason,
      required AppUser user}) async {
    if (returnedItems.isEmpty) throw StateError('اختر بندًا واحدًا على الأقل');
    if (reason.trim().isEmpty) throw StateError('أدخل سبب المرتجع');
    await db.transaction((txn) async {
      var refund = 0.0;
      for (final item in returnedItems) {
        final original =
            sale.items.firstWhere((element) => element.id == item.id);
        if (item.quantity <= 0 || item.quantity > original.quantity)
          throw StateError(
              'كمية المرتجع غير صحيحة للصنف ${original.productName}');
        refund += item.totalPrice;
        await products.adjustStock(
            txn, original.productId, item.unitsEquivalent);
      }
      final returnId = await txn.insert('returns', {
        'sale_id': sale.id,
        'invoice_number': sale.invoiceNumber,
        'customer_id': sale.customerId,
        'customer_name': sale.customerName,
        'username': user.username,
        'total_refund': refund,
        'reason': reason.trim()
      });
      for (final item in returnedItems)
        await txn.insert('return_items', {
          'return_id': returnId,
          'sale_item_id': item.id,
          'product_id': item.productId,
          'product_name': item.productName,
          'sale_unit': item.saleUnit,
          'quantity': item.quantity,
          'units_equivalent': item.unitsEquivalent,
          'unit_price': item.unitPrice,
          'amount': item.totalPrice
        });
      if (sale.remaining > 0 && sale.customerId != null) {
        final ratio = refund / (sale.finalTotal == 0 ? 1 : sale.finalTotal);
        final debtRows = await txn.rawQuery(
            'SELECT * FROM debts WHERE customer_id=? AND description LIKE ?',
            [sale.customerId, '%${sale.invoiceNumber}%']);
        for (final debt in debtRows) {
          final reduction =
              (number(debt['amount']) - number(debt['paid_amount'])) * ratio;
          final newPaid = number(debt['paid_amount']) + reduction;
          await txn.update(
              'debts',
              {
                'paid_amount': newPaid,
                'status': newPaid >= number(debt['amount']) ? 'paid' : 'partial'
              },
              where: 'id=?',
              whereArgs: [debt['id']]);
          await txn.rawUpdate(
              'UPDATE customers SET debt=MAX(0,debt-?) WHERE id=?',
              [reduction, sale.customerId]);
        }
      }
      await db.audit(user.username, 'مرتجع', '${sale.invoiceNumber}: $refund',
          executor: txn);
    });
  }

  Future<List<Map<String, dynamic>>> returns() =>
      db.query('SELECT * FROM returns ORDER BY id DESC LIMIT 1000');
}
