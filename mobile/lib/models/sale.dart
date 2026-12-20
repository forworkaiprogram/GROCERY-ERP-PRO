import '../core/utils.dart';

class SaleItem {
  final int id, saleId, productId;
  final String productName, saleUnit;
  final double quantity, unitsEquivalent, unitPrice, totalPrice, costPrice;
  const SaleItem(
      {this.id = 0,
      this.saleId = 0,
      this.productId = 0,
      this.productName = '',
      this.saleUnit = '',
      this.quantity = 0,
      this.unitsEquivalent = 0,
      this.unitPrice = 0,
      this.totalPrice = 0,
      this.costPrice = 0});
  factory SaleItem.fromMap(Map<String, dynamic> m) => SaleItem(
      id: integer(m['id']),
      saleId: integer(m['sale_id']),
      productId: integer(m['product_id']),
      productName: m['product_name']?.toString() ?? '',
      saleUnit: m['sale_unit']?.toString() ?? '',
      quantity: number(m['quantity']),
      unitsEquivalent: number(m['units_equivalent']),
      unitPrice: number(m['unit_price']),
      totalPrice: number(m['total_price']),
      costPrice: number(m['cost_price']));
  Map<String, Object?> toMap() => {
        'sale_id': saleId,
        'product_id': productId,
        'product_name': productName,
        'sale_unit': saleUnit,
        'quantity': quantity,
        'units_equivalent': unitsEquivalent,
        'unit_price': unitPrice,
        'total_price': totalPrice,
        'cost_price': costPrice
      };
  SaleItem copyWith({double? quantity}) {
    final q = quantity ?? this.quantity;
    final units = this.quantity == 0
        ? 0.0
        : (q / this.quantity * unitsEquivalent).toDouble();
    return SaleItem(
        id: id,
        saleId: saleId,
        productId: productId,
        productName: productName,
        saleUnit: saleUnit,
        quantity: q,
        unitsEquivalent: units,
        unitPrice: unitPrice,
        totalPrice: q * unitPrice,
        costPrice: costPrice);
  }
}

class Sale {
  final int id, userId;
  final String invoiceNumber,
      customerName,
      username,
      paymentMethod,
      status,
      createdAt;
  final int? customerId;
  final double total, discount, tax, finalTotal, paidAmount;
  final List<SaleItem> items;
  const Sale(
      {this.id = 0,
      this.invoiceNumber = '',
      this.customerId,
      this.customerName = '',
      this.userId = 0,
      this.username = '',
      this.total = 0,
      this.discount = 0,
      this.tax = 0,
      this.finalTotal = 0,
      this.paymentMethod = 'نقدي',
      this.paidAmount = 0,
      this.status = 'completed',
      this.createdAt = '',
      this.items = const []});
  factory Sale.fromMap(Map<String, dynamic> m,
          [List<SaleItem> items = const []]) =>
      Sale(
          id: integer(m['id']),
          invoiceNumber: m['invoice_number']?.toString() ?? '',
          customerId:
              m['customer_id'] == null ? null : integer(m['customer_id']),
          customerName: m['customer_name']?.toString() ?? '',
          userId: integer(m['user_id']),
          username: m['username']?.toString() ?? '',
          total: number(m['total']),
          discount: number(m['discount']),
          tax: number(m['tax']),
          finalTotal: number(m['final_total']),
          paymentMethod: m['payment_method']?.toString() ?? 'نقدي',
          paidAmount: number(m['paid_amount']),
          status: m['status']?.toString() ?? 'completed',
          createdAt: m['created_at']?.toString() ?? '',
          items: items);
  double get remaining =>
      (finalTotal - paidAmount).clamp(0, double.infinity).toDouble();
}
