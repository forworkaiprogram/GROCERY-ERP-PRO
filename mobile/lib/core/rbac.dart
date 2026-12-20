class Rbac {
  static const admin = 'admin';
  static const manager = 'manager';
  static const cashier = 'cashier';
  static const permissions = <String, Set<String>>{
    admin: {'*'},
    manager: {
      'dashboard',
      'products',
      'pos',
      'sales',
      'returns',
      'customers',
      'debts',
      'purchases',
      'stocktake',
      'reports',
      'shifts',
      'waitlist',
      'settings'
    },
    cashier: {'dashboard', 'products', 'pos', 'sales', 'customers', 'debts'},
  };
  static bool can(String? role, String permission) {
    final allowed = permissions[role] ?? const <String>{};
    return allowed.contains('*') || allowed.contains(permission);
  }

  static String label(String? role) => switch (role) {
        admin => 'مدير النظام',
        manager => 'مدير',
        cashier => 'كاشير',
        _ => 'مستخدم',
      };
}
