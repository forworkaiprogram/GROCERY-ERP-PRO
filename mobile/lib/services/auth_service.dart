import '../core/rbac.dart';
import '../core/utils.dart';
import '../models/user.dart';
import 'database_service.dart';

class AuthService {
  AuthService(this.db);
  final DatabaseService db;
  Future<AppUser?> login(String username, String password) async {
    final row = await db.queryOne(
        'SELECT * FROM users WHERE username=? AND is_active=1',
        [username.trim()]);
    if (row == null) {
      await db.audit(username, 'محاولة دخول فاشلة', 'بيانات غير صحيحة');
      return null;
    }
    if (pbkdf2(password, row['salt']?.toString() ?? '') !=
        row['password_hash']) {
      await db.audit(username, 'محاولة دخول فاشلة', 'كلمة مرور غير صحيحة');
      return null;
    }
    await db.update('users', {'last_seen_at': DateTime.now().toIso8601String()},
        'id=?', [row['id']]);
    return AppUser.fromMap(row);
  }

  Future<List<AppUser>> users() async =>
      (await db.query('SELECT * FROM users ORDER BY id'))
          .map(AppUser.fromMap)
          .toList();
  Future<int> createUser(
      {required String username,
      required String fullName,
      required String password,
      required String role}) async {
    if (!Rbac.permissions.containsKey(role))
      throw ArgumentError('دور غير صحيح');
    if (username.trim().isEmpty || password.length < 6)
      throw ArgumentError('بيانات المستخدم غير صحيحة');
    final salt = DatabaseService.newSalt();
    return db.insert('users', {
      'username': username.trim(),
      'full_name': fullName.trim(),
      'role': role,
      'salt': salt,
      'password_hash': pbkdf2(password, salt),
      'is_active': 1
    });
  }

  Future<void> updateUser(int id,
      {String? fullName,
      String? role,
      bool? isActive,
      String? password}) async {
    final values = <String, Object?>{};
    if (fullName != null) values['full_name'] = fullName.trim();
    if (role != null) values['role'] = role;
    if (isActive != null) values['is_active'] = isActive ? 1 : 0;
    if (password != null && password.isNotEmpty) {
      final salt = DatabaseService.newSalt();
      values['salt'] = salt;
      values['password_hash'] = pbkdf2(password, salt);
    }
    if (values.isNotEmpty) await db.update('users', values, 'id=?', [id]);
  }
}
