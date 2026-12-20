import '../core/utils.dart';
import '../models/shift.dart';
import '../models/user.dart';
import 'database_service.dart';

class ShiftService {
  ShiftService(this.db);
  final DatabaseService db;
  Future<Shift?> openShift(int userId) async {
    final row = await db.queryOne(
        'SELECT * FROM shifts WHERE user_id=? AND ended_at IS NULL ORDER BY id DESC LIMIT 1',
        [userId]);
    return row == null ? null : Shift.fromMap(row);
  }

  Future<Shift> open(int userId, String username, double openingCash) async {
    if (await openShift(userId) != null) throw StateError('يوجد وردية مفتوحة');
    final id = await db.insert('shifts',
        {'user_id': userId, 'username': username, 'opening_cash': openingCash});
    return Shift(
        id: id,
        userId: userId,
        username: username,
        openingCash: openingCash,
        startedAt: DateTime.now().toIso8601String());
  }

  Future<Shift> close(
      int shiftId, double closingCash, String notes, AppUser user) async {
    final row = await db.queryOne('SELECT * FROM shifts WHERE id=?', [shiftId]);
    if (row == null) throw StateError('الوردية غير موجودة');
    final shift = Shift.fromMap(row);
    if (shift.userId != user.id)
      throw StateError('لا يمكنك إغلاق وردية مستخدم آخر');
    final start = dayKey(DateTime.tryParse(shift.startedAt) ?? DateTime.now());
    final cashSales = await db.queryOne(
        "SELECT COALESCE(SUM(paid_amount),0) AS value FROM sales WHERE status='completed' AND username=? AND date(created_at)>=date(?)",
        [shift.username, start]);
    final debtPayments = await db.queryOne(
        "SELECT COALESCE(SUM(p.amount),0) AS value FROM debt_payments p JOIN debts d ON d.id=p.debt_id WHERE p.username=? AND date(p.created_at)>=date(?)",
        [shift.username, start]);
    final expected = shift.openingCash +
        number(cashSales?['value']) +
        number(debtPayments?['value']);
    final diff = closingCash - expected;
    await db.update(
        'shifts',
        {
          'ended_at': DateTime.now().toIso8601String(),
          'closing_cash': closingCash,
          'expected_cash': expected,
          'diff': diff,
          'notes': notes
        },
        'id=?',
        [shiftId]);
    await db.audit(
        user.username, 'إغلاق وردية', 'الوردية $shiftId — الفرق $diff');
    return Shift(
        id: shiftId,
        userId: shift.userId,
        username: shift.username,
        startedAt: shift.startedAt,
        endedAt: DateTime.now().toIso8601String(),
        openingCash: shift.openingCash,
        closingCash: closingCash,
        expectedCash: expected,
        diff: diff,
        notes: notes);
  }

  Future<List<Shift>> shifts() async =>
      (await db.query('SELECT * FROM shifts ORDER BY id DESC'))
          .map(Shift.fromMap)
          .toList();
}
