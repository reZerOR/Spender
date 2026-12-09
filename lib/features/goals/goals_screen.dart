import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/icon_catalog.dart';
import '../../core/database/app_database.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/money_formatter.dart';
import '../../core/widgets/liquid_glass_surface.dart';
import '../../core/widgets/money_text.dart';

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  Future<void> _showCreateGoalSheet(BuildContext context, WidgetRef ref) async {
    final wallets = ref.read(activeWalletsProvider).value ?? const <Wallet>[];
    final settings = ref.read(settingsStreamProvider).value;
    final symbol = settings?.currencySymbol ?? '৳';
    final decimals = settings?.decimalDigits ?? 2;

    final nameCtrl = TextEditingController();
    final targetCtrl = TextEditingController();
    var colorHex = IconCatalog.colorPalette.first;
    var iconName = 'savings';
    int? linkedWalletId;
    DateTime? targetDate;

    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 16, 20, bottomInset + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'New Savings Goal',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Goal Name',
                    hintText: 'e.g. Emergency Fund, New Phone',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: targetCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Target Amount',
                    prefixText: '$symbol ',
                  ),
                ),
                const SizedBox(height: 12),
                if (wallets.isNotEmpty) ...[
                  Text(
                    'Linked Wallet (optional)',
                    style: Theme.of(ctx).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ChoiceChip(
                        showCheckmark: false,
                        label: const Text('None'),
                        selected: linkedWalletId == null,
                        onSelected: (_) =>
                            setSheetState(() => linkedWalletId = null),
                      ),
                      ...wallets.map(
                        (w) => ChoiceChip(
                          showCheckmark: false,
                          label: Text(w.name),
                          selected: linkedWalletId == w.id,
                          onSelected: (_) =>
                              setSheetState(() => linkedWalletId = w.id),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: IconCatalog.colorPalette.map((hex) {
                    final selected = colorHex == hex;
                    return InkWell(
                      onTap: () => setSheetState(() => colorHex = hex),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Color(hex),
                          shape: BoxShape.circle,
                          border: selected
                              ? Border.all(
                                  color: Theme.of(ctx).colorScheme.onSurface,
                                  width: 2.5,
                                )
                              : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    ActionChip(
                      avatar: const Icon(LucideIcons.calendar, size: 15),
                      label: Text(
                        targetDate == null
                            ? 'Target Date (optional)'
                            : DateFormat('dd MMM yyyy').format(targetDate!),
                      ),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: DateTime.now().add(
                            const Duration(days: 60),
                          ),
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          setSheetState(() => targetDate = picked);
                        }
                      },
                    ),
                    if (targetDate != null)
                      ActionChip(
                        label: const Text('Clear'),
                        onPressed: () => setSheetState(() => targetDate = null),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () async {
                    final target = MoneyFormatter.parseToMinorUnits(
                      targetCtrl.text,
                      decimalDigits: decimals,
                    );
                    if (nameCtrl.text.trim().isEmpty ||
                        target == null ||
                        target <= 0) {
                      return;
                    }
                    await ref.read(ledgerDaoProvider).createSavingsGoal(
                          name: nameCtrl.text,
                          targetAmount: target,
                          walletId: linkedWalletId,
                          targetDate: targetDate,
                          colorHex: colorHex,
                          iconName: iconName,
                        );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Create Goal'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showContributeDialog(
    BuildContext context,
    WidgetRef ref,
    SavingsGoal goal,
  ) async {
    final wallets = ref.read(activeWalletsProvider).value ?? const <Wallet>[];
    final settings = ref.read(settingsStreamProvider).value;
    final symbol = settings?.currencySymbol ?? '৳';
    final decimals = settings?.decimalDigits ?? 2;
    final ctrl = TextEditingController();
    int? sourceWalletId;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Add to "${goal.name}"'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: ctrl,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Contribution Amount',
                  prefixText: '$symbol ',
                ),
              ),
              if (goal.walletId != null && wallets.length > 1) ...[
                const SizedBox(height: 12),
                const Text(
                  'Transfer from wallet (optional):',
                  style: TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [
                    ChoiceChip(
                      showCheckmark: false,
                      label: const Text('Track Only'),
                      selected: sourceWalletId == null,
                      onSelected: (_) => setState(() => sourceWalletId = null),
                    ),
                    ...wallets
                        .where((w) => w.id != goal.walletId)
                        .map(
                          (w) => ChoiceChip(
                            showCheckmark: false,
                            label: Text(w.name),
                            selected: sourceWalletId == w.id,
                            onSelected: (_) =>
                                setState(() => sourceWalletId = w.id),
                          ),
                        ),
                  ],
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final amt = MoneyFormatter.parseToMinorUnits(
                  ctrl.text,
                  decimalDigits: decimals,
                );
                if (amt == null || amt <= 0) return;
                await ref.read(ledgerDaoProvider).contributeToGoal(
                      goalId: goal.id,
                      deltaAmount: amt,
                      sourceWalletId: sourceWalletId,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalsAsync = ref.watch(savingsGoalsProvider);
    final str = ref.watch(appStringsProvider);
    final colors = context.moneyColors;

    return Scaffold(
      appBar: AppBar(
        title: Text(str.savingsGoals),
        actions: [
          IconButton(
            onPressed: () => _showCreateGoalSheet(context, ref),
            icon: const Icon(LucideIcons.plus),
            tooltip: 'New Goal',
          ),
        ],
      ),
      body: goalsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (goals) {
          if (goals.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: EmptyStateCard(
                  icon: LucideIcons.piggyBank,
                  title: 'No savings goals yet',
                  subtitle:
                      'Turn spare change into concrete milestones — Emergency Fund, Travel, or New Gear.',
                  action: FilledButton.icon(
                    onPressed: () => _showCreateGoalSheet(context, ref),
                    icon: const Icon(LucideIcons.plus),
                    label: const Text('Create First Goal'),
                  ),
                ),
              ),
            );
          }

          final totalSaved = goals.fold<int>(0, (s, g) => s + g.currentAmount);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
            children: [
              LiquidGlassCard(
                fallbackColor: colors.cardSurface,
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TOTAL SAVED IN GOALS',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: colors.mutedText,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        MoneyText(
                          totalSaved,
                          color: colors.income,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    Chip(
                      label: Text(
                        '${goals.where((g) => g.isCompleted).length}/${goals.length} done',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              ...goals.map((g) {
                final ratio = g.targetAmount > 0
                    ? (g.currentAmount / g.targetAmount).clamp(0.0, 1.0)
                    : 0.0;
                final accent = Color(g.colorHex);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: LiquidGlassCard(
                    fallbackColor: colors.cardSurface,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: accent.withValues(alpha: 0.16),
                              child: Icon(
                                IconCatalog.byName(g.iconName),
                                size: 18,
                                color: accent,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    g.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                  if (g.targetDate != null)
                                    Text(
                                      'Target: ${DateFormat('dd MMM yyyy').format(g.targetDate!)}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: colors.mutedText,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Text(
                              '${(ratio * 100).round()}%',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: g.isCompleted ? colors.income : accent,
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                LucideIcons.trash2,
                                size: 16,
                                color: colors.mutedText,
                              ),
                              onPressed: () => ref
                                  .read(ledgerDaoProvider)
                                  .deleteSavingsGoal(g.id),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 8,
                            color: g.isCompleted ? colors.income : accent,
                            backgroundColor: colors.hairline,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                MoneyText(
                                  g.currentAmount,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  ' / ',
                                  style: TextStyle(color: colors.mutedText),
                                ),
                                MoneyText(
                                  g.targetAmount,
                                  style: TextStyle(color: colors.mutedText),
                                ),
                              ],
                            ),
                            FilledButton.tonalIcon(
                              onPressed: () =>
                                  _showContributeDialog(context, ref, g),
                              icon: const Icon(LucideIcons.plus, size: 15),
                              label: const Text('Add Funds'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
