import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import '../core/utils.dart';
import '../models/sale.dart';

class PrintService {
  static const channel = MethodChannel('mazraati_plus/printer');
  Future<List<String>> pairedDevices() async {
    try {
      final result = await channel.invokeMethod<List<Object?>>('pairedDevices');
      return result?.map((device) => device.toString()).toList() ?? <String>[];
    } on PlatformException {
      return <String>[];
    }
  }

  Future<void> printReceipt(Sale sale, Map<String, String> shop,
      {String? address}) async {
    final bytes = receiptBytes(sale, shop);
    final printer = address ?? (await pairedDevices()).firstOrNull;
    if (printer == null) throw StateError('لا توجد طابعة بلوتوث مقترنة');
    try {
      await channel
          .invokeMethod<void>('print', {'address': printer, 'bytes': bytes});
    } on PlatformException catch (error) {
      throw StateError(error.message ?? 'تعذر الطباعة الحرارية');
    }
  }

  Uint8List receiptBytes(Sale sale, Map<String, String> shop) {
    final buffer = StringBuffer();
    buffer.writeln(shop['shop_name'] ?? 'مزرعتي بلس');
    buffer.writeln(shop['shop_phone'] ?? '');
    buffer.writeln(shop['shop_address'] ?? '');
    buffer.writeln('----------------------------------------');
    buffer.writeln('فاتورة: ${sale.invoiceNumber}');
    buffer.writeln(
        'العميل: ${sale.customerName.isEmpty ? 'عميل نقدي' : sale.customerName}');
    buffer.writeln('الكاشير: ${sale.username}');
    buffer.writeln('----------------------------------------');
    for (final item in sale.items) {
      buffer.writeln('${item.productName}');
      buffer.writeln(
          '${item.quantity} ${item.saleUnit} × ${money(item.unitPrice)} = ${money(item.totalPrice)}');
    }
    buffer.writeln('----------------------------------------');
    buffer.writeln('الإجمالي: ${money(sale.total)}');
    buffer.writeln('الخصم: ${money(sale.discount)}');
    buffer.writeln('الضريبة: ${money(sale.tax)}');
    buffer.writeln('الإجمالي النهائي: ${money(sale.finalTotal)}');
    buffer.writeln('المدفوع: ${money(sale.paidAmount)}');
    buffer.writeln('الباقي: ${money(sale.remaining)}');
    buffer.writeln('طريقة الدفع: ${sale.paymentMethod}');
    buffer.writeln('----------------------------------------');
    buffer.writeln('محمد مبروك الدربي — 774194288');
    final bytes = <int>[27, 64, 27, 116, 1]
      ..addAll(utf8.encode(buffer.toString()))
      ..addAll([10, 10, 27, 100, 4]);
    return Uint8List.fromList(bytes);
  }
}
