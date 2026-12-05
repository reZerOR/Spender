import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<String?> readCheckInPrefsJson() async {
  final dir = await getApplicationDocumentsDirectory();
  final file = File(p.join(dir.path, 'v2_engagement_prefs.json'));
  if (!await file.exists()) return null;
  return file.readAsString();
}

Future<void> writeCheckInPrefsJson(String content) async {
  final dir = await getApplicationDocumentsDirectory();
  final file = File(p.join(dir.path, 'v2_engagement_prefs.json'));
  await file.writeAsString(content);
}
