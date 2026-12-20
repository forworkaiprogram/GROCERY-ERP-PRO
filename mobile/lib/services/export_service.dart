import 'dart:io';
import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../core/utils.dart';

class ExportService {
  Future<File> saveCsv(
      String name, List<String> headers, List<List<Object?>> rows) async {
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/$name.csv');
    final buffer = StringBuffer('\uFEFF${csvLine(headers)}\n');
    for (final row in rows) buffer.writeln(csvLine(row));
    await file.writeAsString(buffer.toString(), flush: true);
    return file;
  }

  Future<File> saveExcel(String name, String sheetName, List<String> headers,
      List<List<Object?>> rows) async {
    final excel = Excel.createExcel();
    final sheet = excel[sheetName];
    sheet.appendRow(headers.map((header) => TextCellValue(header)).toList());
    for (final row in rows)
      sheet.appendRow(
          row.map((value) => TextCellValue(value?.toString() ?? '')).toList());
    final bytes = excel.save();
    if (bytes == null) throw StateError('تعذر إنشاء ملف Excel');
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/$name.xlsx');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  Future<Uint8List> pdfBytes(
      String title, List<String> headers, List<List<Object?>> rows) async {
    final regularFont =
        pw.Font.ttf(await rootBundle.load('assets/fonts/Tajawal-Regular.ttf'));
    final boldFont =
        pw.Font.ttf(await rootBundle.load('assets/fonts/Tajawal-Bold.ttf'));
    final document = pw.Document();
    document.addPage(pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        build: (context) => [
              pw.Text(title,
                  style: pw.TextStyle(
                      font: boldFont,
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 16),
              pw.Table.fromTextArray(
                  headers: headers,
                  data: rows
                      .map((row) =>
                          row.map((value) => value?.toString() ?? '').toList())
                      .toList(),
                  headerStyle: pw.TextStyle(
                      font: boldFont, fontWeight: pw.FontWeight.bold),
                  cellStyle: pw.TextStyle(font: regularFont),
                  cellAlignment: pw.Alignment.centerRight)
            ]));
    return document.save();
  }

  Future<void> shareFile(File file) => Share.shareXFiles([XFile(file.path)]);
  Future<void> sharePdf(
      String title, List<String> headers, List<List<Object?>> rows,
      {String name = 'report.pdf'}) async {
    final bytes = await pdfBytes(title, headers, rows);
    await Printing.sharePdf(bytes: bytes, filename: name);
  }

  Future<void> shareText(String text, {String subject = 'مزرعتي بلس'}) =>
      Share.share(text, subject: subject);
}
