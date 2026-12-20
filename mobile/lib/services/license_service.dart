import 'package:device_info_plus/device_info_plus.dart';
import '../core/utils.dart';
import 'database_service.dart';

class LicenseService {
  LicenseService(this.db, {String? salt, String? expectedHash})
      : _salt = salt ?? const String.fromEnvironment('MAZRAATI_LICENSE_SALT'),
        _expectedHash = expectedHash ??
            const String.fromEnvironment('MAZRAATI_LICENSE_HASH');
  final DatabaseService db;
  final String _salt, _expectedHash;
  DateTime? _lastTouch;
  static const lockMessage =
      'انتهت صلاحية النظام — أدخل رمز التفعيل السنوي (AGRI-YYYY-XXXXXXXX)';

  Future<DateTime?> _date(String key) async {
    final value = await db.getSetting(key);
    return value.isEmpty ? null : DateTime.tryParse(value);
  }

  Future<String> deviceFingerprintHash() async {
    final existing = await db.getSetting('device_fingerprint_hash');
    if (existing.isNotEmpty) return existing;
    var raw = 'unknown';
    try {
      raw = (await DeviceInfoPlugin().androidInfo).id;
    } catch (_) {}
    final hash = sha256Text(raw);
    await db.setSetting('device_fingerprint_hash', hash);
    return hash;
  }

  Future<void> startTrialIfNeeded(String username) async {
    if (await isActivated() || await _date('trial_started_at') != null) return;
    final now = DateTime.now();
    await db.setSetting('trial_started_at', now.toIso8601String());
    await db.setSetting('trial_started_username', username);
    await db.audit(username, 'بدء التجربة', 'المدة: 7 أيام');
    await touch();
  }

  Future<bool> isActivated() async {
    final activated = await _date('activated_at');
    final expires = await _date('expires_at');
    final hash = await db.getSetting('activation_code_hash');
    return activated != null &&
        expires != null &&
        hash.isNotEmpty &&
        expires.isAfter(DateTime.now());
  }

  Future<bool> isTrialActive() async {
    if (await isActivated()) return false;
    final start = await _date('trial_started_at');
    return start != null &&
        DateTime.now().difference(start).inSeconds < 7 * 86400;
  }

  Future<bool> canUseSystem() async =>
      await isActivated() || await isTrialActive();
  Future<bool> isLocked() async =>
      !await canUseSystem() &&
      (await _date('trial_started_at') != null ||
          await _date('activated_at') != null);
  Future<int> trialDaysLeft() async {
    if (await isActivated()) return 0;
    final start = await _date('trial_started_at');
    if (start == null) return 7;
    final left = start
            .add(const Duration(days: 7))
            .difference(DateTime.now())
            .inSeconds /
        86400;
    return left <= 0 ? 0 : (left + 0.999).floor();
  }

  Future<int> activationDaysLeft() async {
    final expires = await _date('expires_at');
    if (expires == null) return 0;
    final left = expires.difference(DateTime.now()).inSeconds / 86400;
    return left <= 0 ? 0 : (left + 0.999).floor();
  }

  Future<(bool, String)> activateWithCode(String input) async {
    final code = input.trim().toUpperCase();
    final match = RegExp(r'^AGRI-(\d{4})-([A-Z0-9]{8})$').firstMatch(code);
    if (match == null) return (false, 'صيغة الرمز غير صحيحة');
    final year = int.parse(match.group(1)!);
    final currentYear = DateTime.now().year;
    if (year != currentYear && year != currentYear + 1)
      return (false, 'يُقبل رمز السنة الحالية أو القادمة فقط');
    if (_salt.isEmpty || _expectedHash.isEmpty) {
      await db.audit(
          'system', 'تفعيل غير مهيأ', 'لم تُضبط مفاتيح الترخيص في نسخة البناء');
      return (false, 'نسخة البناء غير مهيأة لمفاتيح الترخيص');
    }
    final hash = sha256Text(code + _salt);
    if (hash != _expectedHash) {
      await db.audit(
          'system', 'محاولة تفعيل فاشلة', await deviceFingerprintHash());
      return (false, 'الرمز غير صحيح');
    }
    final now = DateTime.now();
    await db.setSetting('activated_at', now.toIso8601String());
    await db.setSetting(
        'expires_at', now.add(const Duration(days: 365)).toIso8601String());
    await db.setSetting('activation_code_hash', hash);
    await db.audit('system', 'تفعيل ناجح (سنة)',
        'ينتهي ${now.add(const Duration(days: 365))}');
    await touch();
    return (true, 'تم التفعيل لسنة كاملة');
  }

  Future<void> touch() async {
    final now = DateTime.now();
    if (_lastTouch != null && now.difference(_lastTouch!).inSeconds < 60)
      return;
    _lastTouch = now;
    await db.setSetting('last_seen_at', now.toIso8601String());
  }

  Future<bool> detectClockTampering() async {
    final now = DateTime.now();
    final last = await _date('last_seen_at');
    if (last != null && last.difference(now).inSeconds > 86400) return true;
    for (final key in ['trial_started_at', 'activated_at', 'expires_at']) {
      final value = await _date(key);
      if (value != null && value.difference(now).inSeconds > 86400) return true;
    }
    return false;
  }

  Future<String> statusText() async {
    if (await isActivated())
      return 'مفعّل — متبقٍ ${await activationDaysLeft()} يوم';
    if (await isTrialActive())
      return 'التجربة: ${await trialDaysLeft()} يوم متبقٍ';
    if (await _date('trial_started_at') == null &&
        await _date('activated_at') == null)
      return 'التجربة تبدأ عند أول تسجيل دخول (7 أيام)';
    return lockMessage;
  }
}
