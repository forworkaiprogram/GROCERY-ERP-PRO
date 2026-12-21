import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../widgets/common.dart';

class LicenseScreen extends StatefulWidget {
  const LicenseScreen({super.key});
  @override
  State<LicenseScreen> createState() => _LicenseScreenState();
}

class _LicenseScreenState extends State<LicenseScreen> {
  final code = TextEditingController();
  String status = '', fingerprint = '';
  bool loading = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final provider = context.read<AppProvider>();
    final values = await Future.wait([
      provider.license.statusText(),
      provider.license.deviceFingerprintHash()
    ]);
    if (mounted)
      setState(() {
        status = values[0];
        fingerprint = values[1];
      });
  }

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    return Scaffold(
        appBar: AppBar(title: const Text('الترخيص')),
        body: Center(
            child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Icon(Icons.verified_user_outlined,
                              size: 64,
                              color: Theme.of(context).colorScheme.primary),
                          const SizedBox(height: 16),
                          Text(status,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 20),
                          AppTextField(
                              controller: code,
                              label: 'رمز التفعيل AGRI-YYYY-XXXXXXXX'),
                          const SizedBox(height: 12),
                          AppButton(
                              label: loading ? 'جارٍ التفعيل...' : 'تفعيل سنة',
                              icon: Icons.key,
                              onPressed: loading
                                  ? null
                                  : () async {
                                      setState(() => loading = true);
                                      final result = await provider.license
                                          .activateWithCode(code.text);
                                      if (!mounted) return;
                                      setState(() => loading = false);
                                      showMessage(context, result.$2,
                                          error: !result.$1);
                                      if (result.$1) {
                                        code.clear();
                                        await _load();
                                        provider.refreshLicense();
                                      }
                                    }),
                          const SizedBox(height: 16),
                          Text('بصمة الجهاز: $fingerprint',
                              style: const TextStyle(fontSize: 11)),
                          const SizedBox(height: 16),
                          const Text('محمد مبروك الدربي — 774194288',
                              textAlign: TextAlign.center),
                        ])))));
  }
}
