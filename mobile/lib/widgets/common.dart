import 'package:flutter/material.dart';
import '../core/utils.dart';

InputDecoration fieldDecoration(String label, {String? hint, Widget? suffix}) =>
    InputDecoration(
        labelText: label,
        hintText: hint,
        suffix: suffix,
        border: const OutlineInputBorder(),
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10));

class AppTextField extends StatelessWidget {
  const AppTextField(
      {super.key,
      required this.controller,
      required this.label,
      this.hint,
      this.keyboardType,
      this.obscureText = false,
      this.enabled = true,
      this.maxLines = 1,
      this.onChanged,
      this.suffix});
  final TextEditingController controller;
  final String label;
  final String? hint;
  final TextInputType? keyboardType;
  final bool obscureText, enabled;
  final int maxLines;
  final ValueChanged<String>? onChanged;
  final Widget? suffix;
  @override
  Widget build(BuildContext context) => TextField(
      controller: controller,
      decoration: fieldDecoration(label, hint: hint, suffix: suffix),
      keyboardType: keyboardType,
      obscureText: obscureText,
      enabled: enabled,
      maxLines: maxLines,
      onChanged: onChanged,
      textDirection: TextDirection.rtl);
}

class AppButton extends StatelessWidget {
  const AppButton(
      {super.key,
      required this.label,
      required this.onPressed,
      this.icon,
      this.color,
      this.outlined = false});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? color;
  final bool outlined;
  @override
  Widget build(BuildContext context) => outlined
      ? OutlinedButton.icon(
          onPressed: onPressed,
          icon: icon == null ? const SizedBox.shrink() : Icon(icon),
          label: Text(label),
          style: OutlinedButton.styleFrom(foregroundColor: color))
      : FilledButton.icon(
          onPressed: onPressed,
          icon: icon == null ? const SizedBox.shrink() : Icon(icon),
          label: Text(label),
          style: FilledButton.styleFrom(backgroundColor: color));
}

class SectionCard extends StatelessWidget {
  const SectionCard(
      {super.key, required this.title, required this.child, this.actions});
  final String title;
  final Widget child;
  final List<Widget>? actions;
  @override
  Widget build(BuildContext context) => Card(
      child: Padding(
          padding: const EdgeInsets.all(12),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(
                  child: Text(title,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold))),
              ...?actions
            ]),
            const SizedBox(height: 10),
            child
          ])));
}

class EmptyState extends StatelessWidget {
  const EmptyState(
      {super.key, required this.message, this.icon = Icons.inbox_outlined});
  final String message;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 48, color: Colors.grey),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center)
      ]));
}

class MoneyText extends StatelessWidget {
  const MoneyText(this.value, {super.key, this.style});
  final num? value;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) =>
      Text(money(value), style: style, textDirection: TextDirection.ltr);
}

Future<void> showMessage(BuildContext context, String message,
    {bool error = false}) async {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(
      content: Text(message), backgroundColor: error ? Colors.red : null));
}

Future<bool> confirmDialog(BuildContext context, String title, String message,
        {String confirm = 'تأكيد'}) async =>
    (await showDialog<bool>(
        context: context,
        builder: (context) =>
            AlertDialog(title: Text(title), content: Text(message), actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('إلغاء')),
              FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(confirm))
            ]))) ??
    false;
Future<String?> askText(BuildContext context, String title,
    {String initial = '',
    String label = 'النص',
    TextInputType? keyboardType}) async {
  final controller = TextEditingController(text: initial);
  final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
              title: Text(title),
              content: AppTextField(
                  controller: controller,
                  label: label,
                  keyboardType: keyboardType),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('إلغاء')),
                FilledButton(
                    onPressed: () => Navigator.pop(context, controller.text),
                    child: const Text('حفظ'))
              ]));
  controller.dispose();
  return result;
}

class SearchField extends StatelessWidget {
  const SearchField(
      {super.key,
      required this.controller,
      required this.onChanged,
      this.hint = 'بحث...'});
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String hint;
  @override
  Widget build(BuildContext context) => TextField(
      controller: controller,
      onChanged: onChanged,
      decoration: fieldDecoration(hint, suffix: const Icon(Icons.search)),
      textDirection: TextDirection.rtl);
}
