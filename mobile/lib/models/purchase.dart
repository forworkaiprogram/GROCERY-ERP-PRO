import '../core/utils.dart';

class PurchaseItem {
  final int productId;
  final String productName, saleUnit;
  final double quantity, unitsEquivalent, unitCost, totalCost;
  const PurchaseItem(
      {this.productId = 0,
      this.productName = '',
      this.saleUnit = '',
      this.quantity = 0,
      this.unitsEquivalent = 0,
      this.unitCost = 0,
      this.totalCost = 0});
  factory PurchaseItem.fromMap(Map<String, dynamic> m) => PurchaseItem(
      productId: integer(m['product_id']),
      productName: m['product_name']?.toString() ?? '',
      saleUnit: m['sale_unit']?.toString() ?? '',
      quantity: number(m['quantity']),
      unitsEquivalent: number(m['units_equivalent']),
      unitCost: number(m['unit_cost']),
      totalCost: number(m['total_cost']));
  Map<String, Object?> toMap(int purchaseId) => {
        'purchase_id': purchaseId,
        'product_id': productId,
        'product_name': productName,
        'sale_unit': saleUnit,
        'quantity': quantity,
        'units_equivalent': unitsEquivalent,
        'unit_cost': unitCost,
        'total_cost': totalCost
      };
}

class Purchase {
  final int id, userId;
  final int? supplierId;
  final String invoiceNumber, supplierName, username, status, notes, createdAt;
  final double total, paidAmount;
  final List<PurchaseItem> items;
  const Purchase(
      {this.id = 0,
      this.invoiceNumber = '',
      this.supplierId,
      this.supplierName = '',
      this.userId = 0,
      this.username = '',
      this.total = 0,
      this.paidAmount = 0,
      this.status = 'unpaid',
      this.notes = '',
      this.createdAt = '',
      this.items = const []});
  factory Purchase.fromMap(Map<String, dynamic> m,
          [List<PurchaseItem> items = const []]) =>
      Purchase(
          id: integer(m['id']),
          invoiceNumber: m['invoice_number']?.toString() ?? '',
          supplierId:
              m['supplier_id'] == null ? null : integer(m['supplier_id']),
          supplierName: m['supplier_name']?.toString() ?? '',
          userId: integer(m['user_id']),
          username: m['username']?.toString() ?? '',
          total: number(m['total']),
          paidAmount: number(m['paid_amount']),
          status: m['status']?.toString() ?? 'unpaid',
          notes: m['notes']?.toString() ?? '',
          createdAt: m['created_at']?.toString() ?? '',
          items: items);
  double get remaining =>
      (total - paidAmount).clamp(0, double.infinity).toDouble();
}
