import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/daos/ledger_dao.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/receipt_storage_native.dart'
    if (dart.library.js_interop) '../../core/services/receipt_storage_web.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/money_text.dart';
import 'widgets/transaction_tile.dart';

final trashedTransactionsProvider = StreamProvider<List<TxWithDetails>>((ref) {
  return ref.watch(ledgerDaoProvider).watchTrashedTransactions();
});

class TrashScreen extends ConsumerWidget {
  const TrashScreen({super.key});

  Future<void> _confirmEmptyTrash(
    BuildContext context,
    WidgetRef ref,
    List<TxWithDetails> items,
    AppStrings str,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(str.emptyTrash),
        content: Text(
          str.isBn
              ? '${items.length}টি মুছে ফেলা লেনদেন স্থায়ীভাবে মুছে যাবে।'
              : 'Permanently delete ${items.length} trashed transactions? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(str.isBn ? 'বাতিল' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(str.deleteForever),
          ),
        ],
      ),
    );
    if (confirm == true) {
      for (final item in items) {
        final path = item.transaction.receiptPath;
        if (path != null) await deleteReceiptFile(path);
      }
      await ref.read(ledgerDaoProvider).emptyTrash();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trashedAsync = ref.watch(trashedTransactionsProvider);
    final str = ref.watch(appStringsProvider);
    final settings = ref.watch(settingsStreamProvider).value;
    final colors = context.moneyColors;

    return Scaffold(
      appBar: AppBar(
        title: Text(str.trash),
        actions: [
          if ((trashedAsync.value ?? const []).isNotEmpty)
            TextButton(
              onPressed: () => _confirmEmptyTrash(
                context,
                ref,
                trashedAsync.value!,
                str,
              ),
              child: Text(
                str.emptyTrash,
                style: TextStyle(color: colors.expense),
              ),
            ),
        ],
      ),
      body: trashedAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (items) {
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: EmptyStateCard(
                  icon: LucideIcons.trash2,
                  title: str.isBn ? 'ট্র্যাশ খালি' : 'Trash is empty',
                  subtitle: str.isBn
                      ? 'মুছে ফেলা লেনদেনগুলো এখানে ৩০ দিন পর্যন্ত সংরক্ষিত থাকে এবং চাইলে ফিরিয়ে আনা যায়।'
                      : 'Deleted transactions stay here for 30 days so you can restore them anytime.',
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = items[index];
              final deletedAt = item.transaction.deletedAt ?? DateTime.now();
              final daysLeft = (30 - DateTime.now().difference(deletedAt).inDays)
                  .clamp(0, 30);

              return Card(
                child: Column(
                  children: [
                    TransactionTile(item: item),
                    Divider(height: 1, color: colors.hairline),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Row(
                        children: [
                          Text(
                            formatLocalizedDigits(
                              str.isBn
                                  ? '$daysLeft দিন বাকি'
                                  : '$daysLeft d left before purge',
                              settings,
                            ),
                            style: TextStyle(
                              fontSize: 11.5,
                              color: colors.mutedText,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () async {
                              final path = item.transaction.receiptPath;
                              await ref
                                  .read(ledgerDaoProvider)
                                  .permanentlyDeleteTransaction(
                                    item.transaction.id,
                                  );
                              if (path != null) await deleteReceiptFile(path);
                            },
                            child: Text(
                              str.deleteForever,
                              style: TextStyle(color: colors.expense),
                            ),
                          ),
                          const SizedBox(width: 4),
                          FilledButton.tonal(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 32),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                            ),
                            onPressed: () async {
                              await ref
                                  .read(ledgerDaoProvider)
                                  .restoreTransaction(item.transaction.id);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    str.isBn
                                        ? 'লেনদেন পুনরুদ্ধার করা হয়েছে'
                                        : 'Transaction restored',
                                  ),
                                ),
                              );
                            },
                            child: Text(str.restore),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
