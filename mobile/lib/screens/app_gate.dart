import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import 'login_screen.dart';
import 'license_screen.dart';
import 'main_shell.dart';

class AppGate extends StatelessWidget {
  const AppGate({super.key});
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    if (!provider.initialized)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (provider.currentUser == null) return const LoginScreen();
    return FutureBuilder<bool>(
        future: provider.license.isLocked(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done)
            return const Scaffold(
                body: Center(child: CircularProgressIndicator()));
          return snapshot.data == true
              ? const LicenseScreen()
              : const MainShell();
        });
  }
}
