import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/utils.dart';
import '../models/sale.dart';
import '../providers/app_provider.dart';
import '../widgets/common.dart';
import 'receipt_screen.dart';

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});
  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  final search = TextEditingController();
  List<Sale> items = [];
  bool loading = false;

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
    setState(() => loading = true);
    final result =
        await context.read<AppProvider>().pos.sales(term: search.text);
    if (mounted)
      setState(() {
        items = result;
        loading = false;
      });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: SearchField(
              controller: search,
              onChanged: (_) => _load(),
              hint: 'رقم الفاتورة أو العميل'),
        ),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : items.isEmpty
                  ? const EmptyState(message: 'لا توجد فواتير')
                  : ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final sale = items[index];
                        return ListTile(
                          title: Text(
                              '${sale.invoiceNumber} — ${sale.customerName.isEmpty ? 'عميل نقدي' : sale.customerName}'),
                          subtitle: Text(
                              '${dateTimeText(sale.createdAt)} | ${sale.status}'),
                          trailing: Text(money(sale.finalTotal)),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => ReceiptScreen(sale: sale)),
                          ),
                          onLongPress: () => _void(sale),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  Future<void> _void(Sale sale) async {
    if (sale.status == 'void') return;
    if (!await confirmDialog(context, 'إلغاء الفاتورة',
        'سيتم استرجاع المخزون وإلغاء الباقي. ${sale.invoiceNumber}')) return;
    final provider = context.read<AppProvider>();
    final approved = provider.currentUser?.role == 'admin' ||
        provider.currentUser?.role == 'manager';
    if (!approved) {
      showMessage(context, 'يتطلب صلاحية مدير', error: true);
      return;
    }
    try {
      await provider.pos
          .voidSale(sale.id, provider.currentUser!, managerApproved: approved);
      await _load();
    } catch (error) {
      showMessage(context, error.toString(), error: true);
    }
  }
}
