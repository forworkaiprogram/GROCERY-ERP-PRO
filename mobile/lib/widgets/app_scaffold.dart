import 'package:flutter/material.dart';

class AppScaffold extends StatelessWidget {
  const AppScaffold(
      {super.key,
      required this.title,
      required this.body,
      this.actions,
      this.floatingActionButton,
      this.drawer});
  final String title;
  final Widget body;
  final List<Widget>? actions;
  final Widget? floatingActionButton, drawer;
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: Text(title), centerTitle: true, actions: actions),
      drawer: drawer,
      floatingActionButton: floatingActionButton,
      body: Column(children: [
        Expanded(child: body),
        Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 4),
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: const Text('محمد مبروك الدربي — 774194288 | مزرعتي بلس',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 11)))
      ]));
}
