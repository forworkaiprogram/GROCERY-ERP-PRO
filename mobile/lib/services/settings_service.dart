import 'database_service.dart';

class SettingsService {
  SettingsService(this.db);
  final DatabaseService db;
  Future<Map<String, String>> all() async {
    final rows = await db.query('SELECT key,value FROM settings');
    return {
      for (final row in rows)
        row['key'].toString(): row['value']?.toString() ?? ''
    };
  }

  Future<void> set(String key, Object? value) => db.setSetting(key, value);
  Future<Map<String, String>> shop() async {
    final settings = await all();
    return {
      'shop_name': settings['shop_name'] ?? 'مزرعتي بلس',
      'shop_phone': settings['shop_phone'] ?? '',
      'shop_address': settings['shop_address'] ?? '',
      'shop_logo': settings['shop_logo'] ?? '',
      'currency': settings['currency'] ?? 'ريال يمني',
      'tax_percent': settings['tax_percent'] ?? '0',
      'discount_approval_percent':
          settings['discount_approval_percent'] ?? '20',
      'notification_days': settings['notification_days'] ?? '90',
      'vip_discount_percent': settings['vip_discount_percent'] ?? '5'
    };
  }
}
