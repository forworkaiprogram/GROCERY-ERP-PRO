import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/rbac.dart';
import '../providers/app_provider.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 6,
      child: Column(
        children: [
          const TabBar(
            tabs: [
              Tab(text: 'المتجر'),
              Tab(text: 'النسخ'),
              Tab(text: 'المستخدمون'),
              Tab(text: 'السجل'),
              Tab(text: 'الترخيص'),
              Tab(text: 'المظهر'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                ShopTab(),
                BackupTab(),
                UsersTab(),
                AuditTab(),
                LicenseTab(),
                ThemeTab()
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ShopTab extends StatefulWidget {
  const ShopTab({super.key});
  @override
  State<ShopTab> createState() => _ShopTabState();
}

class _ShopTabState extends State<ShopTab> {
  late final Map<String, TextEditingController> controllers;

  @override
  void initState() {
    super.initState();
    final shop = context.read<AppProvider>().shop;
    controllers = {
      for (final key in [
        'shop_name',
        'shop_phone',
        'shop_address',
        'registration_number',
        'currency',
        'tax_percent',
        'discount_approval_percent',
        'notification_days',
        'vip_discount_percent'
      ])
        key: TextEditingController(text: shop[key] ?? ''),
    };
  }

  @override
  void dispose() {
    for (final controller in controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        SectionCard(
          title: 'بيانات المتجر',
          child: Column(
            children: controllers.entries
                .map((entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AppTextField(
                        controller: entry.value, label: entry.key)))
                .toList(),
          ),
        ),
        AppButton(
          label: 'حفظ الإعدادات',
          onPressed: () async {
            final provider = context.read<AppProvider>();
            for (final entry in controllers.entries) {
              await provider.settings.set(entry.key, entry.value.text);
            }
            await provider.reloadShop();
            showMessage(context, 'تم الحفظ');
          },
        ),
      ],
    );
  }
}

class BackupTab extends StatelessWidget {
  const BackupTab({super.key});
  @override
  Widget build(BuildContext context) {
    final provider = context.read<AppProvider>();
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppButton(
            label: 'إنشاء ومشاركة نسخة احتياطية',
            icon: Icons.backup,
            onPressed: () async {
              try {
                await provider.backup.shareBackup();
              } catch (error) {
                showMessage(context, error.toString(), error: true);
              }
            },
          ),
          AppButton(
            label: 'استعادة نسخة',
            outlined: true,
            icon: Icons.restore,
            onPressed: () async {
              if (!await confirmDialog(
                  context, 'استعادة', 'سيتم استبدال البيانات الحالية')) return;
              try {
                await provider.backup.restoreBackup();
              } catch (error) {
                showMessage(context, error.toString(), error: true);
              }
            },
          ),
        ],
      ),
    );
  }
}

class UsersTab extends StatefulWidget {
  const UsersTab({super.key});
  @override
  State<UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<UsersTab> {
  List<dynamic> users = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await context.read<AppProvider>().auth.users();
    if (mounted) setState(() => users = result);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: AppButton(
              label: 'مستخدم جديد',
              icon: Icons.person_add,
              onPressed:
                  provider.currentUser?.role == Rbac.admin ? _add : null),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              return ListTile(
                title: Text('${user.fullName} (${user.username})'),
                subtitle: Text(
                    '${Rbac.label(user.role)} | ${user.isActive ? 'نشط' : 'موقوف'}'),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _add() async {
    final username = TextEditingController();
    final name = TextEditingController();
    final password = TextEditingController();
    String role = 'cashier';
    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('مستخدم جديد'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(controller: username, label: 'اسم المستخدم'),
            AppTextField(controller: name, label: 'الاسم'),
            AppTextField(
                controller: password, label: 'كلمة المرور', obscureText: true),
            DropdownButtonFormField<String>(
              initialValue: role,
              decoration: fieldDecoration('الدور'),
              items: const [
                DropdownMenuItem(value: 'admin', child: Text('مدير النظام')),
                DropdownMenuItem(value: 'manager', child: Text('مدير')),
                DropdownMenuItem(value: 'cashier', child: Text('كاشير')),
              ],
              onChanged: (value) => role = value ?? role,
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('إلغاء')),
          FilledButton(
            onPressed: () async {
              try {
                await context.read<AppProvider>().auth.createUser(
                    username: username.text,
                    fullName: name.text,
                    password: password.text,
                    role: role);
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                await _load();
              } catch (error) {
                showMessage(context, error.toString(), error: true);
              }
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }
}

class AuditTab extends StatelessWidget {
  const AuditTab({super.key});
  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: context
          .read<AppProvider>()
          .db
          .query('SELECT * FROM audit_log ORDER BY id DESC LIMIT 500'),
      builder: (context, snapshot) {
        if (snapshot.data == null)
          return const Center(child: CircularProgressIndicator());
        return ListView.builder(
          itemCount: snapshot.data!.length,
          itemBuilder: (context, index) {
            final row = snapshot.data![index];
            return ListTile(
                title: Text('${row['username']} — ${row['action']}'),
                subtitle:
                    Text('${row['details'] ?? ''}\n${row['created_at']}'));
          },
        );
      },
    );
  }
}

class LicenseTab extends StatelessWidget {
  const LicenseTab({super.key});
  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: context.read<AppProvider>().license.statusText(),
      builder: (context, snapshot) => Padding(
          padding: const EdgeInsets.all(16),
          child: Text(snapshot.data ?? 'جارٍ التحميل')),
    );
  }
}

class ThemeTab extends StatelessWidget {
  const ThemeTab({super.key});
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          RadioListTile<ThemeMode>(
              value: ThemeMode.light,
              groupValue: provider.themeMode,
              title: const Text('فاتح'),
              onChanged: (value) => provider.changeTheme(value!)),
          RadioListTile<ThemeMode>(
              value: ThemeMode.dark,
              groupValue: provider.themeMode,
              title: const Text('داكن'),
              onChanged: (value) => provider.changeTheme(value!)),
        ],
      ),
    );
  }
}
