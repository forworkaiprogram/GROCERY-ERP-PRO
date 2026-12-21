import 'dart:convert';
import '../core/utils.dart';

class Product {
  final int id;
  final String code, name, barcode, category, productType, description;
  final int packagesCount, loosePackages;
  final double looseUnits, totalUnits;
  final int unitsPerPackage, cartonUnits, unitsPerPack;
  final double weightPerUnit;
  final String baseUnit;
  final Map<String, double> unitCustom;
  final double purchasePrice,
      salePrice,
      offerPrice,
      discountPercent,
      reorderLevel;
  final String expiryDate, batchNumber, imagePath, offerStart, offerEnd;
  final int? supplierId;
  final bool isActive;

  const Product({
    this.id = 0,
    this.code = '',
    this.name = '',
    this.barcode = '',
    this.category = '',
    this.productType = '',
    this.description = '',
    this.packagesCount = 0,
    this.loosePackages = 0,
    this.looseUnits = 0,
    this.totalUnits = 0,
    this.unitsPerPackage = 1,
    this.weightPerUnit = 1,
    this.baseUnit = 'قطعة',
    this.cartonUnits = 1,
    this.unitsPerPack = 1,
    this.unitCustom = const {},
    this.purchasePrice = 0,
    this.salePrice = 0,
    this.offerPrice = 0,
    this.discountPercent = 0,
    this.reorderLevel = 0,
    this.expiryDate = '',
    this.batchNumber = '',
    this.imagePath = '',
    this.offerStart = '',
    this.offerEnd = '',
    this.supplierId,
    this.isActive = true,
  });

  factory Product.fromMap(Map<String, dynamic> m) => Product(
        id: integer(m['id']),
        code: m['code']?.toString() ?? '',
        name: m['name']?.toString() ?? '',
        barcode: m['barcode']?.toString() ?? '',
        category: m['category']?.toString() ?? '',
        productType: m['product_type']?.toString() ?? '',
        description: m['description']?.toString() ?? '',
        packagesCount: integer(m['packages_count']),
        loosePackages: integer(m['loose_packages']),
        looseUnits: number(m['loose_units']),
        totalUnits: number(m['total_units']),
        unitsPerPackage: _positiveInt(m['units_per_package']),
        weightPerUnit: number(m['weight_per_unit']) <= 0
            ? 1
            : number(m['weight_per_unit']),
        baseUnit: m['base_unit']?.toString() ?? 'قطعة',
        cartonUnits: _positiveInt(m['carton_units']),
        unitsPerPack: _positiveInt(m['units_per_pack']),
        unitCustom: _units(m['unit_custom']),
        purchasePrice: number(m['purchase_price']),
        salePrice: number(m['sale_price']),
        offerPrice: number(m['offer_price']),
        discountPercent: number(m['discount_percent']),
        reorderLevel: number(m['reorder_level']),
        expiryDate: m['expiry_date']?.toString() ?? '',
        batchNumber: m['batch_number']?.toString() ?? '',
        imagePath: m['image_path']?.toString() ?? '',
        offerStart: m['offer_start']?.toString() ?? '',
        offerEnd: m['offer_end']?.toString() ?? '',
        supplierId: m['supplier_id'] == null ? null : integer(m['supplier_id']),
        isActive: integer(m['is_active']) == 1,
      );

  static int _positiveInt(Object? value) =>
      integer(value).clamp(1, 1000000).toInt();
  static Map<String, double> _units(Object? value) {
    try {
      final decoded =
          value is String && value.isNotEmpty ? jsonDecode(value) : value;
      if (decoded is Map)
        return decoded
            .map((key, dynamic v) => MapEntry(key.toString(), number(v)));
    } catch (_) {}
    return {};
  }

  Map<String, Object?> toMap() => {
        'code': code,
        'name': name,
        'barcode': barcode,
        'category': category,
        'product_type': productType,
        'description': description,
        'packages_count': packagesCount,
        'loose_packages': loosePackages,
        'loose_units': looseUnits,
        'total_units': totalUnits,
        'units_per_package': unitsPerPackage,
        'weight_per_unit': weightPerUnit,
        'base_unit': baseUnit,
        'carton_units': cartonUnits,
        'units_per_pack': unitsPerPack,
        'unit_custom': unitCustom.isEmpty ? null : jsonEncode(unitCustom),
        'purchase_price': purchasePrice,
        'sale_price': salePrice,
        'offer_price': offerPrice,
        'discount_percent': discountPercent,
        'reorder_level': reorderLevel,
        'expiry_date': expiryDate,
        'batch_number': batchNumber,
        'supplier_id': supplierId,
        'is_active': isActive ? 1 : 0,
        'image_path': imagePath,
        'offer_start': offerStart,
        'offer_end': offerEnd,
      };

  double get packageBaseUnits => unitsPerPackage * weightPerUnit;
  double get cartonBaseUnits => cartonUnits * packageBaseUnits;
  double get calculatedTotalUnits =>
      packagesCount * cartonBaseUnits +
      loosePackages * packageBaseUnits +
      looseUnits;
  bool get isLowStock => totalUnits <= reorderLevel;
  bool get isWeighted => ['كيلوغرام', 'جرام', 'لتر', 'مللي'].contains(baseUnit);
  bool get isFertilizerOrPesticide =>
      productType.contains('سماد') || productType.contains('مبيد');
  bool get offerActive {
    if (offerPrice <= 0) return false;
    final now = DateTime.now();
    final start = DateTime.tryParse(offerStart);
    final end = DateTime.tryParse(offerEnd);
    if (start != null && now.isBefore(start)) return false;
    if (end != null &&
        now.isAfter(DateTime(end.year, end.month, end.day, 23, 59, 59)))
      return false;
    return true;
  }

  double get activePackagePrice => offerActive ? offerPrice : salePrice;

  double unitFactor(String unit) {
    if (unit == 'كرتون') return cartonBaseUnits;
    if (packageUnits.contains(unit)) return packageBaseUnits;
    if (unit == baseUnit) return 1;
    if (unit == 'كيلوغرام' && baseUnit == 'جرام') return 1000;
    if (unit == 'جرام' && baseUnit == 'كيلوغرام') return 0.001;
    if (unit == 'لتر' && baseUnit == 'مللي') return 1000;
    if (unit == 'مللي' && baseUnit == 'لتر') return 0.001;
    return unitCustom[unit] ?? 1;
  }

  double unitsFor(String unit, double quantity) => quantity * unitFactor(unit);
  double priceFor(String unit, {bool applyDiscount = true}) {
    late double price;
    if (unit == 'كرتون')
      price = activePackagePrice * cartonUnits;
    else if (packageUnits.contains(unit))
      price = activePackagePrice;
    else
      price =
          (packageBaseUnits == 0 ? 0 : activePackagePrice / packageBaseUnits) *
              unitFactor(unit);
    if (applyDiscount && discountPercent > 0)
      price *= (100 - discountPercent.clamp(0, 100)) / 100;
    return price;
  }

  List<String> availableUnits() {
    final units = <String>[
      baseUnit,
      ...packageUnits,
      'كرتون',
      ...unitCustom.keys
    ];
    if (isFertilizerOrPesticide)
      units.addAll(['كيلوغرام', 'جرام', 'لتر', 'مللي']);
    return units.toSet().toList();
  }

  Product withTotalUnits(num value) {
    final weighted = isWeighted;
    final total = weighted ? value.toDouble() : value.roundToDouble();
    final cartonSize = cartonBaseUnits;
    final packageSize = packageBaseUnits;
    final cartons = cartonSize <= 0 ? 0 : (total ~/ cartonSize).toInt();
    final afterCartons = total - cartons * cartonSize;
    final packages =
        packageSize <= 0 ? 0 : (afterCartons ~/ packageSize).toInt();
    final units =
        packageSize <= 0 ? total : afterCartons - packages * packageSize;
    return Product(
      id: id,
      code: code,
      name: name,
      barcode: barcode,
      category: category,
      productType: productType,
      description: description,
      packagesCount: cartons,
      loosePackages: packages,
      looseUnits: units,
      totalUnits: total,
      unitsPerPackage: unitsPerPackage,
      weightPerUnit: weightPerUnit,
      baseUnit: baseUnit,
      cartonUnits: cartonUnits,
      unitsPerPack: unitsPerPack,
      unitCustom: unitCustom,
      purchasePrice: purchasePrice,
      salePrice: salePrice,
      offerPrice: offerPrice,
      discountPercent: discountPercent,
      reorderLevel: reorderLevel,
      expiryDate: expiryDate,
      batchNumber: batchNumber,
      imagePath: imagePath,
      offerStart: offerStart,
      offerEnd: offerEnd,
      supplierId: supplierId,
      isActive: isActive,
    );
  }

  static const packageUnits = {'كيس', 'عبوة', 'شيكارة', 'علبة'};
  static const saleUnits = [
    'قطعة',
    'كيس',
    'عبوة',
    'كيلوغرام',
    'جرام',
    'لتر',
    'مللي',
    'متر',
    'شيكارة',
    'كرتون'
  ];
}
