import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../database/daos/analytics_dao.dart';
import '../database/daos/ledger_dao.dart';
import '../database/tables/enums.dart';
import '../utils/money_formatter.dart';

class PdfStatementService {
  const PdfStatementService._();

  /// Generates a clean A4 monthly PDF statement and triggers system share/save.
  /// Uses currencyCode (ASCII, e.g. BDT) so built-in PDF Helvetica never renders
  /// missing-glyph boxes for regional currency symbols.
  static Future<void> exportMonthlyStatement({
    required DateTime periodStart,
    required String currencyCode,
    required int decimalDigits,
    required PeriodAnalytics analytics,
    required List<TxWithDetails> transactions,
    MonthlyInsights? insights,
  }) async {
    final doc = pw.Document();
    final monthTitle = DateFormat('MMMM yyyy').format(periodStart);
    final generatedAt = DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now());

    String fmt(int minor, {bool plus = false}) => MoneyFormatter.format(
      minor,
      symbol: currencyCode,
      decimalDigits: decimalDigits,
      showPlusSign: plus,
    );

    final totalExpense = analytics.summary.totalExpense;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Spendar Statement',
                    style: pw.TextStyle(
                      fontSize: 22,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    monthTitle,
                    style: const pw.TextStyle(
                      fontSize: 13,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Currency: $currencyCode',
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.grey700,
                    ),
                  ),
                  pw.Text(
                    'Generated: $generatedAt',
                    style: const pw.TextStyle(
                      fontSize: 9,
                      color: PdfColors.grey600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: pw.BorderRadius.circular(6),
              border: pw.Border.all(color: PdfColors.grey300),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _metricCell('Total Income', fmt(analytics.summary.totalIncome)),
                _metricCell('Total Expense', fmt(totalExpense)),
                _metricCell(
                  'Net Savings',
                  fmt(analytics.summary.netSavings, plus: true),
                ),
                _metricCell(
                  'Savings Rate',
                  analytics.summary.totalIncome > 0
                      ? '${analytics.summary.savingsRate.toStringAsFixed(1)}%'
                      : '-',
                ),
              ],
            ),
          ),
          if (insights != null) ...[
            pw.SizedBox(height: 10),
            pw.Text(
              'Avg daily spend: ${fmt(insights.avgDailySpend)}  |  Projected month-end: ${fmt(insights.projectedMonthExpense)}',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey800),
            ),
          ],
          if (analytics.expenseBreakdown.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            pw.Text(
              'Expense Breakdown',
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontSize: 9.5,
                fontWeight: pw.FontWeight.bold,
              ),
              cellStyle: const pw.TextStyle(fontSize: 9.5),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.grey200,
              ),
              headers: ['Category', 'Count', 'Share', 'Total'],
              data: analytics.expenseBreakdown.map((item) {
                final share = totalExpense > 0
                    ? '${((item.totalAmount / totalExpense) * 100).toStringAsFixed(1)}%'
                    : '0%';
                return [
                  item.category.name,
                  item.transactionCount.toString(),
                  share,
                  fmt(item.totalAmount),
                ];
              }).toList(),
            ),
          ],
          pw.SizedBox(height: 18),
          pw.Text(
            'Transactions (${transactions.length})',
            style: pw.TextStyle(
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 6),
          if (transactions.isEmpty)
            pw.Text(
              'No transactions recorded in this period.',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
            )
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
              ),
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.grey200,
              ),
              headers: ['Date', 'Type', 'Details', 'Wallet', 'Amount'],
              data: transactions.map((item) {
                final tx = item.transaction;
                final detail = item.person?.name ??
                    item.category?.name ??
                    item.txType.label;
                final note = (tx.note != null && tx.note!.isNotEmpty)
                    ? '$detail - ${tx.note}'
                    : detail;
                final walletName = item.txType == TxType.transfer
                    ? '${item.wallet?.name ?? ''} -> ${item.toWallet?.name ?? ''}'
                    : (item.wallet?.name ?? '');
                final signed = item.txType == TxType.expense ||
                        item.txType == TxType.repayOut
                    ? -tx.amount
                    : tx.amount;
                return [
                  DateFormat('dd MMM HH:mm').format(tx.occurredAt),
                  item.txType.label,
                  note,
                  walletName,
                  fmt(signed, plus: true),
                ];
              }).toList(),
            ),
        ],
      ),
    );

    final bytes = await doc.save();
    final stamp = DateFormat('yyyy_MM').format(periodStart);
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            bytes,
            name: 'spendar_statement_$stamp.pdf',
            mimeType: 'application/pdf',
          ),
        ],
        subject: 'Spendar Monthly Statement ($monthTitle)',
      ),
    );
  }

  static pw.Widget _metricCell(String label, String value) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label,
          style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          value,
          style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
        ),
      ],
    );
  }
}
