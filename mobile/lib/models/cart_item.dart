import 'product.dart';

class CartItem {
  final Product product;
  final String unit;
  final double quantity, unitPrice, unitsEquivalent, totalPrice, costPrice;
  const CartItem(
      {required this.product,
      required this.unit,
      required this.quantity,
      required this.unitPrice,
      required this.unitsEquivalent,
      required this.totalPrice,
      required this.costPrice});
  factory CartItem.create(Product product, String unit, double quantity,
      {double? price}) {
    final unitPrice = price ?? product.priceFor(unit);
    final units = product.unitsFor(unit, quantity);
    final cost = product.purchasePrice /
        (product.packageBaseUnits == 0 ? 1 : product.packageBaseUnits) *
        units;
    return CartItem(
        product: product,
        unit: unit,
        quantity: quantity,
        unitPrice: unitPrice,
        unitsEquivalent: units,
        totalPrice: quantity * unitPrice,
        costPrice: cost);
  }
  CartItem copyWith({double? quantity, double? unitPrice}) =>
      CartItem.create(product, unit, quantity ?? this.quantity,
          price: unitPrice ?? this.unitPrice);
  String get mergeKey => '${product.id}|$unit|$unitPrice';
}
