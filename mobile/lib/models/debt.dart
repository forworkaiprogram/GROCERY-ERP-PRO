import '../core/utils.dart';

class Debt {
  final int id, customerId;
  final String customerName,
      customerPhone,
      description,
      dueDate,
      status,
      createdAt;
  final double amount, paidAmount;
  const Debt(
      {this.id = 0,
      this.customerId = 0,
      this.customerName = '',
      this.customerPhone = '',
      this.amount = 0,
      this.paidAmount = 0,
      this.description = '',
      this.dueDate = '',
      this.status = 'unpaid',
      this.createdAt = ''});
  factory Debt.fromMap(Map<String, dynamic> m) => Debt(
      id: integer(m['id']),
      customerId: integer(m['customer_id']),
      customerName: m['customer_name']?.toString() ?? '',
      customerPhone: m['customer_phone']?.toString() ?? '',
      amount: number(m['amount']),
      paidAmount: number(m['paid_amount']),
      description: m['description']?.toString() ?? '',
      dueDate: m['due_date']?.toString() ?? '',
      status: m['status']?.toString() ?? 'unpaid',
      createdAt: m['created_at']?.toString() ?? '');
  double get remaining =>
      (amount - paidAmount).clamp(0, double.infinity).toDouble();
}
