import '../core/utils.dart';

class AppUser {
  final int id;
  final String username, fullName, role, createdAt, lastSeenAt;
  final bool isActive;
  const AppUser(
      {this.id = 0,
      this.username = '',
      this.fullName = '',
      this.role = 'cashier',
      this.isActive = true,
      this.createdAt = '',
      this.lastSeenAt = ''});
  factory AppUser.fromMap(Map<String, dynamic> m) => AppUser(
      id: integer(m['id']),
      username: m['username']?.toString() ?? '',
      fullName: m['full_name']?.toString() ?? '',
      role: m['role']?.toString() ?? 'cashier',
      isActive: integer(m['is_active']) == 1,
      createdAt: m['created_at']?.toString() ?? '',
      lastSeenAt: m['last_seen_at']?.toString() ?? '');
}
