import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/daos/ledger_dao.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/csv_export_service.dart';
import '../../core/theme/app_theme.dart';

class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool _busy = false;

  Future<void> _exportJson() async {
    setState(() => _busy = true);
    try {
      await ref.read(backupServiceProvider).exportAndShareJson();
    } catch (e) {
      _showMsg('Backup failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreJson() async {
    setState(() => _busy = true);
    try {
      final svc = ref.read(backupServiceProvider);
      final picked = await svc.pickBackupFile();
      if (picked == null || !mounted) return;

      final (data, preview) = picked;
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Restore Backup?'),
          content: Text(
            'This will replace your current local data with:\n\n'
            '• ${preview.walletCount} wallets\n'
            '• ${preview.categoryCount} categories\n'
            '• ${preview.personCount} people\n'
            '• ${preview.transactionCount} transactions\n\n'
            'Exported: ${preview.exportedAt}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Restore Now'),
            ),
          ],
        ),
      );

      if (confirm == true) {
        await svc.restore(data);
        _showMsg('Backup restored successfully.');
      }
    } catch (e) {
      _showMsg('Restore failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportCsv() async {
    setState(() => _busy = true);
    try {
      final settings = ref.read(settingsStreamProvider).value;
      final txs = await ref
          .read(ledgerDaoProvider)
          .watchTransactions(const TxFilter())
          .first;
      await CsvExportService.exportAndShare(
        items: txs,
        currencyCode: settings?.currencyCode ?? 'BDT',
        decimalDigits: settings?.decimalDigits ?? 2,
      );
    } catch (e) {
      _showMsg('CSV export failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMsg(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.moneyColors;

    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Export')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_busy) const LinearProgressIndicator(),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Full JSON Backup',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Save a portable snapshot of all wallets, categories, people, tags, and transactions to Google Drive, Downloads, or another device.',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: colors.mutedText),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _busy ? null : _exportJson,
                          icon: const Icon(LucideIcons.upload),
                          label: const Text('Export JSON'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _busy ? null : _restoreJson,
                          icon: const Icon(LucideIcons.rotateCcw),
                          label: const Text('Restore JSON'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Spreadsheet Export (CSV)',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Export all recorded expenses, income, transfers, and people entries as a CSV file for Excel or Google Sheets.',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: colors.mutedText),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.tonalIcon(
                    onPressed: _busy ? null : _exportCsv,
                    icon: const Icon(LucideIcons.table),
                    label: const Text('Export All Transactions (CSV)'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
