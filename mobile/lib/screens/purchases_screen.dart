import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/utils.dart';
import '../models/contacts.dart';
import '../models/product.dart';
import '../models/purchase.dart';
import '../providers/app_provider.dart';
import '../widgets/common.dart';

class PurchasesScreen extends StatefulWidget {
  const PurchasesScreen({super.key});
  @override
  State<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends State<PurchasesScreen> {
  final search = TextEditingController();
  List<Purchase> items = [];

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
        .purchases
        .purchases(term: search.text);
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
              IconButton(icon: const Icon(Icons.add), onPressed: () => _edit()),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, index) {
              final purchase = items[index];
              return ListTile(
                title: Text(
                    '${purchase.invoiceNumber} — ${purchase.supplierName}'),
                subtitle: Text(
                    '${purchase.status} | ${money(purchase.total)} | المتبقي ${money(purchase.remaining)}'),
                trailing: IconButton(
                    icon: const Icon(Icons.payments_outlined),
                    onPressed: () => _pay(purchase)),
                onTap: () => _edit(purchase),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _edit([Purchase? purchase]) async {
    final result = await showDialog<bool>(
        context: context,
        builder: (context) => PurchaseForm(purchase: purchase));
    if (result == true) await _load();
  }

  Future<void> _pay(Purchase purchase) async {
    if (purchase.remaining <= 0) return;
    final amount = await askText(context, 'سداد مورد ${purchase.supplierName}',
        initial: purchase.remaining.toString(),
        label: 'المبلغ',
        keyboardType: TextInputType.number);
    if (amount == null || !mounted) return;
    try {
      await context.read<AppProvider>().purchases.paySupplier(purchase.id,
          number(amount), context.read<AppProvider>().currentUser!);
      await _load();
    } catch (error) {
      showMessage(context, error.toString(), error: true);
    }
  }
}

class PurchaseForm extends StatefulWidget {
  const PurchaseForm({super.key, this.purchase});
  final Purchase? purchase;
  @override
  State<PurchaseForm> createState() => _PurchaseFormState();
}

class _PurchaseFormState extends State<PurchaseForm> {
  Supplier? supplier;
  final items = <PurchaseItem>[];
  final notes = TextEditingController();
  double paid = 0;

  @override
  void initState() {
    super.initState();
    if (widget.purchase != null) {
      items.addAll(widget.purchase!.items);
      notes.text = widget.purchase!.notes;
      paid = widget.purchase!.paidAmount;
    }
  }

  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.purchase == null ? 'توريد جديد' : 'تعديل التوريد'),
      content: SizedBox(
        width: 600,
        height: 500,
        child: Column(
          children: [
            ListTile(
              title: Text(supplier?.name ??
                  widget.purchase?.supplierName ??
                  'اختر موردًا'),
              onTap: () async {
                final selected = await showDialog<Supplier>(
                    context: context,
                    builder: (context) => SupplierPicker(
                        onSelected: (value) => Navigator.pop(context, value)));
                if (selected != null) setState(() => supplier = selected);
              },
            ),
            Expanded(
              child: items.isEmpty
                  ? const EmptyState(message: 'أضف أصناف التوريد')
                  : ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (context, index) => ListTile(
                        title: Text(items[index].productName),
                        subtitle: Text(
                            '${items[index].quantity} ${items[index].saleUnit}'),
                        trailing: Text(money(items[index].totalCost)),
                      ),
                    ),
            ),
            Text(
                'الإجمالي: ${money(items.fold<double>(0, (sum, item) => sum + item.totalCost))}'),
            AppTextField(controller: notes, label: 'ملاحظات'),
            AppTextField(
                controller: TextEditingController(text: paid.toString()),
                label: 'المدفوع',
                keyboardType: TextInputType.number,
                onChanged: (value) => paid = number(value)),
            AppButton(label: 'إضافة صنف', icon: Icons.add, onPressed: _addItem),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء')),
        FilledButton(onPressed: _save, child: const Text('حفظ')),
      ],
    );
  }

  Future<void> _addItem() async {
    final result = await showDialog<PurchaseItem>(
        context: context,
        builder: (context) =>
            PurchaseItemForm(onAdded: (item) => Navigator.pop(context, item)));
    if (result != null) setState(() => items.add(result));
  }

  Future<void> _save() async {
    final provider = context.read<AppProvider>();
    try {
      await provider.purchases.savePurchase(
        original: widget.purchase ?? const Purchase(),
        supplierId: supplier?.id ?? widget.purchase?.supplierId,
        supplierName: supplier?.name ?? widget.purchase?.supplierName ?? '',
        items: items,
        paidAmount: paid,
        notes: notes.text,
        user: provider.currentUser!,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      showMessage(context, error.toString(), error: true);
    }
  }
}

class SupplierPicker extends StatelessWidget {
  const SupplierPicker({super.key, required this.onSelected});
  final ValueChanged<Supplier> onSelected;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 400,
      height: 400,
      child: FutureBuilder(
        future: context.read<AppProvider>().contacts.suppliers(''),
        builder: (context, snapshot) {
          if (snapshot.data == null)
            return const Center(child: CircularProgressIndicator());
          return ListView(
              children: snapshot.data!
                  .map((supplier) => ListTile(
                      title: Text(supplier.name),
                      subtitle: Text(supplier.phone),
                      onTap: () => onSelected(supplier)))
                  .toList());
        },
      ),
    );
  }
}

class PurchaseItemForm extends StatefulWidget {
  const PurchaseItemForm({super.key, required this.onAdded});
  final ValueChanged<PurchaseItem> onAdded;
  @override
  State<PurchaseItemForm> createState() => _PurchaseItemFormState();
}

class _PurchaseItemFormState extends State<PurchaseItemForm> {
  Product? product;
  String unit = 'عبوة';
  final quantity = TextEditingController(text: '1');
  final cost = TextEditingController(text: '0');

  @override
  void dispose() {
    quantity.dispose();
    cost.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('صنف توريد'),
      content: SizedBox(
        width: 450,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(product?.name ?? 'اختر صنفًا'),
              onTap: () async {
                final selected = await showDialog<Product>(
                    context: context,
                    builder: (context) => ProductPicker(
                        onSelected: (value) => Navigator.pop(context, value)));
                if (selected != null)
                  setState(() {
                    product = selected;
                    unit = selected.availableUnits().first;
                  });
              },
            ),
            AppTextField(
                controller: quantity,
                label: 'الكمية',
                keyboardType: TextInputType.number),
            AppTextField(
                controller: cost,
                label: 'تكلفة الوحدة',
                keyboardType: TextInputType.number),
            DropdownButtonFormField<String>(
              initialValue: unit,
              decoration: fieldDecoration('الوحدة'),
              items: (product?.availableUnits() ?? Product.saleUnits)
                  .map((item) =>
                      DropdownMenuItem(value: item, child: Text(item)))
                  .toList(),
              onChanged: (value) => setState(() => unit = value ?? unit),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء')),
        FilledButton(
          onPressed: () {
            if (product == null) return;
            final q = number(quantity.text);
            final c = number(cost.text);
            widget.onAdded(PurchaseItem(
                productId: product!.id,
                productName: product!.name,
                saleUnit: unit,
                quantity: q,
                unitsEquivalent: product!.unitsFor(unit, q),
                unitCost: c,
                totalCost: q * c));
          },
          child: const Text('إضافة'),
        ),
      ],
    );
  }
}

class ProductPicker extends StatelessWidget {
  const ProductPicker({super.key, required this.onSelected});
  final ValueChanged<Product> onSelected;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 400,
      height: 400,
      child: FutureBuilder(
        future: context.read<AppProvider>().products.search(''),
        builder: (context, snapshot) {
          if (snapshot.data == null)
            return const Center(child: CircularProgressIndicator());
          return ListView(
              children: snapshot.data!
                  .map((product) => ListTile(
                      title: Text(product.name),
                      onTap: () => onSelected(product)))
                  .toList());
        },
      ),
    );
  }
}
