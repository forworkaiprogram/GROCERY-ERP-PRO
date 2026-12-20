import 'package:flutter/material.dart';

Future<void> showCommandPalette(BuildContext context, Map<String, Widget> pages,
        List<String> allowed, ValueChanged<String> onSelected) =>
    showSearch<String>(
        context: context,
        delegate: CommandPalette(allowed: allowed, onSelected: onSelected));

class CommandPalette extends SearchDelegate<String> {
  CommandPalette({required this.allowed, required this.onSelected});
  final List<String> allowed;
  final ValueChanged<String> onSelected;
  final labels = {
    'dashboard': 'لوحة التحكم',
    'products': 'المنتجات',
    'pos': 'نقطة البيع',
    'sales': 'المبيعات',
    'customers': 'العملاء',
    'debts': 'الديون',
    'purchases': 'المشتريات',
    'stocktake': 'الجرد',
    'reports': 'التقارير',
    'settings': 'الإعدادات'
  };
  @override
  List<Widget> buildActions(BuildContext context) =>
      [IconButton(icon: const Icon(Icons.clear), onPressed: () => query = '')];
  @override
  Widget buildLeading(BuildContext context) => IconButton(
      icon: const Icon(Icons.arrow_back), onPressed: () => close(context, ''));
  @override
  Widget buildResults(BuildContext context) => buildSuggestions(context);
  @override
  Widget buildSuggestions(BuildContext context) => ListView(
      children: allowed
          .where((key) => labels[key]!.contains(query))
          .map((key) => ListTile(
              title: Text(labels[key]!),
              onTap: () {
                onSelected(key);
                close(context, key);
              }))
          .toList());
}
