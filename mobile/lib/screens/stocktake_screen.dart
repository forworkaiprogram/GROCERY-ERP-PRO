import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/utils.dart';
import '../providers/app_provider.dart';
import '../widgets/common.dart';

class StocktakeScreen extends StatefulWidget {
  const StocktakeScreen({super.key});
  @override
  State<StocktakeScreen> createState() => _StocktakeScreenState();
}

class _StocktakeScreenState extends State<StocktakeScreen> {
  int? sessionId;
  List<Map<String, dynamic>> items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final provider = context.read<AppProvider>();
    final id = await provider.stocktake.start(provider.currentUser!);
    final rows = await provider.stocktake.items(id);
    if (mounted)
      setState(() {
        sessionId = id;
        items = rows;
      });
  }

  @override
  Widget build(BuildContext context) {
    if (sessionId == null)
      return const Center(child: CircularProgressIndicator());
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              Text('جلسة جرد #$sessionId'),
              const Spacer(),
              AppButton(
                  label: 'إغلاق وتطبيق الفروقات',
                  icon: Icons.check,
                  onPressed: _close),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              return ListTile(
                title: Text(item['product_name'].toString()),
                subtitle: Text(
                    'النظام: ${item['system_qty']} | الفارق: ${item['diff_qty']}'),
                trailing: SizedBox(
                  width: 120,
                  child: TextField(
                    controller: TextEditingController(
                        text: item['counted_qty'].toString()),
                    keyboardType: TextInputType.number,
                    decoration: fieldDecoration('الفعلي'),
                    onSubmitted: (value) async {
                      await context
                          .read<AppProvider>()
                          .stocktake
                          .count(item['id'] as int, number(value));
                      await _load();
                    },
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _close() async {
    if (!await confirmDialog(
        context, 'إغلاق الجرد', 'سيتم تطبيق الفروقات على المخزون')) return;
    try {
      await context
          .read<AppProvider>()
          .stocktake
          .close(sessionId!, context.read<AppProvider>().currentUser!);
      if (mounted) Navigator.pop(context);
    } catch (error) {
      showMessage(context, error.toString(), error: true);
    }
  }
}
