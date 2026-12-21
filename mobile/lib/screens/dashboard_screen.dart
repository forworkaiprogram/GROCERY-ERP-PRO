import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/utils.dart';
import '../providers/app_provider.dart';
import '../widgets/common.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, double> stats = {};
  List<Map<String, dynamic>> chart = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final provider = context.read<AppProvider>();
    final values = await Future.wait(
        [provider.reports.dashboard(), provider.reports.salesLast7Days()]);
    if (mounted) {
      setState(() {
        stats = values[0] as Map<String, double>;
        chart = values[1] as List<Map<String, dynamic>>;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.7,
            children: [
              _stat('مبيعات اليوم', money(stats['sales_today'])),
              _stat('فواتير اليوم', '${stats['invoices_today']?.toInt() ?? 0}'),
              _stat('مبيعات الشهر', money(stats['sales_month'])),
              _stat('أرباح اليوم', money(stats['profit_today'])),
              _stat('ديون العملاء', money(stats['debts'])),
              _stat('ذمم الموردين', money(stats['suppliers'])),
            ],
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'المخزون والمنبهات',
            child: Wrap(
              spacing: 8,
              children: [
                Chip(
                    label: Text(
                        'مخزون منخفض: ${stats['low_stock']?.toInt() ?? 0}')),
                Chip(
                    label: Text(
                        'قريب الانتهاء: ${stats['expiring']?.toInt() ?? 0}')),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'مبيعات آخر 7 أيام',
            child: SizedBox(
              height: 180,
              child: chart.isEmpty
                  ? const EmptyState(message: 'لا توجد مبيعات')
                  : LineChart(
                      LineChartData(
                        gridData: const FlGridData(show: false),
                        titlesData: const FlTitlesData(show: false),
                        lineBarsData: [
                          LineChartBarData(
                            spots: [
                              for (var i = 0; i < chart.length; i++)
                                FlSpot(i.toDouble(), number(chart[i]['value'])),
                            ],
                            isCurved: true,
                            color: Colors.green,
                          ),
                        ],
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'الوردية',
            child: FutureBuilder(
              future: provider.shifts.openShift(provider.currentUser!.id),
              builder: (context, snapshot) {
                final shift = snapshot.data;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      shift == null
                          ? 'لا توجد وردية مفتوحة'
                          : 'الوردية #${shift.id} — افتتحت ${dateTimeText(shift.startedAt)}',
                    ),
                    const SizedBox(height: 8),
                    AppButton(
                      label: shift == null ? 'فتح وردية' : 'إغلاق وردية',
                      icon: shift == null ? Icons.play_arrow : Icons.stop,
                      onPressed: shift == null
                          ? _openShift
                          : () => _closeShift(shift.id),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label, style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 6),
            Text(value,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Future<void> _openShift() async {
    final amount = await askText(context, 'رصيد الافتتاح',
        label: 'المبلغ النقدي', keyboardType: TextInputType.number);
    if (amount == null || !mounted) return;
    try {
      final provider = context.read<AppProvider>();
      await provider.shifts.open(provider.currentUser!.id,
          provider.currentUser!.username, number(amount));
      await _load();
    } catch (error) {
      showMessage(context, error.toString(), error: true);
    }
  }

  Future<void> _closeShift(int id) async {
    final amount = await askText(context, 'النقدية الفعلية',
        label: 'المبلغ', keyboardType: TextInputType.number);
    if (amount == null || !mounted) return;
    try {
      final provider = context.read<AppProvider>();
      await provider.shifts
          .close(id, number(amount), '', provider.currentUser!);
      await _load();
    } catch (error) {
      showMessage(context, error.toString(), error: true);
    }
  }
}
