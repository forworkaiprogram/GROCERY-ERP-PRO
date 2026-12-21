import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../core/utils.dart';
import '../providers/app_provider.dart';
import '../widgets/common.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final labels = {
    'sales': 'المبيعات',
    'inventory': 'المخزون',
    'low_stock': 'المخزون المنخفض',
    'expiry': 'قريب الانتهاء',
    'debtors': 'المدينون',
    'profits': 'الأرباح',
    'purchases': 'المشتريات',
    'returns': 'المرتجعات',
    'movement': 'حركة المخزون',
    'top': 'الأكثر مبيعًا',
    'cashiers': 'مبيعات الكاشير',
    'shifts': 'الورديات'
  };
  String type = 'sales';
  DateTime? from;
  DateTime? to;
  List<Map<String, dynamic>> rows = [];
  List<String> headers = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await context.read<AppProvider>().reports.report(type,
        from: from == null ? null : DateFormat('yyyy-MM-dd').format(from!),
        to: to == null ? null : DateFormat('yyyy-MM-dd').format(to!));
    if (mounted)
      setState(() {
        rows = result;
        headers = result.isEmpty ? <String>[] : result.first.keys.toList();
      });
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
                child: DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: fieldDecoration('التقرير'),
                  items: labels.entries
                      .map((entry) => DropdownMenuItem(
                          value: entry.key, child: Text(entry.value)))
                      .toList(),
                  onChanged: (value) {
                    setState(() => type = value ?? 'sales');
                    _load();
                  },
                ),
              ),
              IconButton(
                  icon: const Icon(Icons.file_download_outlined),
                  onPressed: () => _export('csv')),
              IconButton(
                  icon: const Icon(Icons.table_view_outlined),
                  onPressed: () => _export('excel')),
              IconButton(
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  onPressed: () => _export('pdf')),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.date_range),
                label: Text(from == null
                    ? 'من التاريخ'
                    : DateFormat('yyyy-MM-dd').format(from!)),
                onPressed: () => _pickDate(true),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.event),
                label: Text(to == null
                    ? 'إلى التاريخ'
                    : DateFormat('yyyy-MM-dd').format(to!)),
                onPressed: () => _pickDate(false),
              ),
              const Spacer(),
              TextButton.icon(
                icon: const Icon(Icons.account_balance_wallet_outlined),
                label: const Text('الزكاة'),
                onPressed: _showZakat,
              ),
            ],
          ),
        ),
        Expanded(
          child: rows.isEmpty
              ? const EmptyState(message: 'لا توجد بيانات')
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: headers
                        .map((header) => DataColumn(label: Text(header)))
                        .toList(),
                    rows: rows
                        .map((row) => DataRow(
                            cells: headers
                                .map((header) => DataCell(
                                    Text(row[header]?.toString() ?? '')))
                                .toList()))
                        .toList(),
                  ),
                ),
        ),
      ],
    );
  }

  Future<void> _pickDate(bool start) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: start ? from ?? DateTime.now() : to ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2999),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (start) {
        from = picked;
      } else {
        to = picked;
      }
    });
    await _load();
  }

  Future<void> _showZakat() async {
    final salesController = TextEditingController();
    final goldController = TextEditingController();
    final rateController = TextEditingController(text: '2.5');
    final values = await showDialog<List<double>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حساب الزكاة'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(
                controller: salesController,
                label: 'المبيعات الخاضعة',
                keyboardType: TextInputType.number),
            AppTextField(
                controller: goldController,
                label: 'سعر جرام الذهب',
                keyboardType: TextInputType.number),
            AppTextField(
                controller: rateController,
                label: 'نسبة زكاة المبيعات',
                keyboardType: TextInputType.number),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, [
                    number(salesController.text),
                    number(goldController.text),
                    number(rateController.text),
                  ]),
              child: const Text('احسب')),
        ],
      ),
    );
    final sales = values == null ? 0.0 : values[0];
    final gold = values == null ? 0.0 : values[1];
    final rate = values == null ? 0.0 : values[2];
    salesController.dispose();
    goldController.dispose();
    rateController.dispose();
    if (values == null || !mounted) return;
    if (gold <= 0 || rate < 0) {
      showMessage(context, 'أدخل سعر ذهب ونسبة صحيحة', error: true);
      return;
    }
    try {
      final result = await context
          .read<AppProvider>()
          .reports
          .zakat(sales: sales, goldPerGram: gold, salesRate: rate);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('نتيجة حساب الزكاة'),
          content: Text('زكاة المبيعات: ${money(result['sales_zakat'])}\\n'
              'وعاء الأصول: ${money(result['assets'])}\\n'
              'النصاب: ${money(result['nisab'])}\\n'
              'زكاة الأصول: ${money(result['assets_zakat'])}'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('إغلاق'))
          ],
        ),
      );
    } catch (error) {
      if (mounted) showMessage(context, error.toString(), error: true);
    }
  }

  Future<void> _export(String format) async {
    final provider = context.read<AppProvider>();
    try {
      final data = rows
          .map((row) => headers.map((header) => row[header]).toList())
          .toList();
      if (format == 'csv') {
        final file =
            await provider.exports.saveCsv('report_$type', headers, data);
        await provider.exports.shareFile(file);
      }
      if (format == 'excel') {
        final file = await provider.exports
            .saveExcel('report_$type', 'التقرير', headers, data);
        await provider.exports.shareFile(file);
      }
      if (format == 'pdf') {
        await provider.exports.sharePdf(
            labels[type]!,
            headers,
            rows
                .map((row) => headers
                    .map((header) => row[header]?.toString() ?? '')
                    .toList())
                .toList());
      }
    } catch (error) {
      showMessage(context, error.toString(), error: true);
    }
  }
}
