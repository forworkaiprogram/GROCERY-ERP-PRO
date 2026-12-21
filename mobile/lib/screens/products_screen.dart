import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/utils.dart';
import '../models/product.dart';
import '../providers/app_provider.dart';
import '../widgets/common.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});
  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final search = TextEditingController();
  List<Product> items = [];
  bool lowOnly = false;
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
    final result = await context.read<AppProvider>().products.search(
          search.text,
          includeInactive: true,
          lowStock: lowOnly,
        );
    if (mounted)
      setState(() {
        items = result;
        loading = false;
      });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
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
                icon: Icon(
                    lowOnly ? Icons.filter_alt : Icons.filter_alt_outlined),
                onPressed: () {
                  setState(() => lowOnly = !lowOnly);
                  _load();
                },
              ),
              IconButton(icon: const Icon(Icons.add), onPressed: () => _edit()),
            ],
          ),
        ),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : items.isEmpty
                  ? const EmptyState(message: 'لا توجد منتجات')
                  : ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final product = items[index];
                        return ListTile(
                          leading: CircleAvatar(
                              child: Text(product.name.characters.first)),
                          title: Text(product.name),
                          subtitle: Text(
                              '${product.code} | المخزون: ${product.totalUnits} ${product.baseUnit} | ${money(product.salePrice)}'),
                          trailing: PopupMenuButton<String>(
                            onSelected: (value) async {
                              if (value == 'edit') await _edit(product);
                              if (value == 'delete') await _delete(product);
                              if (value == 'toggle') {
                                await provider.products
                                    .setActive(product.id, !product.isActive);
                              }
                              await _load();
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(
                                  value: 'edit', child: Text('تعديل')),
                              PopupMenuItem(
                                  value: 'toggle', child: Text('تفعيل/إيقاف')),
                              PopupMenuItem(
                                  value: 'delete', child: Text('حذف')),
                            ],
                          ),
                          onTap: () => _edit(product),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  Future<void> _edit([Product? product]) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => ProductForm(product: product),
    );
    if (result == true) await _load();
  }

  Future<void> _delete(Product product) async {
    if (!await confirmDialog(context, 'حذف الصنف', product.name)) return;
    try {
      await context.read<AppProvider>().products.deleteProduct(product.id);
      await _load();
    } catch (error) {
      showMessage(context, error.toString(), error: true);
    }
  }
}

class ProductForm extends StatefulWidget {
  const ProductForm({super.key, this.product});
  final Product? product;
  @override
  State<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<ProductForm> {
  late final Product p = widget.product ?? const Product();
  late final Map<String, TextEditingController> controllers;
  String baseUnit = 'قطعة';
  String productType = 'بذور';
  String category = 'خضروات';

  @override
  void initState() {
    super.initState();
    controllers = {
      for (final entry in p.toMap().entries)
        entry.key: TextEditingController(text: entry.value?.toString() ?? ''),
    };
    baseUnit = p.baseUnit;
    productType = p.productType.isEmpty ? 'بذور' : p.productType;
    category = p.category.isEmpty ? 'خضروات' : p.category;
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
    return AlertDialog(
      title: Text(widget.product == null ? 'صنف جديد' : 'تعديل الصنف'),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Column(
            children: [
              _section('البيانات الأساسية', [
                _field('name', 'الاسم'),
                _field('code', 'الكود', enabled: false),
                _field('barcode', 'الباركود'),
                _field('description', 'الوصف', lines: 2),
              ]),
              _section('التصنيف والوحدة', [
                _dropdown(
                    'نوع الصنف',
                    productType,
                    (value) => setState(() => productType = value!),
                    ['بذور', 'شتلات', 'أسمدة', 'مبيدات', 'أدوات', 'أعلاف']),
                _dropdown('التصنيف', category,
                    (value) => setState(() => category = value!), [
                  'خضروات',
                  'فواكه',
                  'حبوب',
                  'مستلزمات ري',
                  'مستلزمات عامة'
                ]),
                _dropdown(
                    'الوحدة الأساسية',
                    baseUnit,
                    (value) => setState(() => baseUnit = value!),
                    Product.saleUnits),
                _field('units_per_package', 'وحدات العبوة'),
                _field('weight_per_unit', 'وزن/معامل الوحدة'),
                _field('carton_units', 'وحدات الكرتون'),
                _field('units_per_pack', 'وحدات الباقة'),
              ]),
              _section('الأسعار', [
                _field('purchase_price', 'سعر الشراء'),
                _field('sale_price', 'سعر البيع'),
                _field('offer_price', 'سعر العرض'),
                _field('offer_start', 'بداية العرض (YYYY-MM-DD)'),
                _field('offer_end', 'نهاية العرض (YYYY-MM-DD)'),
                _field('discount_percent', 'نسبة الخصم'),
              ]),
              _section('المخزون', [
                _field('packages_count', 'عدد الكراتين'),
                _field('loose_packages', 'العبوات المفتوحة'),
                _field('loose_units', 'الوحدات المفتوحة'),
                _field('reorder_level', 'حد إعادة الطلب'),
                _field('expiry_date', 'تاريخ الانتهاء'),
                _field('batch_number', 'رقم الدفعة'),
              ]),
            ],
          ),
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

  Widget _section(String title, List<Widget> children) {
    return SectionCard(title: title, child: Column(children: children));
  }

  Widget _field(String key, String label,
      {bool enabled = true, int lines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppTextField(
        controller: controllers[key]!,
        label: label,
        enabled: enabled,
        maxLines: lines,
        keyboardType: key.contains('price') ||
                key.contains('percent') ||
                key.contains('units') ||
                key.contains('count') ||
                key.contains('level')
            ? TextInputType.number
            : null,
      ),
    );
  }

  Widget _dropdown(String label, String value, ValueChanged<String?> onChanged,
      List<String> values) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DropdownButtonFormField<String>(
        initialValue: value,
        decoration: fieldDecoration(label),
        items: values
            .map((item) => DropdownMenuItem(value: item, child: Text(item)))
            .toList(),
        onChanged: onChanged,
      ),
    );
  }

  Future<void> _save() async {
    final provider = context.read<AppProvider>();
    try {
      final product = Product(
        id: p.id,
        code: p.code,
        name: controllers['name']!.text,
        barcode: controllers['barcode']!.text,
        category: category,
        productType: productType,
        description: controllers['description']!.text,
        packagesCount: integer(controllers['packages_count']!.text),
        loosePackages: integer(controllers['loose_packages']!.text),
        looseUnits: number(controllers['loose_units']!.text),
        totalUnits: p.totalUnits,
        unitsPerPackage:
            integer(controllers['units_per_package']!.text).clamp(1, 1000000),
        weightPerUnit: number(controllers['weight_per_unit']!.text),
        baseUnit: baseUnit,
        cartonUnits:
            integer(controllers['carton_units']!.text).clamp(1, 1000000),
        unitsPerPack:
            integer(controllers['units_per_pack']!.text).clamp(1, 1000000),
        purchasePrice: number(controllers['purchase_price']!.text),
        salePrice: number(controllers['sale_price']!.text),
        offerPrice: number(controllers['offer_price']!.text),
        discountPercent: number(controllers['discount_percent']!.text),
        reorderLevel: number(controllers['reorder_level']!.text),
        expiryDate: controllers['expiry_date']!.text,
        batchNumber: controllers['batch_number']!.text,
        offerStart: controllers['offer_start']!.text,
        offerEnd: controllers['offer_end']!.text,
        isActive: p.isActive,
      );
      await provider.products.saveProduct(product, originalCode: p.code);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      showMessage(context, error.toString(), error: true);
    }
  }
}
