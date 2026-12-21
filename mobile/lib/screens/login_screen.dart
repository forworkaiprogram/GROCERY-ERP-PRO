import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../widgets/common.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final username = TextEditingController(text: 'admin');
  final password = TextEditingController(text: 'admin123');
  bool loading = false;
  @override
  void dispose() {
    username.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      body: Center(
          child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.agriculture,
                        size: 72, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(height: 12),
                    Text('مزرعتي بلس',
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 24),
                    AppTextField(controller: username, label: 'اسم المستخدم'),
                    const SizedBox(height: 12),
                    AppTextField(
                        controller: password,
                        label: 'كلمة المرور',
                        obscureText: true),
                    const SizedBox(height: 20),
                    AppButton(
                        label: loading ? 'جارٍ الدخول...' : 'تسجيل الدخول',
                        icon: Icons.login,
                        onPressed: loading
                            ? null
                            : () async {
                                setState(() => loading = true);
                                final ok = await context
                                    .read<AppProvider>()
                                    .login(username.text, password.text);
                                if (!mounted) return;
                                setState(() => loading = false);
                                if (!ok)
                                  showMessage(
                                      context, 'بيانات الدخول غير صحيحة',
                                      error: true);
                              }),
                    const SizedBox(height: 12),
                    Text('الدخول الافتراضي: admin / admin123',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey))
                  ])))));
}
