import 'package:flutter_test/flutter_test.dart';
import 'package:mazraati_plus/core/utils.dart';
import 'package:mazraati_plus/models/cart_item.dart';
import 'package:mazraati_plus/models/product.dart';

void main() {
  test('unit conversion and stock normalization', () {
    final product = Product(
      name: 'سماد',
      baseUnit: 'كيلوغرام',
      unitsPerPackage: 10,
      weightPerUnit: 2,
      cartonUnits: 4,
      packagesCount: 1,
      loosePackages: 1,
      looseUnits: 5,
      totalUnits: 55,
    );
    expect(product.packageBaseUnits, 20);
    expect(product.cartonBaseUnits, 80);
    expect(product.unitsFor('كرتون', 1), 80);
    expect(product.unitsFor('عبوة', 2), 40);
    expect(product.unitsFor('جرام', 1000), 1);
    expect(product.withTotalUnits(85).calculatedTotalUnits, 85);
  });

  test('cart totals and merging values', () {
    final product = Product(
        name: 'منتج', salePrice: 100, unitsPerPackage: 2, totalUnits: 20);
    final item = CartItem.create(product, 'عبوة', 2);
    expect(item.unitsEquivalent, 4);
    expect(item.totalPrice, 200);
    expect(item.copyWith(quantity: 3).totalPrice, 300);
  });

  test('phone and CSV normalization', () {
    expect(normalizePhone('0777123456'), '967777123456');
    expect(normalizePhone('+967 777 123 456'), '967777123456');
    expect(csvCell('a"b'), '"a""b"');
  });

  test('PBKDF2 is deterministic and salted', () {
    expect(pbkdf2('admin123', 'salt'), pbkdf2('admin123', 'salt'));
    expect(pbkdf2('admin123', 'salt') == pbkdf2('admin123', 'other'), isFalse);
  });
}
