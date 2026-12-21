import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/utils.dart';
import '../providers/app_provider.dart';
import '../widgets/common.dart';

class WaitlistScreen extends StatefulWidget {
  const WaitlistScreen({super.key});
  @override
  State<WaitlistScreen> createState() => _WaitlistScreenState();
}

class _WaitlistScreenState extends State<WaitlistScreen> {
  List<Map<String, dynamic>> rows = [];
  bool loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    final result = await context.read<AppProvider>().pos.waitlist();
    if (mounted)
      setState(() {
        rows = result;
        loading = false;
      });
  }

  Future<void> _markNotified(Map<String, dynamic> row) async {
    try {
      await context.read<AppProvider>().pos.markNotified(integer(row['id']));
      await _load();
    } catch (error) {
      if (mounted) showMessage(context, error.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return loading
        ? const Center(child: CircularProgressIndicator())
        : rows.isEmpty
            ? const EmptyState(message: 'قائمة الانتظار فارغة')
            : ListView.builder(
                itemCount: rows.length,
                itemBuilder: (context, index) {
                  final row = rows[index];
                  return ListTile(
                    title: Text(
                        '${row['product_name']} — ${row['customer_name']}'),
                    subtitle: Text(
                        '${row['phone']}\n${dateTimeText(row['created_at']?.toString())}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.notifications_active_outlined),
                      tooltip: 'تم التبليغ',
                      onPressed: () => _markNotified(row),
                    ),
                  );
                },
              );
  }
}
