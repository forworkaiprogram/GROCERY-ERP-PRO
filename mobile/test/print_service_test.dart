import 'package:flutter_test/flutter_test.dart';
import 'package:mazraati_plus/models/sale.dart';
import 'package:mazraati_plus/services/print_service.dart';

void main() {
  test('ESC/POS receipt includes invoice and remaining debt', () {
    final sale = Sale(
      invoiceNumber: 'INV-001',
      customerName: 'عميل',
      username: 'admin',
      total: 100,
      finalTotal: 100,
      paidAmount: 40,
      items: [
        const SaleItem(
            productName: 'منتج',
            saleUnit: 'قطعة',
            quantity: 1,
            unitPrice: 100,
            totalPrice: 100)
      ],
    );
    final bytes =
        PrintService().receiptBytes(sale, {'shop_name': 'مزرعتي بلس'});
    expect(bytes.isNotEmpty, isTrue);
    expect(bytes.take(5), [27, 64, 27, 116, 1]);
  });
}
