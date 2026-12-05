import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../database/daos/ledger_dao.dart';
import '../utils/money_formatter.dart';

class CsvExportService {
  const CsvExportService._();

  static Future<void> exportAndShare({
    required List<TxWithDetails> items,
    required String currencyCode,
    required int decimalDigits,
  }) async {
    final rows = <List<dynamic>>[
      [
        'ID',
        'Date',
        'Type',
        'Amount ($currencyCode)',
        'Wallet',
        'To Wallet',
        'Category',
        'Person',
        'Skip Wallet',
        'Due Date',
        'Tags',
        'Note',
      ],
    ];

    final dateFmt = DateFormat('yyyy-MM-dd HH:mm');
    final dueFmt = DateFormat('yyyy-MM-dd');

    for (final item in items) {
      final tx = item.transaction;
      rows.add([
        tx.id,
        dateFmt.format(tx.occurredAt),
        item.txType.label,
        MoneyFormatter.toEditableString(
          tx.amount,
          decimalDigits: decimalDigits,
        ),
        item.wallet?.name ?? '',
        item.toWallet?.name ?? '',
        item.category?.name ?? '',
        item.person?.name ?? '',
        tx.skipWallet ? 'Yes' : 'No',
        tx.dueDate != null ? dueFmt.format(tx.dueDate!) : '',
        item.tags.map((t) => t.name).join(', '),
        tx.note ?? '',
      ]);
    }

    final csvData = const CsvEncoder().convert(rows);
    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final bytes = utf8.encode(csvData);

    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            bytes,
            name: 'spendar_export_$stamp.csv',
            mimeType: 'text/csv',
          ),
        ],
        subject: 'Spendar CSV Export ($stamp)',
      ),
    );
  }
}
