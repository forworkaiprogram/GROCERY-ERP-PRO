import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:intl/intl.dart';

String money(num? value) => NumberFormat('#,##0.00').format(value ?? 0);
double number(Object? value) => value is num
    ? value.toDouble()
    : double.tryParse(value?.toString() ?? '') ?? 0;
int integer(Object? value) =>
    value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? 0;
String isoDate(DateTime value) => value.toIso8601String();
String dayKey(DateTime value) => DateFormat('yyyy-MM-dd').format(value);
String dateTimeText(String? value) {
  if (value == null || value.isEmpty) return '';
  final parsed = DateTime.tryParse(value);
  return parsed == null
      ? value
      : DateFormat('yyyy-MM-dd hh:mm a').format(parsed.toLocal());
}

String sha256Text(String value) =>
    sha256.convert(utf8.encode(value)).toString();

String pbkdf2(String password, String salt, {int iterations = 10000}) {
  final block = Hmac(sha256, utf8.encode(password))
      .convert(utf8.encode(salt) + [0, 0, 0, 1])
      .bytes;
  var result = List<int>.from(block);
  var current = block;
  for (var i = 1; i < iterations; i++) {
    current = Hmac(sha256, utf8.encode(password)).convert(current).bytes;
    for (var j = 0; j < result.length; j++) result[j] ^= current[j];
  }
  return base64.encode(result);
}

String normalizePhone(String value) {
  var digits = value.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('00')) digits = digits.substring(2);
  if (digits.startsWith('0')) digits = digits.substring(1);
  if (digits.length == 9 && digits.startsWith('7')) digits = '967$digits';
  return digits;
}

String csvCell(Object? value) =>
    '"${(value?.toString() ?? '').replaceAll('"', '""')}"';
String csvLine(List<Object?> values) => values.map(csvCell).join(',');
