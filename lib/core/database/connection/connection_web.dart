import 'package:drift/drift.dart';
// ignore: deprecated_member_use
import 'package:drift/web.dart';

QueryExecutor openAppConnection() {
  return WebDatabase('expense_track_db');
}
