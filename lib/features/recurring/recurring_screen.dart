import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/icon_catalog.dart';
import '../../core/database/app_database.dart';
import '../../core/database/tables/enums.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/money_formatter.dart';
import '../../core/widgets/liquid_glass_surface.dart';
import '../../core/widgets/money_text.dart';

class RecurringScreen extends ConsumerWidget {
  const RecurringScreen({super.key});

  Future<void> _showCreateSheet(BuildContext context, WidgetRef ref) async {
    final wallets = ref.read(activeWalletsProvider).value ?? const <Wallet>[];
    final expCats =
        ref.read(expenseCategoriesProvider).value ?? const <Category>[];
    final incCats =
        ref.read(incomeCategoriesProvider).value ?? const <Category>[];
    final settings = ref.read(settingsStreamProvider).value;
    final symbol = settings?.currencySymbol ?? '৳';
    final decimals = settings?.decimalDigits ?? 2;

    if (wallets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create a wallet first.')),
      );
      return;
    }

    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    var type = TxType.expense;
    var freq = RecurringFrequency.monthly;
    var walletId = wallets.first.id;
    int? toWalletId = wallets.length > 1 ? wallets[1].id : null;
    int? catId = expCats.isNotEmpty ? expCats.first.id : null;
    var nextDue = DateTime.now();

    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final cats = type == TxType.income ? incCats : expCats;
          if (catId != null && !cats.any((c) => c.id == catId)) {
            catId = cats.isNotEmpty ? cats.first.id : null;
          }
          final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 16, 20, bottomInset + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'New Recurring Rule',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<TxType>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: TxType.expense, label: Text('Bill')),
                    ButtonSegment(value: TxType.income, label: Text('Income')),
                    ButtonSegment(
                      value: TxType.transfer,
                      label: Text('Transfer'),
                    ),
                  ],
                  selected: {type},
                  onSelectionChanged: (v) => setSheetState(() {
                    type = v.first;
                    final nextCats = type == TxType.income ? incCats : expCats;
                    catId = nextCats.isNotEmpty ? nextCats.first.id : null;
                  }),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Title',
                    hintText: 'e.g. House Rent, Wi-Fi, Salary',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Amount',
                    prefixText: '$symbol ',
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: RecurringFrequency.values.map((f) {
                    return ChoiceChip(
                      showCheckmark: false,
                      label: Text(f.label),
                      selected: freq == f,
                      onSelected: (_) => setSheetState(() => freq = f),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Text('Wallet', style: Theme.of(ctx).textTheme.labelLarge),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: wallets.map((w) {
                    return ChoiceChip(
                      showCheckmark: false,
                      label: Text(w.name),
                      selected: walletId == w.id,
                      onSelected: (_) => setSheetState(() => walletId = w.id),
                    );
                  }).toList(),
                ),
                if (type == TxType.transfer && wallets.length > 1) ...[
                  const SizedBox(height: 12),
                  Text('To Wallet', style: Theme.of(ctx).textTheme.labelLarge),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: wallets
                        .where((w) => w.id != walletId)
                        .map((w) => ChoiceChip(
                              showCheckmark: false,
                              label: Text(w.name),
                              selected: toWalletId == w.id,
                              onSelected: (_) =>
                                  setSheetState(() => toWalletId = w.id),
                            ))
                        .toList(),
                  ),
                ],
                if (type != TxType.transfer && cats.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text('Category', style: Theme.of(ctx).textTheme.labelLarge),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: cats.map((c) {
                      return ChoiceChip(
                        showCheckmark: false,
                        label: Text(c.name),
                        selected: catId == c.id,
                        onSelected: (_) => setSheetState(() => catId = c.id),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 12),
                ActionChip(
                  avatar: const Icon(LucideIcons.calendar, size: 16),
                  label: Text(
                    'Next due: ${DateFormat('dd MMM yyyy').format(nextDue)}',
                  ),
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: nextDue,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setSheetState(() => nextDue = picked);
                    }
                  },
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    final amt = MoneyFormatter.parseToMinorUnits(
                      amountCtrl.text,
                      decimalDigits: decimals,
                    );
                    if (titleCtrl.text.trim().isEmpty ||
                        amt == null ||
                        amt <= 0) {
                      return;
                    }
                    await ref.read(ledgerDaoProvider).createRecurringRule(
                          title: titleCtrl.text,
                          type: type,
                          amount: amt,
                          walletId: walletId,
                          toWalletId: toWalletId,
                          categoryId: catId,
                          frequency: freq,
                          nextDueDate: nextDue,
                        );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Save Recurring Rule'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rulesAsync = ref.watch(recurringRulesProvider);
    final str = ref.watch(appStringsProvider);
    final colors = context.moneyColors;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return Scaffold(
      appBar: AppBar(
        title: Text(str.recurringBills),
        actions: [
          IconButton(
            onPressed: () => _showCreateSheet(context, ref),
            icon: const Icon(LucideIcons.plus),
            tooltip: 'Add Recurring Rule',
          ),
        ],
      ),
      body: rulesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (rules) {
          if (rules.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: EmptyStateCard(
                  icon: LucideIcons.repeat,
                  title: 'No recurring bills or income',
                  subtitle:
                      'Add rent, Wi-Fi, subscriptions, or monthly salary once, then confirm with 1 tap when due.',
                  action: FilledButton.icon(
                    onPressed: () => _showCreateSheet(context, ref),
                    icon: const Icon(LucideIcons.plus),
                    label: const Text('Add Recurring Rule'),
                  ),
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
            itemCount: rules.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final item = rules[i];
              final r = item.rule;
              final dueDate = DateTime(
                r.nextDueDate.year,
                r.nextDueDate.month,
                r.nextDueDate.day,
              );
              final daysDiff = dueDate.difference(today).inDays;
              final dueLabel = daysDiff < 0
                  ? 'Overdue ${-daysDiff}d'
                  : (daysDiff == 0
                      ? 'Due today'
                      : DateFormat('dd MMM yyyy').format(dueDate));
              final amtColor = item.txType == TxType.income
                  ? colors.income
                  : (item.txType == TxType.transfer
                      ? colors.transfer
                      : colors.expense);

              return LiquidGlassCard(
                fallbackColor: colors.cardSurface,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: amtColor.withValues(alpha: 0.14),
                          child: Icon(
                            item.category != null
                                ? IconCatalog.byName(item.category!.iconName)
                                : LucideIcons.repeat,
                            size: 18,
                            color: amtColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                r.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              Text(
                                '${item.freq.label} • ${item.wallet?.name ?? 'Wallet'} • $dueLabel',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: daysDiff <= 0
                                      ? colors.warning
                                      : colors.mutedText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        MoneyText(
                          r.amount,
                          color: amtColor,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: !r.isActive
                              ? null
                              : () async {
                                  await ref
                                      .read(ledgerDaoProvider)
                                      .payRecurringRule(r.id);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Logged "${r.title}"'),
                                      ),
                                    );
                                  }
                                },
                          icon: const Icon(LucideIcons.check, size: 15),
                          label: Text(
                            item.txType == TxType.income
                                ? 'Receive Now'
                                : 'Log Now',
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () => ref
                              .read(ledgerDaoProvider)
                              .skipRecurringCycle(r.id),
                          child: const Text('Skip'),
                        ),
                        const Spacer(),
                        Switch.adaptive(
                          value: r.isActive,
                          onChanged: (v) => ref
                              .read(ledgerDaoProvider)
                              .toggleRecurringActive(r.id, v),
                        ),
                        IconButton(
                          icon: Icon(
                            LucideIcons.trash2,
                            size: 18,
                            color: colors.mutedText,
                          ),
                          onPressed: () => ref
                              .read(ledgerDaoProvider)
                              .deleteRecurringRule(r.id),
                        ),
                      ],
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
