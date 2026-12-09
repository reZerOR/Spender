import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/icon_catalog.dart';
import '../../core/database/app_database.dart';
import '../../core/database/daos/analytics_dao.dart';
import '../../core/database/daos/ledger_dao.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/pdf_statement_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/money_text.dart';
import '../engagement/activity_heatmap.dart';
import '../engagement/share_card_sheet.dart';
import '../engagement/v2_engagement_service.dart';
import '../transactions/quick_add_sheet.dart';
import '../transactions/transactions_screen.dart';

class AnalyticsPeriodQuery {
  const AnalyticsPeriodQuery({
    required this.start,
    required this.end,
    required this.groupByMonth,
  });

  final DateTime start;
  final DateTime end;
  final bool groupByMonth;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AnalyticsPeriodQuery &&
          runtimeType == other.runtimeType &&
          start == other.start &&
          end == other.end &&
          groupByMonth == other.groupByMonth;

  @override
  int get hashCode => Object.hash(start, end, groupByMonth);
}

final periodAnalyticsProvider = StreamProvider.autoDispose
    .family<PeriodAnalytics, AnalyticsPeriodQuery>((ref, query) {
  return ref.watch(analyticsDaoProvider).watchPeriodAnalytics(
        start: query.start,
        end: query.end,
        groupByMonth: query.groupByMonth,
      );
});

final monthlyInsightsProvider = StreamProvider.autoDispose
    .family<MonthlyInsights, DateTime>((ref, anchor) {
  return ref.watch(analyticsDaoProvider).watchMonthlyInsights(anchor);
});

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  bool _yearly = false;
  bool _showIncomeBreakdown = false;
  DateTime _anchor = DateTime(DateTime.now().year, DateTime.now().month, 1);

  DateTime get _start => _yearly
      ? DateTime(_anchor.year, 1, 1)
      : DateTime(_anchor.year, _anchor.month, 1);

  DateTime get _end => _yearly
      ? DateTime(_anchor.year, 12, 31, 23, 59, 59)
      : DateTime(_anchor.year, _anchor.month + 1, 0, 23, 59, 59);

  void _shiftPeriod(int delta) {
    setState(() {
      _anchor = _yearly
          ? DateTime(_anchor.year + delta, 1, 1)
          : DateTime(_anchor.year, _anchor.month + delta, 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final analyticsAsync = ref.watch(
      periodAnalyticsProvider(
        AnalyticsPeriodQuery(
          start: _start,
          end: _end,
          groupByMonth: _yearly,
        ),
      ),
    );
    final colors = context.moneyColors;
    final settings = ref.watch(settingsStreamProvider).value;
    final str = ref.watch(appStringsProvider);
    final insightsAsync = !_yearly
        ? ref.watch(monthlyInsightsProvider(_anchor))
        : null;

    final periodTitle = _yearly
        ? formatLocalizedDigits('${_anchor.year}', settings)
        : formatLocalizedDigits(
            DateFormat('MMMM yyyy').format(_anchor),
            settings,
          );

    return Scaffold(
      appBar: AppBar(
        title: Text(str.analytics),
        actions: [
          IconButton(
            tooltip: str.exportPdf,
            icon: const Icon(LucideIcons.fileText),
            onPressed: () async {
              final data = analyticsAsync.value;
              if (data == null) return;
              final txs = await ref
                  .read(ledgerDaoProvider)
                  .watchTransactions(
                    TxFilter(startDate: _start, endDate: _end),
                  )
                  .first;
              await PdfStatementService.exportMonthlyStatement(
                periodStart: _start,
                currencyCode: settings?.currencyCode ?? 'BDT',
                decimalDigits: settings?.decimalDigits ?? 2,
                analytics: data,
                transactions: txs,
                insights: insightsAsync?.value,
              );
            },
          ),
          IconButton(
            onPressed: () => showShareSummarySheet(
              context,
              initialYearly: _yearly,
              initialAnchor: _anchor,
            ),
            icon: const Icon(LucideIcons.share2),
            tooltip: 'Share Clarity Card',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          Row(
            children: [
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: false, label: Text('Month')),
                  ButtonSegment(value: true, label: Text('Year')),
                ],
                selected: {_yearly},
                onSelectionChanged: (v) => setState(() => _yearly = v.first),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => _shiftPeriod(-1),
                icon: const Icon(LucideIcons.chevronLeft),
              ),
              Text(
                periodTitle,
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              IconButton(
                onPressed: () => _shiftPeriod(1),
                icon: const Icon(LucideIcons.chevronRight),
              ),
            ],
          ),
          const SizedBox(height: 12),
          analyticsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text('Error: $e'),
            data: (data) {
              final summary = data.summary;
              final breakdown = _showIncomeBreakdown
                  ? data.incomeBreakdown
                  : data.expenseBreakdown;
              final breakdownTotal = breakdown.fold<int>(
                0,
                (s, e) => s + e.totalAmount,
              );

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _kpiCard(
                          context,
                          'Income',
                          summary.totalIncome,
                          colors.income,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _kpiCard(
                          context,
                          'Expense',
                          summary.totalExpense,
                          colors.expense,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Card(
                    color: colors.cardSurface,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Net Savings',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(color: colors.mutedText),
                              ),
                              MoneyText(
                                summary.netSavings,
                                showPlusSign: true,
                                color: summary.netSavings >= 0
                                    ? colors.income
                                    : colors.expense,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                          if (summary.totalIncome > 0)
                            Chip(
                              label: Text(
                                'Savings rate ${summary.savingsRate.toStringAsFixed(0)}%',
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  if (!_yearly && insightsAsync?.value != null) ...[
                    _MonthlyInsightsSection(
                      insights: insightsAsync!.value!,
                      settings: settings,
                      str: str,
                    ),
                    const SizedBox(height: 18),
                  ],

                  // Full 52-week GitHub-style Activity Heatmap
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        str.activityHeatmap,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      TextButton.icon(
                        onPressed: () => showShareSummarySheet(
                          context,
                          initialYearly: _yearly,
                          initialAnchor: _anchor,
                        ),
                        icon: const Icon(LucideIcons.share2, size: 17),
                        label: const Text('Share Card'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: ActivityHeatmapGrid(
                        activityMap: ref.watch(dailyActivityMapProvider),
                        settings: ref.watch(settingsStreamProvider).value,
                        weeksCount: 52,
                        cellSize: 11,
                        cellGap: 3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Cashflow Bar Chart
                  Text(
                    'Cashflow (${_yearly ? 'Monthly' : 'Daily'})',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
                      child: SizedBox(
                        height: 200,
                        child: _CashflowBarChart(
                          buckets: data.cashflowBuckets,
                          incomeColor: colors.income,
                          expenseColor: colors.expense,
                          mutedColor: colors.mutedText,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Category Breakdown
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'By Category',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      SegmentedButton<bool>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(value: false, label: Text('Expense')),
                          ButtonSegment(value: true, label: Text('Income')),
                        ],
                        selected: {_showIncomeBreakdown},
                        onSelectionChanged: (v) =>
                            setState(() => _showIncomeBreakdown = v.first),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (breakdown.isEmpty)
                    EmptyStateCard(
                      icon: LucideIcons.chartPie,
                      title: 'No entries in this period',
                      subtitle:
                          'Record expenses or income in this period to view category breakdowns.',
                      action: Wrap(
                        spacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          OutlinedButton(
                            onPressed: () {
                              final allTxs = ref
                                  .read(allTransactionsForHabitProvider)
                                  .value;
                              if (allTxs != null && allTxs.isNotEmpty) {
                                final latest = allTxs.first.transaction.occurredAt;
                                setState(() {
                                  _anchor = DateTime(latest.year, latest.month, 1);
                                });
                              } else {
                                context.push('/budgets');
                              }
                            },
                            child: Text(
                              (ref
                                          .read(allTransactionsForHabitProvider)
                                          .value
                                          ?.isNotEmpty ??
                                      false)
                                  ? 'Jump to Latest Active'
                                  : 'Set Budgets',
                            ),
                          ),
                          FilledButton(
                            onPressed: () => showQuickAddSheet(context),
                            child: const Text('Log Entry Now'),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: SizedBox(
                          height: 190,
                          child: PieChart(
                            PieChartData(
                              centerSpaceRadius: 48,
                              sectionsSpace: 2,
                              sections: breakdown.map((item) {
                                final pct = breakdownTotal > 0
                                    ? (item.totalAmount / breakdownTotal) * 100
                                    : 0.0;
                                return PieChartSectionData(
                                  color: Color(item.category.colorHex),
                                  value: item.totalAmount.toDouble(),
                                  radius: 42,
                                  title: pct >= 8
                                      ? '${pct.toStringAsFixed(0)}%'
                                      : '',
                                  titleStyle: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Card(
                      child: Column(
                        children: [
                          for (var i = 0; i < breakdown.length; i++) ...[
                            Builder(
                              builder: (context) {
                                final item = breakdown[i];
                                final pct = breakdownTotal > 0
                                    ? (item.totalAmount / breakdownTotal)
                                    : 0.0;
                                final catColor = Color(item.category.colorHex);
                                return InkWell(
                                  onTap: () {
                                    ref.read(txFilterProvider.notifier).update(
                                          (_) => TxFilter(
                                            categoryId: item.category.id,
                                            startDate: _start,
                                            endDate: _end,
                                          ),
                                        );
                                    context.go('/transactions');
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      children: [
                                        Row(
                                          children: [
                                            CircleAvatar(
                                              radius: 16,
                                              backgroundColor: catColor
                                                  .withValues(alpha: 0.14),
                                              child: Icon(
                                                IconCatalog.byName(
                                                  item.category.iconName,
                                                ),
                                                size: 16,
                                                color: catColor,
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Text(
                                                item.category.name,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              '${(pct * 100).toStringAsFixed(1)}%  ',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: colors.mutedText,
                                              ),
                                            ),
                                            MoneyText(
                                              item.totalAmount,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        LinearProgressIndicator(
                                          value: pct.clamp(0.0, 1.0),
                                          minHeight: 5,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          color: catColor,
                                          backgroundColor:
                                              catColor.withValues(alpha: 0.14),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                            if (i < breakdown.length - 1)
                              const Divider(height: 1),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _kpiCard(
    BuildContext context,
    String title,
    int amount,
    Color color,
  ) {
    final colors = context.moneyColors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: colors.mutedText),
            ),
            const SizedBox(height: 4),
            MoneyText(
              amount,
              color: color,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _CashflowBarChart extends StatelessWidget {
  const _CashflowBarChart({
    required this.buckets,
    required this.incomeColor,
    required this.expenseColor,
    required this.mutedColor,
  });

  final List<CashflowBucket> buckets;
  final Color incomeColor;
  final Color expenseColor;
  final Color mutedColor;

  @override
  Widget build(BuildContext context) {
    final maxMinor = buckets.fold<int>(0, (maxVal, b) {
      final m = b.income > b.expense ? b.income : b.expense;
      return m > maxVal ? m : maxVal;
    });
    if (maxMinor == 0) {
      return Center(
        child: Text(
          'No cashflow activity in this period',
          style: TextStyle(color: mutedColor),
        ),
      );
    }

    final step = buckets.length > 15 ? 5 : 1;

    return BarChart(
      BarChartData(
        maxY: maxMinor.toDouble() * 1.15,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (val, meta) {
                final idx = val.toInt();
                if (idx < 0 || idx >= buckets.length) return const SizedBox();
                if (idx % step != 0) return const SizedBox();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    buckets[idx].label,
                    style: TextStyle(fontSize: 10, color: mutedColor),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < buckets.length; i++)
            BarChartGroupData(
              x: i,
              barsSpace: 2,
              barRods: [
                BarChartRodData(
                  toY: buckets[i].income.toDouble(),
                  color: incomeColor,
                  width: buckets.length > 15 ? 4 : 8,
                  borderRadius: BorderRadius.circular(2),
                ),
                BarChartRodData(
                  toY: buckets[i].expense.toDouble(),
                  color: expenseColor,
                  width: buckets.length > 15 ? 4 : 8,
                  borderRadius: BorderRadius.circular(2),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _MonthlyInsightsSection extends StatelessWidget {
  const _MonthlyInsightsSection({
    required this.insights,
    required this.settings,
    required this.str,
  });

  final MonthlyInsights insights;
  final AppSetting? settings;
  final AppStrings str;

  @override
  Widget build(BuildContext context) {
    final colors = context.moneyColors;
    final budgetCap = settings?.monthlyBudgetMinor ?? 0;
    final expDeltaPct = insights.expenseChangePercent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          str.monthlyReview,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        str.avgDailySpend,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: colors.mutedText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      MoneyText(
                        insights.avgDailySpend,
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
            const SizedBox(width: 10),
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        str.monthForecast,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: colors.mutedText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      MoneyText(
                        insights.projectedMonthExpense,
                        color: budgetCap > 0 &&
                                insights.projectedMonthExpense > budgetCap
                            ? colors.expense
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
          ],
        ),
        if (expDeltaPct != null || insights.topCategoryChange != null) ...[
          const SizedBox(height: 8),
          Card(
            color: colors.softSurface,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (expDeltaPct != null)
                    Row(
                      children: [
                        Icon(
                          expDeltaPct > 0
                              ? LucideIcons.trendingUp
                              : LucideIcons.trendingDown,
                          size: 16,
                          color:
                              expDeltaPct > 0 ? colors.expense : colors.income,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            formatLocalizedDigits(
                              str.isBn
                                  ? 'খরচ ${expDeltaPct >= 0 ? '+' : ''}${expDeltaPct.toStringAsFixed(0)}% ${str.vsLastMonth}'
                                  : 'Spending ${expDeltaPct >= 0 ? '+' : ''}${expDeltaPct.toStringAsFixed(0)}% ${str.vsLastMonth}',
                              settings,
                            ),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  if (insights.topCategoryChange != null) ...[
                    if (expDeltaPct != null) const SizedBox(height: 6),
                    Text(
                      () {
                        final delta = insights.topCategoryChange!;
                        final pct = delta.percentChange;
                        final pctText = pct != null
                            ? ' (${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(0)}%)'
                            : '';
                        return formatLocalizedDigits(
                          str.isBn
                              ? 'সবচেয়ে বড় পরিবর্তন: ${delta.category.name}$pctText'
                              : 'Biggest shift: ${delta.category.name}$pctText',
                          settings,
                        );
                      }(),
                      style: TextStyle(fontSize: 12, color: colors.mutedText),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
        if (insights.topPayees.isNotEmpty) ...[
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    str.topPayees,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (var i = 0; i < insights.topPayees.length; i++) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              formatLocalizedDigits(
                                '${insights.topPayees[i].name} · ${insights.topPayees[i].count}×',
                                settings,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                          MoneyText(
                            insights.topPayees[i].totalAmount,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (i < insights.topPayees.length - 1)
                      Divider(height: 1, color: colors.hairline),
                  ],
                ],
              ),
            ),
          ),
        ],
        if (insights.unusualAlerts.isNotEmpty) ...[
          const SizedBox(height: 8),
          Card(
            color: colors.warning.withValues(alpha: 0.1),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        LucideIcons.triangleAlert,
                        size: 16,
                        color: colors.warning,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        str.unusualSpend,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: colors.warning,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  for (final alert in insights.unusualAlerts)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              formatLocalizedDigits(
                                '${alert.title} — ${alert.subtitle}',
                                settings,
                              ),
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                          const SizedBox(width: 8),
                          MoneyText(
                            alert.amount,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
