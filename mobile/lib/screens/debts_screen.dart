import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/utils.dart';
import '../models/debt.dart';
import '../providers/app_provider.dart';
import '../widgets/common.dart';

class DebtsScreen extends StatefulWidget {
  const DebtsScreen({super.key});
  @override
  State<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends State<DebtsScreen> {
  final search = TextEditingController();
  String status = '';
  List<Debt> items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final result = await context
        .read<AppProvider>()
        .debts
        .debts(status: status, term: search.text);
    if (mounted) setState(() => items = result);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              Expanded(
                  child: SearchField(
                      controller: search, onChanged: (_) => _load())),
              DropdownButton<String>(
                value: status,
                items: const [
                  DropdownMenuItem(value: '', child: Text('الكل')),
                  DropdownMenuItem(value: 'unpaid', child: Text('غير مدفوع')),
                  DropdownMenuItem(value: 'partial', child: Text('جزئي')),
                  DropdownMenuItem(value: 'paid', child: Text('مدفوع')),
                ],
                onChanged: (value) {
                  setState(() => status = value ?? '');
                  _load();
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, index) {
              final debt = items[index];
              return ListTile(
                title: Text(debt.customerName),
                subtitle: Text(
                    '${debt.description} | ${dateTimeText(debt.createdAt)}'),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('المتبقي ${money(debt.remaining)}'),
                    Text(debt.status)
                  ],
                ),
                onTap: () => _pay(debt),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _pay(Debt debt) async {
    if (debt.remaining <= 0) return;
    final amount = await askText(
      context,
      'دفع دين ${debt.customerName}',
      initial: debt.remaining.toString(),
      label: 'المبلغ',
      keyboardType: TextInputType.number,
    );
    if (amount == null || !mounted) return;
    try {
      await context.read<AppProvider>().debts.pay(
          debt.id, number(amount), context.read<AppProvider>().currentUser!);
      await _load();
    } catch (error) {
      showMessage(context, error.toString(), error: true);
    }
  }
}
