import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/utils.dart';
import '../models/sale.dart';
import '../providers/app_provider.dart';
import '../widgets/common.dart';

class ReturnsScreen extends StatefulWidget {
  const ReturnsScreen({super.key});
  @override
  State<ReturnsScreen> createState() => _ReturnsScreenState();
}

class _ReturnsScreenState extends State<ReturnsScreen> {
  final search = TextEditingController();
  List<Sale> sales = [];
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
    final result = await context
        .read<AppProvider>()
        .pos
        .sales(term: search.text, includeVoid: false);
    if (mounted)
      setState(() {
        sales = result;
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
            hint: 'رقم الفاتورة أو العميل',
          ),
        ),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : sales.isEmpty
                  ? const EmptyState(message: 'لا توجد فواتير للمرتجع')
                  : ListView.builder(
                      itemCount: sales.length,
                      itemBuilder: (context, index) {
                        final sale = sales[index];
                        return ListTile(
                          title: Text(
                              '${sale.invoiceNumber} — ${sale.customerName.isEmpty ? 'عميل نقدي' : sale.customerName}'),
                          subtitle: Text(
                              '${dateTimeText(sale.createdAt)} | ${money(sale.finalTotal)}'),
                          trailing: const Icon(Icons.assignment_return),
                          onTap: () => _createReturn(sale),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  Future<void> _createReturn(Sale sale) async {
    if (sale.items.isEmpty) {
      showMessage(context, 'الفاتورة لا تحتوي على أصناف', error: true);
      return;
    }
    final quantityControllers = <int, TextEditingController>{
      for (final item in sale.items) item.id: TextEditingController(text: '0'),
    };
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('مرتجع ${sale.invoiceNumber}'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ...sale.items.map((item) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: AppTextField(
                        controller: quantityControllers[item.id]!,
                        label:
                            'الكمية المرتجعة: ${item.productName} (${item.saleUnit})',
                        keyboardType: TextInputType.number,
                      ),
                    )),
                AppTextField(
                  controller: reasonController,
                  label: 'سبب المرتجع',
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('متابعة'),
          ),
        ],
      ),
    );
    final returnedItems = <SaleItem>[];
    for (final item in sale.items) {
      final quantity = number(quantityControllers[item.id]!.text);
      if (quantity > 0) returnedItems.add(item.copyWith(quantity: quantity));
    }
    final reason = reasonController.text;
    for (final controller in quantityControllers.values) {
      controller.dispose();
    }
    reasonController.dispose();
    if (confirmed != true || !mounted) return;
    for (final item in returnedItems) {
      final original =
          sale.items.firstWhere((element) => element.id == item.id);
      if (item.quantity > original.quantity) {
        showMessage(context, 'الكمية أكبر من المباع: ${original.productName}',
            error: true);
        return;
      }
    }
    if (returnedItems.isEmpty || reason.trim().isEmpty) {
      showMessage(context, 'أدخل كمية وسبب المرتجع', error: true);
      return;
    }
    if (!await confirmDialog(context, 'تأكيد المرتجع',
        'سيتم إرجاع المخزون وخصم قيمة المرتجع من الدين إن وجد.')) return;
    try {
      final provider = context.read<AppProvider>();
      await provider.returns.createReturn(
        sale: sale,
        returnedItems: returnedItems,
        reason: reason,
        user: provider.currentUser!,
      );
      await _load();
      if (mounted) showMessage(context, 'تم حفظ المرتجع');
    } catch (error) {
      if (mounted) showMessage(context, error.toString(), error: true);
    }
  }
}
