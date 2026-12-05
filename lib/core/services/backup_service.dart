import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../database/daos/backup_dao.dart';

class BackupService {
  BackupService(this._backupDao);

  final BackupDao _backupDao;

  Future<void> exportAndShareJson() async {
    final snapshot = await _backupDao.exportSnapshot();
    final encoded = const JsonEncoder.withIndent('  ').convert(snapshot);
    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final bytes = utf8.encode(encoded);

    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            bytes,
            name: 'spendar_backup_$stamp.json',
            mimeType: 'application/json',
          ),
        ],
        subject: 'Spendar Backup ($stamp)',
      ),
    );
  }

  Future<(Map<String, dynamic>, BackupPreview)?> pickBackupFile() async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (picked == null) return null;
    final bytes = await picked.readAsBytes();

    final raw = utf8.decode(bytes);
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Backup file must be a JSON object.');
    }
    final preview = _backupDao.parsePreview(decoded);
    return (decoded, preview);
  }

  Future<void> restore(Map<String, dynamic> data) {
    return _backupDao.restoreSnapshot(data);
  }
}
