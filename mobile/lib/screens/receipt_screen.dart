import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/utils.dart';
import '../models/sale.dart';
import '../providers/app_provider.dart';
import '../widgets/common.dart';

class ReceiptScreen extends StatelessWidget {
  const ReceiptScreen({super.key, required this.sale});
  final Sale sale;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    return Scaffold(
      appBar: AppBar(
        title: Text('فاتورة ${sale.invoiceNumber}'),
        actions: [
          IconButton(
              icon: const Icon(Icons.print),
              onPressed: () => _print(context, provider)),
          IconButton(
              icon: const Icon(Icons.share),
              onPressed: () =>
                  provider.exports.shareText(_text(provider.shop))),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(provider.shop['shop_name'] ?? 'مزرعتي بلس',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall),
            Text(
                '${provider.shop['shop_phone']} ${provider.shop['shop_address']}',
                textAlign: TextAlign.center),
            const Divider(),
            Text('الفاتورة: ${sale.invoiceNumber}'),
            Center(
              child: BarcodeWidget(
                barcode: Barcode.code128(),
                data: sale.invoiceNumber,
                width: 240,
                height: 70,
              ),
            ),
            Text(
                'العميل: ${sale.customerName.isEmpty ? 'عميل نقدي' : sale.customerName}'),
            Text('الكاشير: ${sale.username}'),
            const Divider(),
            ...sale.items.map((item) => ListTile(
                title: Text(item.productName),
                subtitle: Text(
                    '${item.quantity} ${item.saleUnit} × ${money(item.unitPrice)}'),
                trailing: Text(money(item.totalPrice)))),
            const Divider(),
            Text('الإجمالي: ${money(sale.total)}'),
            Text('الخصم: ${money(sale.discount)}'),
            Text('الضريبة: ${money(sale.tax)}'),
            Text('الإجمالي النهائي: ${money(sale.finalTotal)}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            Text('المدفوع: ${money(sale.paidAmount)}'),
            Text('الباقي: ${money(sale.remaining)}'),
            Text('طريقة الدفع: ${sale.paymentMethod}'),
            const SizedBox(height: 16),
            AppButton(
                label: 'طباعة حرارية',
                icon: Icons.print,
                onPressed: () => _print(context, provider)),
            AppButton(
              label: 'مشاركة PDF',
              outlined: true,
              icon: Icons.picture_as_pdf_outlined,
              onPressed: () => provider.exports.sharePdf(
                'فاتورة ${sale.invoiceNumber}',
                ['الصنف', 'الكمية', 'السعر', 'الإجمالي'],
                sale.items
                    .map((item) => [
                          item.productName,
                          '${item.quantity} ${item.saleUnit}',
                          money(item.unitPrice),
                          money(item.totalPrice)
                        ])
                    .toList(),
                name: '${sale.invoiceNumber}.pdf',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _print(BuildContext context, AppProvider provider) async {
    try {
      await provider.printing.printReceipt(sale, provider.shop);
    } catch (error) {
      showMessage(context, error.toString(), error: true);
    }
  }

  String _text(Map<String, String> shop) {
    return '${shop['shop_name']}\nفاتورة ${sale.invoiceNumber}\n${sale.items.map((item) => '${item.productName}: ${money(item.totalPrice)}').join('\n')}\nالإجمالي: ${money(sale.finalTotal)}\nالباقي: ${money(sale.remaining)}';
  }
}
