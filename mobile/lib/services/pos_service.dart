import '../core/utils.dart';
import '../models/cart_item.dart';
import '../models/product.dart';
import '../models/sale.dart';
import '../models/user.dart';
import 'database_service.dart';
import 'product_service.dart';

class PosService {
  PosService(this.db, this.products);
  final DatabaseService db;
  final ProductService products;
  static const paymentMethods = [
    'نقدي',
    'آجل',
    'بطاقة',
    'محفظة إلكترونية',
    'تحويل بنكي'
  ];
  Future<String> nextInvoiceNumber({DateTime? date}) async {
    final day = dayKey(date ?? DateTime.now());
    final row = await db.queryOne(
        "SELECT COUNT(*) AS count FROM sales WHERE date(created_at)=date(?)",
        [day]);
    return 'INV-${day.replaceAll('-', '')}-${((row?['count'] as int? ?? 0) + 1).toString().padLeft(3, '0')}';
  }

  Future<Sale> checkout(
      {required List<CartItem> cart,
      required AppUser user,
      required int? customerId,
      required String customerName,
      required String customerPhone,
      required String paymentMethod,
      required double discount,
      required double taxPercent,
      required double paidAmount}) async {
    if (cart.isEmpty) throw StateError('السلة فارغة');
    if (!paymentMethods.contains(paymentMethod))
      throw StateError('طريقة الدفع غير صحيحة');
    if (cart.any((item) => item.quantity <= 0 || item.unitsEquivalent <= 0))
      throw StateError('كمية غير صحيحة');
    if (discount < 0 || paidAmount < 0 || taxPercent < 0 || taxPercent > 100)
      throw StateError('قيمة مالية غير صحيحة');
    final total = cart.fold<double>(0, (sum, item) => sum + item.totalPrice);
    final discountAmount = discount.clamp(0, total).toDouble();
    final approvalPercent =
        number(await db.getSetting('discount_approval_percent'));
    if (total > 0 &&
        discountAmount / total * 100 > approvalPercent &&
        user.role != 'admin' &&
        user.role != 'manager') throw StateError('يتطلب هذا الخصم موافقة مدير');
    final tax = (total - discountAmount) * taxPercent / 100;
    final finalTotal = total - discountAmount + tax;
    final paid = paidAmount.clamp(0, finalTotal).toDouble();
    final remaining = finalTotal - paid;
    if (remaining > 0.001 && customerId == null)
      throw StateError('اختر عميلًا لتسجيل الباقي كدين');
    final invoiceNumber = await nextInvoiceNumber();
    return db.transaction((txn) async {
      for (final item in cart) {
        final rows = await txn
            .rawQuery('SELECT * FROM products WHERE id=?', [item.product.id]);
        if (rows.isEmpty)
          throw StateError('الصنف ${item.product.name} غير موجود');
        final product = Product.fromMap(Map<String, dynamic>.from(rows.first));
        if (product.totalUnits + 0.0001 < item.unitsEquivalent)
          throw StateError('المخزون غير كافٍ للصنف ${item.product.name}');
        await products.adjustStock(txn, item.product.id, -item.unitsEquivalent);
      }
      final saleId = await txn.insert('sales', {
        'invoice_number': invoiceNumber,
        'customer_id': customerId,
        'customer_name': customerName,
        'user_id': user.id,
        'username': user.username,
        'total': total,
        'discount': discountAmount,
        'tax': tax,
        'final_total': finalTotal,
        'payment_method': paymentMethod,
        'paid_amount': paid,
        'status': 'completed'
      });
      final items = <SaleItem>[];
      for (final item in cart) {
        final itemId = await txn.insert('sale_items', {
          'sale_id': saleId,
          'product_id': item.product.id,
          'product_name': item.product.name,
          'sale_unit': item.unit,
          'quantity': item.quantity,
          'units_equivalent': item.unitsEquivalent,
          'unit_price': item.unitPrice,
          'total_price': item.totalPrice,
          'cost_price': item.costPrice
        });
        items.add(SaleItem(
            id: itemId,
            saleId: saleId,
            productId: item.product.id,
            productName: item.product.name,
            saleUnit: item.unit,
            quantity: item.quantity,
            unitsEquivalent: item.unitsEquivalent,
            unitPrice: item.unitPrice,
            totalPrice: item.totalPrice,
            costPrice: item.costPrice));
      }
      if (remaining > 0.001) {
        await txn.insert('debts', {
          'customer_id': customerId,
          'customer_name': customerName,
          'customer_phone': customerPhone,
          'amount': remaining,
          'paid_amount': 0,
          'description': 'فاتورة $invoiceNumber (الباقي)',
          'due_date':
              DateTime.now().add(const Duration(days: 30)).toIso8601String(),
          'status': 'unpaid'
        });
        await txn.rawUpdate('UPDATE customers SET debt=debt+? WHERE id=?',
            [remaining, customerId]);
      }
      await db.audit(
          user.username, 'بيع', 'فاتورة $invoiceNumber — الإجمالي $finalTotal',
          executor: txn);
      return Sale(
          id: saleId,
          invoiceNumber: invoiceNumber,
          customerId: customerId,
          customerName: customerName,
          userId: user.id,
          username: user.username,
          total: total,
          discount: discountAmount,
          tax: tax,
          finalTotal: finalTotal,
          paymentMethod: paymentMethod,
          paidAmount: paid,
          items: items);
    });
  }

  Future<List<Sale>> sales(
      {String term = '',
      String? from,
      String? to,
      bool includeVoid = true}) async {
    final where = <String>[];
    final args = <Object?>[];
    if (!includeVoid) where.add("status='completed'");
    if (term.trim().isNotEmpty) {
      where.add('(invoice_number LIKE ? OR customer_name LIKE ?)');
      args.addAll(['%${term.trim()}%', '%${term.trim()}%']);
    }
    if (from != null) {
      where.add('date(created_at)>=date(?)');
      args.add(from);
    }
    if (to != null) {
      where.add('date(created_at)<=date(?)');
      args.add(to);
    }
    final rows = await db.query(
        'SELECT * FROM sales ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'} ORDER BY id DESC LIMIT 1000',
        args);
    return Future.wait(rows.map((row) async {
      final items = await db
          .query('SELECT * FROM sale_items WHERE sale_id=?', [row['id']]);
      return Sale.fromMap(row, items.map(SaleItem.fromMap).toList());
    }));
  }

  Future<Sale?> sale(int id) async {
    final row = await db.queryOne('SELECT * FROM sales WHERE id=?', [id]);
    if (row == null) return null;
    final items =
        await db.query('SELECT * FROM sale_items WHERE sale_id=?', [id]);
    return Sale.fromMap(row, items.map(SaleItem.fromMap).toList());
  }

  Future<void> voidSale(int saleId, AppUser user,
      {required bool managerApproved}) async {
    if (!managerApproved || (user.role != 'admin' && user.role != 'manager'))
      throw StateError('إلغاء الفاتورة يتطلب موافقة مدير');
    await db.transaction((txn) async {
      final rows =
          await txn.rawQuery('SELECT * FROM sales WHERE id=?', [saleId]);
      if (rows.isEmpty) throw StateError('الفاتورة غير موجودة');
      final sale = Sale.fromMap(Map<String, dynamic>.from(rows.first));
      if (sale.status == 'void') throw StateError('الفاتورة ملغاة مسبقًا');
      final openShift = await txn.rawQuery(
          'SELECT id FROM shifts WHERE user_id=? AND ended_at IS NULL ORDER BY id DESC LIMIT 1',
          [user.id]);
      if (openShift.isEmpty) throw StateError('لا يمكن الإلغاء خارج الوردية');
      final items = await txn
          .rawQuery('SELECT * FROM sale_items WHERE sale_id=?', [saleId]);
      for (final item in items)
        await products.adjustStock(
            txn, integer(item['product_id']), number(item['units_equivalent']));
      await txn.update('sales', {'status': 'void'},
          where: 'id=?', whereArgs: [saleId]);
      final debts = await txn.rawQuery(
          'SELECT * FROM debts WHERE description LIKE ?',
          ['%${sale.invoiceNumber}%']);
      for (final debt in debts) {
        final remaining = number(debt['amount']) - number(debt['paid_amount']);
        if (remaining > 0 && sale.customerId != null) {
          await txn.rawUpdate(
              'UPDATE customers SET debt=MAX(0,debt-?) WHERE id=?',
              [remaining, sale.customerId]);
          await txn.delete('debts', where: 'id=?', whereArgs: [debt['id']]);
        }
      }
      await db.audit(user.username, 'إلغاء فاتورة', sale.invoiceNumber,
          executor: txn);
    });
  }

  Future<void> addToWaitlist(
          {required String customerName,
          required String phone,
          required int productId,
          required String productName}) =>
      db.insert('product_waitlist', {
        'customer_name': customerName,
        'phone': phone,
        'product_id': productId,
        'product_name': productName
      });
  Future<void> markNotified(int id) => db.update('product_waitlist',
      {'notified_at': DateTime.now().toIso8601String()}, 'id=?', [id]);
  Future<List<Map<String, dynamic>>> waitlist() => db.query(
      'SELECT * FROM product_waitlist WHERE notified_at IS NULL ORDER BY id DESC');
}
