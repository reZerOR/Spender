import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<String?> saveReceiptBytes(List<int> bytes, String ext) async {
  final dir = await getApplicationDocumentsDirectory();
  final receiptsDir = Directory(p.join(dir.path, 'receipts'));
  if (!await receiptsDir.exists()) {
    await receiptsDir.create(recursive: true);
  }
  final safeExt = ext.startsWith('.') ? ext : '.$ext';
  final relName =
      'receipts/rcpt_${DateTime.now().millisecondsSinceEpoch}$safeExt';
  final file = File(p.join(dir.path, relName));
  await file.writeAsBytes(bytes, flush: true);
  return relName;
}

Future<void> deleteReceiptFile(String? relativePath) async {
  if (relativePath == null || relativePath.isEmpty) return;
  try {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, relativePath));
    if (await file.exists()) {
      await file.delete();
    }
  } catch (_) {}
}

Future<ImageProvider?> loadReceiptImage(String? relativePath) async {
  if (relativePath == null || relativePath.isEmpty) return null;
  try {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, relativePath));
    if (await file.exists()) {
      return FileImage(file);
    }
  } catch (_) {}
  return null;
}
