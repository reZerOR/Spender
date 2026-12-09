import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/icon_catalog.dart';
import '../../core/database/app_database.dart';
import '../../core/database/daos/ledger_dao.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/money_formatter.dart';
import '../../core/widgets/liquid_glass_surface.dart';
import '../../core/widgets/money_text.dart';

class BudgetsScreen extends ConsumerStatefulWidget {
  const BudgetsScreen({super.key});

  @override
  ConsumerState<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends ConsumerState<BudgetsScreen> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month, 1);

  void _shiftMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta, 1);
    });
  }

  Future<void> _editMonthlyCap(AppSetting? settings) async {
    final decimals = settings?.decimalDigits ?? 2;
    final symbol = settings?.currencySymbol ?? '৳';
    final ctrl = TextEditingController(
      text: (settings?.monthlyBudgetMinor ?? 0) > 0
          ? MoneyFormatter.toEditableString(
              settings!.monthlyBudgetMinor,
              decimalDigits: decimals,
            )
          : '',
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Overall Monthly Budget'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Monthly Limit (0 to auto-sum categories)',
            prefixText: '$symbol ',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true) {
      final parsed = ctrl.text.trim().isEmpty
          ? 0
          : (MoneyFormatter.parseToMinorUnits(
                  ctrl.text,
                  decimalDigits: decimals,
                ) ??
                0);
      await ref
          .read(ledgerDaoProvider)
          .updateSettings(monthlyBudgetMinor: parsed);
    }
  }

  Future<void> _showCategoryBudgetSheet({
    required List<Category> expenseCats,
    BudgetWithCategory? existing,
  }) async {
    final settings = ref.read(settingsStreamProvider).value;
    final decimals = settings?.decimalDigits ?? 2;
    final symbol = settings?.currencySymbol ?? '৳';
    var selectedCatId =
        existing?.category.id ??
        (expenseCats.isNotEmpty ? expenseCats.first.id : null);
    final limitCtrl = TextEditingController(
      text: existing != null
          ? MoneyFormatter.toEditableString(
              existing.budget.limitAmount,
              decimalDigits: decimals,
            )
          : '',
    );

    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, bottomInset + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing != null
                      ? 'Edit ${existing.category.name} Budget'
                      : 'Set Category Budget',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                if (existing == null) ...[
                  Text('Category', style: Theme.of(ctx).textTheme.labelLarge),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: expenseCats.map((c) {
                      return ChoiceChip(
                        showCheckmark: false,
                        avatar: Icon(
                          IconCatalog.byName(c.iconName),
                          size: 16,
                          color: Color(c.colorHex),
                        ),
                        label: Text(c.name),
                        selected: selectedCatId == c.id,
                        onSelected: (_) =>
                            setSheetState(() => selectedCatId = c.id),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                ],
                TextField(
                  controller: limitCtrl,
                  autofocus: existing != null,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Monthly Limit',
                    prefixText: '$symbol ',
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () async {
                    if (selectedCatId == null) return;
                    final minor = MoneyFormatter.parseToMinorUnits(
                      limitCtrl.text,
                      decimalDigits: decimals,
                    );
                    if (minor == null || minor <= 0) return;
                    await ref
                        .read(ledgerDaoProvider)
                        .upsertBudget(
                          categoryId: selectedCatId!,
                          monthKey: LedgerDao.monthKeyFor(_month),
                          limitAmount: minor,
                        );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Save Budget'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _copyPreviousMonth() async {
    final prevMonth = DateTime(_month.year, _month.month - 1, 1);
    final count = await ref
        .read(ledgerDaoProvider)
        .copyBudgetsFromMonth(
          fromMonthKey: LedgerDao.monthKeyFor(prevMonth),
          toMonthKey: LedgerDao.monthKeyFor(_month),
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          count > 0
              ? 'Copied $count category budgets from ${DateFormat('MMM yyyy').format(prevMonth)}.'
              : 'No budgets found in ${DateFormat('MMM yyyy').format(prevMonth)}.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsStreamProvider).value;
    final expenseCats =
        ref.watch(expenseCategoriesProvider).value ?? const <Category>[];
    final colors = context.moneyColors;
    final str = ref.watch(appStringsProvider);
    final primary = Theme.of(context).colorScheme.primary;

    final start = DateTime(_month.year, _month.month, 1);
    final end = DateTime(_month.year, _month.month + 1, 0, 23, 59, 59);

    return Scaffold(
      appBar: AppBar(
        title: Text(str.monthlyBudgets),
        actions: [
          IconButton(
            tooltip: 'Copy Previous Month',
            onPressed: _copyPreviousMonth,
            icon: const Icon(LucideIcons.copy),
          ),
          IconButton(
            tooltip: 'Add Category Budget',
            onPressed: expenseCats.isEmpty
                ? null
                : () => _showCategoryBudgetSheet(expenseCats: expenseCats),
            icon: const Icon(LucideIcons.plus),
          ),
        ],
      ),
      body: StreamBuilder<List<BudgetWithCategory>>(
        stream: ref
            .watch(ledgerDaoProvider)
            .watchMonthBudgets(_month.year, _month.month),
        builder: (context, budgetSnap) {
          final budgets = budgetSnap.data ?? const <BudgetWithCategory>[];
          return StreamBuilder(
            stream: ref.watch(analyticsDaoProvider).watchPeriodSummary(start, end),
            builder: (context, summarySnap) {
              final totalSpent = summarySnap.data?.totalExpense ?? 0;
              final catSum = budgets.fold<int>(
                0,
                (s, b) => s + b.budget.limitAmount,
              );
              final cap = (settings?.monthlyBudgetMinor ?? 0) > 0
                  ? settings!.monthlyBudgetMinor
                  : catSum;
              final remaining = cap > totalSpent ? cap - totalSpent : 0;
              final now = DateTime.now();
              final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
              final isCurrentMonth =
                  now.year == _month.year && now.month == _month.month;
              final daysLeft = isCurrentMonth
                  ? (daysInMonth - now.day + 1).clamp(1, daysInMonth)
                  : daysInMonth;
              final safeToday = cap > 0 ? remaining ~/ daysLeft : 0;
              final progress = cap > 0 ? (totalSpent / cap).clamp(0.0, 1.0) : 0.0;
              final overCap = cap > 0 && totalSpent > cap;

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        onPressed: () => _shiftMonth(-1),
                        icon: const Icon(LucideIcons.chevronLeft),
                      ),
                      Text(
                        DateFormat('MMMM yyyy').format(_month),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      IconButton(
                        onPressed: () => _shiftMonth(1),
                        icon: const Icon(LucideIcons.chevronRight),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LiquidGlassCard(
                    fallbackColor: colors.cardSurface,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'OVERALL MONTHLY CAP',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: colors.mutedText,
                                    letterSpacing: 1.1,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            TextButton.icon(
                              onPressed: () => _editMonthlyCap(settings),
                              icon: const Icon(LucideIcons.pencil, size: 14),
                              label: Text(cap > 0 ? 'Edit Cap' : 'Set Cap'),
                            ),
                          ],
                        ),
                        if (cap > 0) ...[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              MoneyText(
                                safeToday,
                                color: overCap ? colors.expense : colors.income,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(width: 8),
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text(
                                  overCap
                                      ? 'Over monthly cap'
                                      : 'safe to spend / day',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: overCap
                                            ? colors.expense
                                            : colors.mutedText,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 8,
                              color: overCap
                                  ? colors.expense
                                  : (progress >= 0.75 ? colors.warning : primary),
                              backgroundColor: colors.hairline,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'Spent ',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colors.mutedText,
                                    ),
                                  ),
                                  MoneyText(
                                    totalSpent,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  Text(
                                    'Cap ',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colors.mutedText,
                                    ),
                                  ),
                                  MoneyText(
                                    cap,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ] else
                          Text(
                            'Set an overall monthly cap or category limits below to unlock your daily Safe-to-Spend gauge.',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: colors.mutedText),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Category Budgets',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: expenseCats.isEmpty
                            ? null
                            : () => _showCategoryBudgetSheet(
                                  expenseCats: expenseCats,
                                ),
                        icon: const Icon(LucideIcons.plus, size: 15),
                        label: const Text('Add'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (budgets.isEmpty)
                    EmptyStateCard(
                      icon: LucideIcons.gauge,
                      title: 'No category budgets for this month',
                      subtitle:
                          'Set spending caps on top categories like Food or Transport so you get early warnings before overspending.',
                      action: Wrap(
                        spacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _copyPreviousMonth,
                            icon: const Icon(LucideIcons.copy, size: 15),
                            label: const Text('Copy Last Month'),
                          ),
                          FilledButton(
                            onPressed: expenseCats.isEmpty
                                ? null
                                : () => _showCategoryBudgetSheet(
                                      expenseCats: expenseCats,
                                    ),
                            child: const Text('Set Category Budget'),
                          ),
                        ],
                      ),
                    )
                  else
                    ...budgets.map((item) {
                      final ratio = item.ratio;
                      final barColor = ratio >= 1.0
                          ? colors.expense
                          : (ratio >= 0.75
                              ? colors.warning
                              : Color(item.category.colorHex));
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: LiquidGlassCard(
                          fallbackColor: colors.cardSurface,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => _showCategoryBudgetSheet(
                              expenseCats: expenseCats,
                              existing: item,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 17,
                                        backgroundColor: Color(
                                          item.category.colorHex,
                                        ).withValues(alpha: 0.16),
                                        child: Icon(
                                          IconCatalog.byName(
                                            item.category.iconName,
                                          ),
                                          size: 17,
                                          color: Color(item.category.colorHex),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          item.category.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${(ratio * 100).round()}%',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: barColor,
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
                                            .deleteBudget(item.budget.id),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: LinearProgressIndicator(
                                      value: ratio.clamp(0.0, 1.0),
                                      minHeight: 7,
                                      color: barColor,
                                      backgroundColor: colors.hairline,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            'Spent ',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: colors.mutedText,
                                            ),
                                          ),
                                          MoneyText(
                                            item.spentAmount,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Row(
                                        children: [
                                          Text(
                                            'Limit ',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: colors.mutedText,
                                            ),
                                          ),
                                          MoneyText(
                                            item.budget.limitAmount,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
