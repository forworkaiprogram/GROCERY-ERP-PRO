import '../core/utils.dart';
import '../models/debt.dart';
import '../models/user.dart';
import 'database_service.dart';

class DebtService {
  DebtService(this.db);
  final DatabaseService db;
  Future<List<Debt>> debts({String status = '', String term = ''}) async {
    final where = <String>[];
    final args = <Object?>[];
    if (status.isNotEmpty) {
      where.add('status=?');
      args.add(status);
    }
    if (term.trim().isNotEmpty) {
      where.add('(customer_name LIKE ? OR customer_phone LIKE ?)');
      args.addAll(['%${term.trim()}%', '%${term.trim()}%']);
    }
    final rows = await db.query(
        'SELECT * FROM debts ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'} ORDER BY id DESC LIMIT 1000',
        args);
    return rows.map(Debt.fromMap).toList();
  }

  Future<Debt?> debt(int id) async {
    final row = await db.queryOne('SELECT * FROM debts WHERE id=?', [id]);
    return row == null ? null : Debt.fromMap(row);
  }

  Future<void> pay(int debtId, double amount, AppUser user) async {
    if (amount <= 0) throw StateError('المبلغ غير صحيح');
    await db.transaction((txn) async {
      final rows =
          await txn.rawQuery('SELECT * FROM debts WHERE id=?', [debtId]);
      if (rows.isEmpty) throw StateError('الدين غير موجود');
      final debt = Debt.fromMap(Map<String, dynamic>.from(rows.first));
      if (amount > debt.remaining + 0.001)
        throw StateError('الدفع يزيد عن المتبقي');
      final paid = debt.paidAmount + amount;
      await txn.update(
          'debts',
          {
            'paid_amount': paid,
            'status': paid >= debt.amount ? 'paid' : 'partial'
          },
          where: 'id=?',
          whereArgs: [debtId]);
      await txn.insert('debt_payments',
          {'debt_id': debtId, 'amount': amount, 'username': user.username});
      await txn.rawUpdate('UPDATE customers SET debt=MAX(0,debt-?) WHERE id=?',
          [amount, debt.customerId]);
      await db.audit(user.username, 'دفع دين', '${debt.customerName}: $amount',
          executor: txn);
    });
  }

  Future<List<Map<String, dynamic>>> payments(int debtId) => db.query(
      'SELECT * FROM debt_payments WHERE debt_id=? ORDER BY id DESC', [debtId]);
  Future<String> statementText(int customerId) async {
    final customer =
        await db.queryOne('SELECT * FROM customers WHERE id=?', [customerId]);
    if (customer == null) return '';
    final debts = await db.query(
        'SELECT * FROM debts WHERE customer_id=? ORDER BY created_at',
        [customerId]);
    final buffer = StringBuffer('كشف حساب ${customer['name']}\n');
    buffer.writeln('الهاتف: ${customer['phone'] ?? ''}');
    buffer.writeln('إجمالي الديون: ${money(customer['debt'])}');
    for (final debt in debts)
      buffer.writeln(
          '${debt['description']} — المبلغ ${money(debt['amount'])} — المدفوع ${money(debt['paid_amount'])} — المتبقي ${money(number(debt['amount']) - number(debt['paid_amount']))}');
    return buffer.toString();
  }
}
