import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'database_service.dart';

class BackupService {
  BackupService(this.db);
  final DatabaseService db;
  Future<File> createBackup() async {
    final data = await db.exportAll();
    final directory = await getTemporaryDirectory();
    final file = File(
        '${directory.path}/mazraati_backup_${DateTime.now().millisecondsSinceEpoch}.json');
    await file.writeAsString(jsonEncode(data), flush: true);
    return file;
  }

  Future<void> shareBackup() async {
    final file = await createBackup();
    await Share.shareXFiles([XFile(file.path)],
        text: 'نسخة احتياطية — مزرعتي بلس');
  }

  Future<void> restoreBackup() async {
    final result = await FilePicker.platform
        .pickFiles(type: FileType.custom, allowedExtensions: ['json']);
    if (result == null || result.files.single.path == null) return;
    final file = File(result.files.single.path!);
    final data = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    if (!data.containsKey('products') || !data.containsKey('sales'))
      throw StateError('ملف النسخة غير صحيح');
    await db.restoreAll(data);
  }
}
