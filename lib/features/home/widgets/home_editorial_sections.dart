import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/icon_catalog.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/daos/analytics_dao.dart';
import '../../../core/database/daos/ledger_dao.dart';
import '../../../core/database/tables/enums.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money_formatter.dart';
import '../../../core/widgets/liquid_glass_surface.dart';
import '../../../core/widgets/money_text.dart';
import '../../engagement/v2_engagement_service.dart';
import '../../engagement/v2_widgets.dart';
import '../../transactions/quick_add_sheet.dart';
import '../../transactions/widgets/transaction_tile.dart';

/// Editorial hero leading with today's safe-to-spend pace (or today's spend
/// when no monthly budget is set), followed by liquid cash, people IOU net,
/// net worth, and month cashflow in one unified surface.
class TodayPaceHeroCard extends StatelessWidget {
  const TodayPaceHeroCard({
    super.key,
    required this.now,
    required this.budgetCap,
    required this.safeToSpendToday,
    required this.todayExpense,
    required this.remainingBudget,
    required this.remainingDays,
    required this.totalWallets,
    required this.totalToGet,
    required this.totalToGive,
    required this.netWorth,
    required this.monthSummary,
    required this.settings,
  });

  final DateTime now;
  final int budgetCap;
  final int safeToSpendToday;
  final int todayExpense;
  final int remainingBudget;
  final int remainingDays;
  final int totalWallets;
  final int totalToGet;
  final int totalToGive;
  final int netWorth;
  final PeriodSummary monthSummary;
  final AppSetting? settings;

  @override
  Widget build(BuildContext context) {
    final colors = context.moneyColors;
    final primary = Theme.of(context).colorScheme.primary;
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final hasBudget = budgetCap > 0;
    final isOverMonth = hasBudget && monthSummary.totalExpense > budgetCap;
    final isOverToday =
        hasBudget && !isOverMonth && todayExpense > safeToSpendToday;

    final heroColor = isOverMonth
        ? colors.expense
        : (isOverToday ? colors.warning : onSurface);
    final monthRatio = hasBudget
        ? (monthSummary.totalExpense / budgetCap).clamp(0.0, 1.0)
        : 0.0;
    final barColor = isOverMonth
        ? colors.expense
        : (monthRatio >= 0.85 ? colors.warning : primary);

    final peopleNet = totalToGet - totalToGive;
    final hasBothPeopleSides = totalToGet > 0 && totalToGive > 0;
    final symbol = settings?.currencySymbol ?? '৳';
    final decimals = settings?.decimalDigits ?? 2;

    return LiquidGlassCard(
      borderRadius: 20,
      fallbackColor: colors.cardSurface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            onTap: () => context.push('/budgets'),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        hasBudget ? 'Safe to spend today' : 'Spent today',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: colors.mutedText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: colors.softSurface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: colors.hairline),
                        ),
                        child: Text(
                          hasBudget
                              ? '$remainingDays d left in ${DateFormat('MMM').format(now)}'
                              : DateFormat('MMM yyyy').format(now),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: colors.mutedText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  MoneyText(
                    hasBudget ? safeToSpendToday : todayExpense,
                    color: heroColor,
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (hasBudget) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: monthRatio,
                        minHeight: 5,
                        backgroundColor: colors.hairline,
                        valueColor: AlwaysStoppedAnimation<Color>(barColor),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            todayExpense == 0
                                ? 'Clean slate today'
                                : 'Today · ${formatCurrencyRaw(todayExpense, settings)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: colors.mutedText,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isOverMonth
                              ? 'Over by ${formatCurrencyRaw(monthSummary.totalExpense - budgetCap, settings)}'
                              : '${formatCurrencyRaw(remainingBudget, settings)} left',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: isOverMonth
                                ? colors.expense
                                : colors.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ] else
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          todayExpense == 0
                              ? 'Clean slate today · nothing spent'
                              : 'Logged so far today',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: colors.mutedText,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          'Set daily pace →',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: primary,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          Divider(height: 1, color: colors.hairline),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _PositionCell(
                      label: 'Wallets',
                      onTap: () => context.go('/wallets'),
                      child: MoneyText(
                        totalWallets,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  VerticalDivider(width: 1, color: colors.hairline),
                  Expanded(
                    child: _PositionCell(
                      label: 'People net',
                      onTap: () => context.go('/people'),
                      subLabel: hasBothPeopleSides
                          ? '+${MoneyFormatter.format(totalToGet, symbol: symbol, decimalDigits: decimals, compact: true)} / -${MoneyFormatter.format(totalToGive, symbol: symbol, decimalDigits: decimals, compact: true)}'
                          : null,
                      child: totalToGet == 0 && totalToGive == 0
                          ? Text(
                              'Settled',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: colors.mutedText,
                              ),
                            )
                          : MoneyText(
                              peopleNet,
                              showPlusSign: true,
                              color: peopleNet >= 0
                                  ? colors.income
                                  : colors.expense,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                  VerticalDivider(width: 1, color: colors.hairline),
                  Expanded(
                    child: _PositionCell(
                      label: 'Net worth',
                      onTap: () => context.push('/analytics'),
                      child: MoneyText(
                        netWorth,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Divider(height: 1, color: colors.hairline),
          InkWell(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(20),
            ),
            onTap: () => context.push('/analytics'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
              child: Row(
                children: [
                  Text(
                    '${DateFormat('MMMM').format(now)} flow',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: colors.mutedText,
                    ),
                  ),
                  const Spacer(),
                  MoneyText(
                    monthSummary.totalIncome,
                    showPlusSign: true,
                    color: colors.income,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      '·',
                      style: TextStyle(color: colors.mutedText),
                    ),
                  ),
                  MoneyText(
                    -monthSummary.totalExpense,
                    color: colors.expense,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    LucideIcons.chevronRight,
                    size: 15,
                    color: colors.mutedText,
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

class _PositionCell extends StatelessWidget {
  const _PositionCell({
    required this.label,
    required this.child,
    required this.onTap,
    this.subLabel,
  });

  final String label;
  final Widget child;
  final VoidCallback onTap;
  final String? subLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.moneyColors;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                color: colors.mutedText,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 2),
            child,
            if (subLabel != null) ...[
              const SizedBox(height: 1),
              Text(
                subLabel!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10, color: colors.mutedText),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Consolidates due bills, overdue/upcoming people IOUs, 7-day cash reality
/// checks, and weekly audit notes into a single calm hairline ledger card.
class NeedsAttentionLedger extends ConsumerWidget {
  const NeedsAttentionLedger({
    super.key,
    required this.dueRecurring,
    required this.dueSoonPeople,
    required this.wallets,
    required this.today,
    required this.settings,
  });

  final List<RecurringWithDetails> dueRecurring;
  final List<Person> dueSoonPeople;
  final List<Wallet> wallets;
  final DateTime today;
  final AppSetting? settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.moneyColors;
    final prefs = ref.watch(v2PrefsProvider).value;
    final snapshot = ref.watch(v2HabitSnapshotProvider);

    final cashWallet = wallets
        .where((w) => WalletType.fromDb(w.type) == WalletType.cash)
        .firstOrNull;
    final showCashCheck =
        cashWallet != null &&
        prefs != null &&
        DateTime.now()
                .difference(prefs.lastCashCheckAt ?? cashWallet.createdAt)
                .inDays >=
            7;

    final now = DateTime.now();
    final weekKey =
        '${now.year}-W${DateFormat('D').format(now).padLeft(3, '0').substring(0, 2)}';
    final showWeeklyAudit =
        settings?.weeklyDigestEnabled != false &&
        snapshot.mysteryAuditTitle != null &&
        snapshot.mysteryAuditDetail != null &&
        prefs?.dismissedAuditWeek != weekKey;

    final rows = <Widget>[
      for (final item in dueRecurring.take(2))
        _DueBillRow(item: item, colors: colors),
      for (final person in dueSoonPeople.take(3))
        _DuePersonRow(person: person, today: today, colors: colors),
      if (showCashCheck)
        _CashRealityRow(
          cashWallet: cashWallet,
          settings: settings,
          colors: colors,
        ),
      if (showWeeklyAudit)
        _WeeklyAuditRow(
          title: snapshot.mysteryAuditTitle!,
          detail: snapshot.mysteryAuditDetail!,
          weekKey: weekKey,
          colors: colors,
        ),
    ];

    if (rows.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        Row(
          children: [
            Text(
              'Needs attention',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: colors.warning.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${rows.length}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: colors.warning,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LiquidGlassCard(
          fallbackColor: colors.softSurface,
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                rows[i],
                if (i < rows.length - 1)
                  Divider(height: 1, color: colors.hairline),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _DueBillRow extends ConsumerWidget {
  const _DueBillRow({required this.item, required this.colors});

  final RecurringWithDetails item;
  final SemanticMoneyColors colors;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = item.rule;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          Icon(LucideIcons.repeat, size: 18, color: colors.warning),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  'Bill due ${DateFormat('dd MMM').format(r.nextDueDate)}${item.wallet != null ? ' • ${item.wallet!.name}' : ''}',
                  style: TextStyle(fontSize: 12, color: colors.mutedText),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          MoneyText(r.amount, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(width: 8),
          FilledButton.tonal(
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              minimumSize: const Size(0, 32),
            ),
            onPressed: () => ref.read(ledgerDaoProvider).payRecurringRule(r.id),
            child: const Text('Pay'),
          ),
        ],
      ),
    );
  }
}

class _DuePersonRow extends StatelessWidget {
  const _DuePersonRow({
    required this.person,
    required this.today,
    required this.colors,
  });

  final Person person;
  final DateTime today;
  final SemanticMoneyColors colors;

  @override
  Widget build(BuildContext context) {
    final d = DateTime(
      person.nextDueDate!.year,
      person.nextDueDate!.month,
      person.nextDueDate!.day,
    );
    final diff = d.difference(today).inDays;
    final dueText = diff < 0
        ? 'Overdue by ${-diff}d'
        : (diff == 0 ? 'Due today' : 'Due in ${diff}d');
    final isGet = person.netBalance > 0;

    return InkWell(
      onTap: () => context.push('/people/${person.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Icon(
              LucideIcons.bellRing,
              size: 18,
              color: diff <= 0 ? colors.warning : colors.mutedText,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    person.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '${isGet ? "You'll get" : 'You owe'} • $dueText',
                    style: TextStyle(fontSize: 12, color: colors.mutedText),
                  ),
                ],
              ),
            ),
            MoneyText(
              person.netBalance.abs(),
              color: isGet ? colors.income : colors.expense,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _CashRealityRow extends ConsumerWidget {
  const _CashRealityRow({
    required this.cashWallet,
    required this.settings,
    required this.colors,
  });

  final Wallet cashWallet;
  final AppSetting? settings;
  final SemanticMoneyColors colors;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          const Icon(LucideIcons.banknote, size: 18, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Still ${formatCurrencyRaw(cashWallet.currentBalance, settings)} in ${cashWallet.name}?',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                Text(
                  '7-day cash reality check',
                  style: TextStyle(fontSize: 12, color: colors.mutedText),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () =>
                showV2CashAdjustDialog(context, ref, cashWallet, settings),
            child: const Text('Adjust'),
          ),
          FilledButton.tonal(
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              minimumSize: const Size(0, 32),
            ),
            onPressed: () =>
                ref.read(v2PrefsProvider.notifier).markCashCheckedNow(),
            child: const Text('Exact'),
          ),
        ],
      ),
    );
  }
}

class _WeeklyAuditRow extends ConsumerWidget {
  const _WeeklyAuditRow({
    required this.title,
    required this.detail,
    required this.weekKey,
    required this.colors,
  });

  final String title;
  final String detail;
  final String weekKey;
  final SemanticMoneyColors colors;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      child: Row(
        children: [
          const Icon(LucideIcons.sparkles, size: 18, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  detail,
                  style: TextStyle(fontSize: 12, color: colors.mutedText),
                ),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () =>
                ref.read(v2PrefsProvider.notifier).dismissWeeklyAudit(weekKey),
            icon: Icon(LucideIcons.x, size: 16, color: colors.mutedText),
          ),
        ],
      ),
    );
  }
}

/// Horizontal compact wallet strip + quiet planning links for Goals & Recurring.
class WalletsAndPlanningSection extends StatelessWidget {
  const WalletsAndPlanningSection({
    super.key,
    required this.wallets,
    required this.goals,
    required this.dueRecurringCount,
  });

  final List<Wallet> wallets;
  final List<SavingsGoal> goals;
  final int dueRecurringCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.moneyColors;
    final activeGoals = goals.where((g) => !g.isCompleted).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Wallets',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            TextButton(
              onPressed: () => context.go('/wallets'),
              child: const Text('See all'),
            ),
          ],
        ),
        if (wallets.isEmpty)
          LiquidGlassCard(
            fallbackColor: colors.softSurface,
            child: ListTile(
              dense: true,
              leading: Icon(LucideIcons.wallet, color: colors.mutedText),
              title: const Text('No wallets yet'),
              trailing: TextButton(
                onPressed: () => context.go('/wallets'),
                child: const Text('Add wallet'),
              ),
            ),
          )
        else
          SizedBox(
            height: 76,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: wallets.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final w = wallets[index];
                return SizedBox(
                  width: 148,
                  child: LiquidGlassCard(
                    borderRadius: 14,
                    fallbackColor: colors.softSurface,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => context.push('/wallets/${w.id}'),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  IconCatalog.byName(w.iconName),
                                  size: 15,
                                  color: Color(w.colorHex),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    w.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ],
                            ),
                            MoneyText(
                              w.currentBalance,
                              color: w.currentBalance < 0
                                  ? colors.warning
                                  : null,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _PlanningPill(
                icon: LucideIcons.piggyBank,
                iconColor: colors.income,
                title: 'Goals',
                subtitle: goals.isEmpty ? 'Add goal' : '$activeGoals active',
                onTap: () => context.push('/goals'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _PlanningPill(
                icon: LucideIcons.repeat,
                iconColor: dueRecurringCount > 0
                    ? colors.warning
                    : colors.transfer,
                title: 'Recurring',
                subtitle: dueRecurringCount > 0
                    ? '$dueRecurringCount due'
                    : 'All clear',
                highlightSubtitle: dueRecurringCount > 0,
                onTap: () => context.push('/recurring'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PlanningPill extends StatelessWidget {
  const _PlanningPill({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.highlightSubtitle = false,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool highlightSubtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.moneyColors;
    return LiquidGlassCard(
      borderRadius: 14,
      fallbackColor: colors.softSurface,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(icon, size: 17, color: iconColor),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: highlightSubtitle
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: highlightSubtitle
                            ? colors.warning
                            : colors.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                LucideIcons.chevronRight,
                size: 15,
                color: colors.mutedText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Recent activity grouped by calendar day (Today / Yesterday / date) inside
/// one cohesive ledger surface.
class GroupedRecentActivity extends StatelessWidget {
  const GroupedRecentActivity({
    super.key,
    required this.recentTxs,
    required this.today,
    required this.hasDuePeople,
  });

  final List<TxWithDetails> recentTxs;
  final DateTime today;
  final bool hasDuePeople;

  String _dayLabel(DateTime occurredAt) {
    final d = DateTime(occurredAt.year, occurredAt.month, occurredAt.day);
    final diff = today.difference(d).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return DateFormat('EEE, MMM d').format(d);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.moneyColors;
    final grouped = <DateTime, List<TxWithDetails>>{};
    for (final item in recentTxs) {
      final dt = item.transaction.occurredAt;
      final key = DateTime(dt.year, dt.month, dt.day);
      grouped.putIfAbsent(key, () => <TxWithDetails>[]).add(item);
    }
    final sortedDays = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent activity',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            TextButton(
              onPressed: () => context.go('/transactions'),
              child: const Text('See all'),
            ),
          ],
        ),
        if (recentTxs.isEmpty)
          EmptyStateCard(
            icon: LucideIcons.circlePlus,
            title: 'Your ledger is open',
            subtitle:
                'Log your first spend or income in 3 seconds to see today\'s pace.',
            action: FilledButton(
              onPressed: () => showQuickAddSheet(context),
              child: const Text('Log First Entry'),
            ),
          )
        else ...[
          LiquidGlassCard(
            fallbackColor: colors.softSurface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var dIdx = 0; dIdx < sortedDays.length; dIdx++) ...[
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      14,
                      dIdx == 0 ? 12 : 10,
                      14,
                      4,
                    ),
                    child: Text(
                      _dayLabel(sortedDays[dIdx]),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: colors.mutedText,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                  for (
                    var tIdx = 0;
                    tIdx < grouped[sortedDays[dIdx]]!.length;
                    tIdx++
                  ) ...[
                    TransactionTile(
                      item: grouped[sortedDays[dIdx]]![tIdx],
                      onTap: () => showQuickAddSheet(
                        context,
                        existingTx: grouped[sortedDays[dIdx]]![tIdx],
                      ),
                    ),
                    if (tIdx < grouped[sortedDays[dIdx]]!.length - 1 ||
                        dIdx < sortedDays.length - 1)
                      Divider(height: 1, color: colors.hairline),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          V2NextStepCard(hasDuePeople: hasDuePeople),
        ],
      ],
    );
  }
}
