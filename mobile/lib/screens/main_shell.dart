import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/rbac.dart';
import '../providers/app_provider.dart';
import 'dashboard_screen.dart';
import 'products_screen.dart';
import 'pos_screen.dart';
import 'sales_screen.dart';
import 'returns_screen.dart';
import 'waitlist_screen.dart';
import 'customers_screen.dart';
import 'debts_screen.dart';
import 'purchases_screen.dart';
import 'stocktake_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';
import 'command_palette.dart';
import 'developer_dialog.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int index = 0;
  final pages = <String, Widget>{
    'dashboard': const DashboardScreen(),
    'products': const ProductsScreen(),
    'pos': const PosScreen(),
    'sales': const SalesScreen(),
    'returns': const ReturnsScreen(),
    'waitlist': const WaitlistScreen(),
    'customers': const CustomersScreen(),
    'debts': const DebtsScreen(),
    'purchases': const PurchasesScreen(),
    'stocktake': const StocktakeScreen(),
    'reports': const ReportsScreen(),
    'settings': const SettingsScreen()
  };
  final labels = {
    'dashboard': 'لوحة التحكم',
    'products': 'المنتجات',
    'pos': 'نقطة البيع',
    'sales': 'المبيعات',
    'returns': 'المرتجعات',
    'waitlist': 'قائمة الانتظار',
    'customers': 'العملاء',
    'debts': 'الديون',
    'purchases': 'المشتريات',
    'stocktake': 'الجرد',
    'reports': 'التقارير',
    'settings': 'الإعدادات'
  };
  final icons = {
    'dashboard': Icons.dashboard_outlined,
    'products': Icons.inventory_2_outlined,
    'pos': Icons.point_of_sale_outlined,
    'sales': Icons.receipt_long_outlined,
    'returns': Icons.assignment_return_outlined,
    'waitlist': Icons.notifications_none_outlined,
    'customers': Icons.people_outline,
    'debts': Icons.account_balance_wallet_outlined,
    'purchases': Icons.shopping_cart_outlined,
    'stocktake': Icons.fact_check_outlined,
    'reports': Icons.bar_chart_outlined,
    'settings': Icons.settings_outlined
  };
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final allowed = pages.keys.where((key) => provider.can(key)).toList();
    if (index >= allowed.length) index = 0;
    final key = allowed[index];
    return Scaffold(
        appBar: AppBar(title: Text(labels[key]!), actions: [
          IconButton(
              icon: const Icon(Icons.search),
              onPressed: () => showCommandPalette(
                  context,
                  pages,
                  allowed,
                  (selected) =>
                      setState(() => index = allowed.indexOf(selected)))),
          IconButton(
              icon: const Icon(Icons.code),
              onPressed: () => showDeveloperDialog(context)),
          PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'logout') provider.logout();
              },
              itemBuilder: (context) => const [
                    PopupMenuItem(value: 'logout', child: Text('تسجيل الخروج'))
                  ])
        ]),
        drawer: Drawer(
            child: ListView(children: [
          DrawerHeader(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Icon(Icons.agriculture,
                    size: 44, color: Theme.of(context).colorScheme.primary),
                const SizedBox(height: 8),
                Text('مزرعتي بلس',
                    style: Theme.of(context).textTheme.titleLarge),
                Text(
                    '${provider.currentUser?.fullName} — ${Rbac.label(provider.currentUser?.role)}')
              ])),
          ...allowed.map((item) => ListTile(
              leading: Icon(icons[item]),
              title: Text(labels[item]!),
              selected: item == key,
              onTap: () {
                setState(() => index = allowed.indexOf(item));
                Navigator.pop(context);
              }))
        ])),
        body: pages[key]!);
  }
}
