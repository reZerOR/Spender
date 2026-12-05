import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/icon_catalog.dart';
import '../../core/database/app_database.dart';
import '../../core/database/daos/ledger_dao.dart';
import '../../core/database/tables/enums.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/money_formatter.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/option_picker_sheet.dart';
import '../transactions/quick_add_sheet.dart';
import '../transactions/widgets/transaction_tile.dart';
import 'wallet_delete_dialog.dart';
import 'wallet_form_sheet.dart';

final _walletDetailProvider = StreamProvider.family<Wallet?, int>((ref, id) {
  return ref.watch(ledgerDaoProvider).watchWalletById(id);
});

final _walletTxsProvider =
    StreamProvider.family<List<TxWithDetails>, int>((ref, walletId) {
  return ref
      .watch(ledgerDaoProvider)
      .watchTransactions(TxFilter(walletId: walletId));
});

class WalletDetailScreen extends ConsumerWidget {
  const WalletDetailScreen({super.key, required this.walletId});

  final int walletId;

  Future<void> _showAdjustBalanceDialog(
    BuildContext context,
    WidgetRef ref,
    Wallet wallet,
  ) async {
    final settings = ref.read(settingsStreamProvider).value;
    final decimals = settings?.decimalDigits ?? 2;
    final ctrl = TextEditingController(
      text: MoneyFormatter.toEditableString(
        wallet.currentBalance,
        decimalDigits: decimals,
      ),
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Adjust "${wallet.name}" Balance'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          decoration: InputDecoration(
            labelText: 'Actual Current Balance',
            prefixText: '${settings?.currencySymbol ?? '৳'} ',
            helperText: 'Creates a Balance Adjustment entry for the difference.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Apply'),
          ),
        ],
      ),
    );

    if (saved == true) {
      final target = MoneyFormatter.parseToMinorUnits(
        ctrl.text,
        decimalDigits: decimals,
      );
      if (target != null && target != wallet.currentBalance) {
        final diff = target - wallet.currentBalance;
        await ref.read(ledgerDaoProvider).createTransaction(
              TxInput(
                type: TxType.adjustment,
                amount: diff.abs(),
                walletId: wallet.id,
                adjustmentSign: diff >= 0 ? 1 : -1,
                occurredAt: DateTime.now(),
                note: 'Manual balance adjustment',
              ),
            );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final walletAsync = ref.watch(_walletDetailProvider(walletId));
    final txsAsync = ref.watch(_walletTxsProvider(walletId));
    final colors = context.moneyColors;

    return walletAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (wallet) {
        if (wallet == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Wallet')),
            body: const Center(child: Text('Wallet not found.')),
          );
        }

        final type = WalletType.fromDb(wallet.type);

        return Scaffold(
          appBar: AppBar(
            title: Text(wallet.name),
            actions: [
              IconButton(
                onPressed: () => showModalBottomSheet(
                  context: context,
                  useRootNavigator: true,
                  isScrollControlled: true,
                  useSafeArea: true,
                  builder: (_) => WalletFormSheet(existing: wallet),
                ),
                icon: const Icon(LucideIcons.pencil),
              ),
              IconButton(
                icon: const Icon(LucideIcons.ellipsisVertical),
                onPressed: () async {
                  final pick = await showAppOptionPickerSheet<String>(
                    context,
                    title: wallet.name,
                    selectedValue: '',
                    options: [
                      const AppPickerOption(
                        value: 'adjust',
                        label: 'Adjust Balance',
                        icon: LucideIcons.slidersHorizontal,
                      ),
                      if (wallet.isHidden)
                        const AppPickerOption(
                          value: 'unhide',
                          label: 'Restore to Active List',
                          icon: LucideIcons.eye,
                        ),
                      AppPickerOption(
                        value: 'delete',
                        label: 'Delete / Hide Wallet',
                        icon: LucideIcons.trash2,
                        accentColor: colors.expense,
                      ),
                    ],
                  );
                  if (!context.mounted || pick == null) return;
                  final v = pick.value;
                  if (v == 'adjust') {
                    await _showAdjustBalanceDialog(context, ref, wallet);
                  } else if (v == 'unhide') {
                    await ref
                        .read(ledgerDaoProvider)
                        .setWalletHidden(wallet.id, false);
                  } else if (v == 'delete') {
                    final done = await showDeleteWalletFlow(
                      context: context,
                      ref: ref,
                      wallet: wallet,
                    );
                    if (done && context.mounted) {
                      context.pop();
                    }
                  }
                },
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => showQuickAddSheet(
              context,
              initialMode: QuickAddMode.expense,
              initialWalletId: wallet.id,
            ),
            icon: const Icon(LucideIcons.plus),
            label: const Text('Record'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              Card(
                color: colors.cardSurface,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor:
                                Color(wallet.colorHex).withValues(alpha: 0.18),
                            child: Icon(
                              IconCatalog.byName(wallet.iconName),
                              color: Color(wallet.colorHex),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                type.label,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: colors.mutedText),
                              ),
                              MoneyText(
                                wallet.currentBalance,
                                color: wallet.currentBalance < 0
                                    ? colors.warning
                                    : null,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: () => showQuickAddSheet(
                              context,
                              initialMode: QuickAddMode.income,
                              initialWalletId: wallet.id,
                            ),
                            icon: const Icon(LucideIcons.plus, size: 18),
                            label: const Text('Add Income'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => showQuickAddSheet(
                              context,
                              initialMode: QuickAddMode.transfer,
                              initialWalletId: wallet.id,
                            ),
                            icon: const Icon(LucideIcons.arrowLeftRight, size: 18),
                            label: const Text('Transfer'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Wallet History',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              txsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text('Error: $e'),
                data: (items) {
                  if (items.isEmpty) {
                    return const EmptyStateCard(
                      icon: LucideIcons.receiptText,
                      title: 'No transactions yet',
                      subtitle:
                          'Add income, expenses, or transfers using this wallet.',
                    );
                  }
                  return Card(
                    child: Column(
                      children: [
                        for (var i = 0; i < items.length; i++) ...[
                          TransactionTile(
                            item: items[i],
                            onTap: () => showQuickAddSheet(
                              context,
                              existingTx: items[i],
                            ),
                          ),
                          if (i < items.length - 1) const Divider(height: 1),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
