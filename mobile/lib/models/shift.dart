import '../core/utils.dart';

class Shift {
  final int id, userId;
  final String username, startedAt, endedAt, notes;
  final double openingCash, closingCash, expectedCash, diff;
  const Shift(
      {this.id = 0,
      this.userId = 0,
      this.username = '',
      this.startedAt = '',
      this.endedAt = '',
      this.openingCash = 0,
      this.closingCash = 0,
      this.expectedCash = 0,
      this.diff = 0,
      this.notes = ''});
  factory Shift.fromMap(Map<String, dynamic> m) => Shift(
      id: integer(m['id']),
      userId: integer(m['user_id']),
      username: m['username']?.toString() ?? '',
      startedAt: m['started_at']?.toString() ?? '',
      endedAt: m['ended_at']?.toString() ?? '',
      openingCash: number(m['opening_cash']),
      closingCash: number(m['closing_cash']),
      expectedCash: number(m['expected_cash']),
      diff: number(m['diff']),
      notes: m['notes']?.toString() ?? '');
}
