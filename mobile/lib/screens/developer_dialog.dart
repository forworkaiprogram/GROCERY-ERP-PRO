import 'package:flutter/material.dart';

Future<void> showDeveloperDialog(BuildContext context) => showDialog(
    context: context,
    builder: (context) => AlertDialog(
            title: Text('عن المطوّر'),
            content: Text(
                'محمد مبروك الدربي\nالهاتف: 774194288\n\nمزرعتي بلس — نظام إدارة المتاجر الزراعية'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('إغلاق'))
            ]));
