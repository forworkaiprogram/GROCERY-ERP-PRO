import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/utils.dart';
import '../models/contacts.dart';
import '../providers/app_provider.dart';
import '../widgets/common.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});
  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final search = TextEditingController();
  List<Customer> items = [];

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
    final result =
        await context.read<AppProvider>().contacts.customers(search.text);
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
              IconButton(
                  icon: const Icon(Icons.person_add), onPressed: () => _edit()),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, index) {
              final customer = items[index];
              return ListTile(
                title: Text(customer.name),
                subtitle:
                    Text('${customer.phone} | الدين: ${money(customer.debt)}'),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) async {
                    if (value == 'edit') await _edit(customer);
                    if (value == 'statement') await _statement(customer);
                    if (value == 'whatsapp') await _whatsapp(customer);
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'edit', child: Text('تعديل')),
                    PopupMenuItem(value: 'statement', child: Text('كشف حساب')),
                    PopupMenuItem(value: 'whatsapp', child: Text('واتساب')),
                  ],
                ),
                onTap: () => _statement(customer),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _edit([Customer? customer]) async {
    final name = TextEditingController(text: customer?.name ?? '');
    final phone = TextEditingController(text: customer?.phone ?? '');
    final address = TextEditingController(text: customer?.address ?? '');
    final note = TextEditingController(text: customer?.note ?? '');
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(customer == null ? 'عميل جديد' : 'تعديل العميل'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(controller: name, label: 'الاسم'),
            AppTextField(controller: phone, label: 'الهاتف'),
            AppTextField(controller: address, label: 'العنوان'),
            AppTextField(controller: note, label: 'ملاحظات'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () async {
              await context.read<AppProvider>().contacts.saveCustomer(
                    Customer(
                      id: customer?.id ?? 0,
                      name: name.text,
                      phone: phone.text,
                      address: address.text,
                      note: note.text,
                      debt: customer?.debt ?? 0,
                    ),
                  );
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (result == true) await _load();
  }

  Future<void> _statement(Customer customer) async {
    final provider = context.read<AppProvider>();
    final text = await provider.debts.statementText(customer.id);
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('كشف حساب ${customer.name}'),
        content: SingleChildScrollView(child: Text(text)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إغلاق'),
          ),
          FilledButton(
            onPressed: () =>
                provider.whatsapp.openStatement(customer.phone, text),
            child: const Text('واتساب'),
          ),
        ],
      ),
    );
  }

  Future<void> _whatsapp(Customer customer) async {
    final provider = context.read<AppProvider>();
    final text = await provider.debts.statementText(customer.id);
    if (!mounted) return;
    final opened = await provider.whatsapp.openStatement(customer.phone, text);
    if (!opened && mounted) showMessage(context, 'رقم غير صحيح', error: true);
  }
}
