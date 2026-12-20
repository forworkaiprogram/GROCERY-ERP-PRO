# مزرعتي بلس — تطبيق أندرويد

تطبيق Flutter أوفلاين بواجهة عربية RTL وخط Tajawal وقاعدة SQLite محلية. التطبيق الجديد منفصل تحت `mobile/` ولا يغيّر تطبيق سطح المكتب Python الحالي.

## المزايا
- نقطة بيع بخصم وضريبة ومدفوعات وأجل وديون، مع عمليات SQLite transactional وحركة مخزون.
- مشتريات وموردون ومرتجعات وجرد وورديات وتقارير ومصدات CSV وExcel وPDF.
- نسخ احتياطي JSON واستعادته وكشوف حساب واتساب.
- مسح الباركود وتوليده على الفاتورة وقائمة انتظار عند نفاد الصنف.
- صلاحيات `admin` و`manager` و`cashier` وتشفير كلمات المرور بـPBKDF2.
- طباعة ESC/POS حرارية عبر البلوتوث وقناة Native `mazraati_plus/printer`.

## التشغيل
```bash
cd mobile
flutter pub get
flutter test
flutter run
flutter build apk --release
```
للتدقيق بدون جعل الملاحظات الأسلوبية غير القاتلة تفشل الأمر:
```bash
flutter analyze --no-fatal-infos
```
الدخول الافتراضي: `admin` / `admin123`.

## الترخيص
تبدأ التجربة سبعة أيام من أول دخول ناجح. التفعيل السنوي برمز `AGRI-YYYY-XXXXXXXX` ويمنح 365 يومًا. لا تُخزّن الرمز نصيًا. لتمكين التفعيل في نسخة الإنتاج يجب تمرير `MAZRAATI_LICENSE_SALT` و`MAZRAATI_LICENSE_HASH` عند البناء عبر `--dart-define`؛ لا تضع المفاتيح السرية في repository.

## الطباعة
الطباعة الحرارية عبر بلوتوث تستخدم القناة Native `mazraati_plus/printer`. يجب pairing طابعة ESC/POS من إعدادات أندرويد ومنح صلاحية Bluetooth Connect.

## النشر
ملف `app-release.apk` في نسخة Release يستخدم توقيع debug للاختبار فقط. لنشر Google Play يلزم keystore إنتاجي وإعداد توقيع Release مستقل.
