import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../core/utils.dart';
import '../models/cart_item.dart';
import '../models/contacts.dart';
import '../models/product.dart';
import '../providers/app_provider.dart';
import '../services/pos_service.dart';
import '../widgets/common.dart';
import 'receipt_screen.dart';

class PosScreen extends StatefulWidget {
  const PosScreen({super.key});
  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  final search = TextEditingController();
  List<Product> products = [];
  Customer? customer;
  String payment = 'نقدي';
  double discount = 0;
  double paid = 0;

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
        await context.read<AppProvider>().products.search(search.text);
    if (mounted) setState(() => products = result);
  }

  double get total {
    final provider = context.read<AppProvider>();
    final tax = number(provider.shop['tax_percent']);
    return provider.cartTotal -
        discount +
        (provider.cartTotal - discount) * tax / 100;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    if (paid > total) paid = total;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              Expanded(
                child: SearchField(
                    controller: search,
                    onChanged: (_) => _load(),
                    hint: 'ابحث بالاسم أو الباركود'),
              ),
              IconButton(
                icon: const Icon(Icons.qr_code_scanner),
                tooltip: 'مسح الباركود',
                onPressed: _scanBarcode,
              ),
            ],
          ),
        ),
        Expanded(
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: products.isEmpty
                    ? const EmptyState(message: 'لا توجد منتجات')
                    : GridView.builder(
                        padding: const EdgeInsets.all(8),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3, childAspectRatio: 1.25),
                        itemCount: products.length,
                        itemBuilder: (context, index) {
                          final product = products[index];
                          return Card(
                            child: InkWell(
                              onTap: () => _add(product),
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(product.name,
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis),
                                    Text(
                                        '${product.totalUnits} ${product.baseUnit}',
                                        style: const TextStyle(fontSize: 11)),
                                    Text(money(product.activePackagePrice),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
              Expanded(
                flex: 2,
                child: Container(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: Column(
                    children: [
                      Expanded(
                        child: ListView.builder(
                          itemCount: provider.cart.length,
                          itemBuilder: (context, index) {
                            final item = provider.cart[index];
                            return ListTile(
                              title: Text(item.product.name),
                              subtitle: Text(
                                  '${item.quantity} ${item.unit} × ${money(item.unitPrice)}'),
                              trailing: IconButton(
                                  icon: const Icon(Icons.delete),
                                  onPressed: () =>
                                      provider.removeCartItem(index)),
                            );
                          },
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text('الإجمالي: ${money(total)}'),
                            Text('العميل: ${customer?.name ?? 'عميل نقدي'}'),
                            DropdownButtonFormField<String>(
                              initialValue: payment,
                              decoration: fieldDecoration('طريقة الدفع'),
                              items: PosService.paymentMethods
                                  .map((method) => DropdownMenuItem(
                                      value: method, child: Text(method)))
                                  .toList(),
                              onChanged: (value) =>
                                  setState(() => payment = value ?? 'نقدي'),
                            ),
                            AppButton(
                                label: 'إتمام البيع',
                                icon: Icons.payment,
                                onPressed:
                                    provider.cart.isEmpty ? null : _checkout),
                            AppButton(
                                label: 'تفريغ السلة',
                                outlined: true,
                                onPressed: provider.clearCart),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _scanBarcode() async {
    var handled = false;
    final code = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('مسح الباركود')),
          body: MobileScanner(
            onDetect: (capture) {
              if (handled) return;
              for (final barcode in capture.barcodes) {
                final value = barcode.rawValue;
                if (value != null && value.isNotEmpty) {
                  handled = true;
                  Navigator.pop(context, value);
                  return;
                }
              }
            },
          ),
        ),
      ),
    );
    if (code == null || !mounted) return;
    final product = await context.read<AppProvider>().products.byBarcode(code);
    if (!mounted) return;
    if (product == null) {
      showMessage(context, 'لا يوجد صنف بالباركود $code', error: true);
      return;
    }
    await _add(product);
  }

  Future<void> _addToWaitlist(Product product) async {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('إشعار عند توفر ${product.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(controller: nameController, label: 'اسم العميل'),
            AppTextField(
                controller: phoneController,
                label: 'الهاتف',
                keyboardType: TextInputType.phone),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('إضافة'))
        ],
      ),
    );
    final name = nameController.text.trim();
    final phone = phoneController.text.trim();
    nameController.dispose();
    phoneController.dispose();
    if (confirmed != true || !mounted) return;
    if (name.isEmpty || phone.isEmpty) {
      showMessage(context, 'أدخل اسم العميل والهاتف', error: true);
      return;
    }
    try {
      await context.read<AppProvider>().pos.addToWaitlist(
          customerName: name,
          phone: phone,
          productId: product.id,
          productName: product.name);
      if (mounted) showMessage(context, 'تمت الإضافة إلى قائمة الانتظار');
    } catch (error) {
      if (mounted) showMessage(context, error.toString(), error: true);
    }
  }

  Future<void> _add(Product product) async {
    if (product.totalUnits <= 0) {
      await _addToWaitlist(product);
      return;
    }
    final unit = product.availableUnits().first;
    final quantity = await askText(context, product.name,
        initial: '1',
        label: 'الكمية ($unit)',
        keyboardType: TextInputType.number);
    if (quantity == null || number(quantity) <= 0 || !mounted) return;
    final selectedUnit = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('وحدة البيع'),
        content: DropdownButtonFormField<String>(
          initialValue: unit,
          decoration: fieldDecoration('الوحدة'),
          items: product
              .availableUnits()
              .map((item) => DropdownMenuItem(value: item, child: Text(item)))
              .toList(),
          onChanged: (value) => Navigator.pop(dialogContext, value),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('إلغاء'))
        ],
      ),
    );
    if (selectedUnit == null || !mounted) return;
    context
        .read<AppProvider>()
        .addToCart(CartItem.create(product, selectedUnit, number(quantity)));
  }

  Future<void> _checkout() async {
    final provider = context.read<AppProvider>();
    if (paid <= 0) paid = total;
    final paidController = TextEditingController(text: paid.toString());
    final discountController = TextEditingController(text: discount.toString());
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('إتمام البيع'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('العميل'),
                subtitle: Text(customer?.name ?? 'عميل نقدي'),
                onTap: () async {
                  final selected = await showDialog<Customer>(
                    context: dialogContext,
                    builder: (context) => CustomerPicker(
                        onSelected: (value) => Navigator.pop(context, value)),
                  );
                  if (selected != null) customer = selected;
                },
              ),
              ListTile(
                  title: Text('المطلوب: ${money(total)}'),
                  subtitle:
                      const Text('الباقي سيُسجّل كدين إذا كان العميل مختارًا')),
              AppTextField(
                controller: discountController,
                label: 'الخصم',
                keyboardType: TextInputType.number,
                onChanged: (value) => discount = number(value),
              ),
              AppTextField(
                controller: paidController,
                label: 'المدفوع',
                keyboardType: TextInputType.number,
                onChanged: (value) => paid = number(value),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('تأكيد')),
        ],
      ),
    );
    final paidValue = number(paidController.text);
    final discountValue = number(discountController.text);
    paidController.dispose();
    discountController.dispose();
    if (result != true || !mounted) return;
    paid = paidValue;
    discount = discountValue;
    final subtotal = provider.cartTotal;
    if (discount < 0 || discount > subtotal) {
      showMessage(context, 'قيمة الخصم غير صحيحة', error: true);
      return;
    }
    final approvalPercent = number(provider.shop['discount_approval_percent']);
    final discountPercent = subtotal == 0 ? 0 : discount / subtotal * 100;
    final role = provider.currentUser?.role;
    if (discountPercent > approvalPercent &&
        role != 'admin' &&
        role != 'manager') {
      showMessage(context, 'يتطلب هذا الخصم موافقة مدير', error: true);
      return;
    }
    try {
      final sale = await provider.pos.checkout(
        cart: List.of(provider.cart),
        user: provider.currentUser!,
        customerId: customer?.id,
        customerName: customer?.name ?? '',
        customerPhone: customer?.phone ?? '',
        paymentMethod: payment,
        discount: discount,
        taxPercent: number(provider.shop['tax_percent']),
        paidAmount: paid,
      );
      provider.clearCart();
      if (mounted)
        Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => ReceiptScreen(sale: sale)));
    } catch (error) {
      showMessage(context, error.toString(), error: true);
    }
  }
}

class CustomerPicker extends StatelessWidget {
  const CustomerPicker({super.key, required this.onSelected});
  final ValueChanged<Customer> onSelected;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 400,
      height: 400,
      child: FutureBuilder(
        future: context.read<AppProvider>().contacts.customers(''),
        builder: (context, snapshot) {
          if (snapshot.data == null)
            return const Center(child: CircularProgressIndicator());
          return ListView(
            children: [
              const ListTile(title: Text('عميل نقدي')),
              ...snapshot.data!.map((customer) => ListTile(
                  title: Text(customer.name),
                  subtitle: Text(customer.phone),
                  onTap: () => onSelected(customer))),
            ],
          );
        },
      ),
    );
  }
}
