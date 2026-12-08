import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/icon_catalog.dart';
import '../../core/database/daos/analytics_dao.dart';
import '../../core/database/daos/ledger_dao.dart';
import '../../core/providers/app_providers.dart';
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

    final periodTitle = _yearly
        ? '${_anchor.year}'
        : DateFormat('MMMM yyyy').format(_anchor);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
        actions: [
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

                  // Full 52-week GitHub-style Activity Heatmap
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Activity Heatmap (1 Year)',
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
