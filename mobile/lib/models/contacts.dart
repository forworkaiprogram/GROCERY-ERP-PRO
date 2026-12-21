import '../core/utils.dart';

class Customer {
  final int id;
  final String name, phone, address, note, createdAt;
  final double debt;
  const Customer(
      {this.id = 0,
      this.name = '',
      this.phone = '',
      this.address = '',
      this.note = '',
      this.debt = 0,
      this.createdAt = ''});
  factory Customer.fromMap(Map<String, dynamic> m) => Customer(
      id: integer(m['id']),
      name: m['name']?.toString() ?? '',
      phone: m['phone']?.toString() ?? '',
      address: m['address']?.toString() ?? '',
      note: m['note']?.toString() ?? '',
      debt: number(m['debt']),
      createdAt: m['created_at']?.toString() ?? '');
  Map<String, Object?> toMap() => {
        'name': name,
        'phone': phone,
        'address': address,
        'note': note,
        'debt': debt
      };
}

class Supplier {
  final int id;
  final String name, phone, address, note;
  const Supplier(
      {this.id = 0,
      this.name = '',
      this.phone = '',
      this.address = '',
      this.note = ''});
  factory Supplier.fromMap(Map<String, dynamic> m) => Supplier(
      id: integer(m['id']),
      name: m['name']?.toString() ?? '',
      phone: m['phone']?.toString() ?? '',
      address: m['address']?.toString() ?? '',
      note: m['note']?.toString() ?? '');
  Map<String, Object?> toMap() =>
      {'name': name, 'phone': phone, 'address': address, 'note': note};
}
