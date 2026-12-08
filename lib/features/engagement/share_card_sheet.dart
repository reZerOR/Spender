import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/database/app_database.dart';
import '../../core/database/daos/ledger_dao.dart';
import '../../core/database/tables/enums.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/money_formatter.dart';
import '../../core/widgets/money_text.dart';
import 'v2_engagement_service.dart';

Future<void> showShareSummarySheet(
  BuildContext context, {
  bool initialYearly = false,
  DateTime? initialAnchor,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => ShareSummarySheet(
      initialYearly: initialYearly,
      initialAnchor: initialAnchor,
    ),
  );
}

class _PeriodCardStats {
  const _PeriodCardStats({
    required this.totalExpenseMinor,
    required this.totalIncomeMinor,
    required this.totalLogs,
    required this.daysLogged,
    required this.totalDaysInPeriod,
    required this.peakDay,
    required this.peakDayLogs,
    required this.dayMap,
    this.topCategory,
    this.topCategoryMinor = 0,
  });

  final int totalExpenseMinor;
  final int totalIncomeMinor;
  final int totalLogs;
  final int daysLogged;
  final int totalDaysInPeriod;
  final DateTime? peakDay;
  final int peakDayLogs;
  final Map<DateTime, DayActivitySummary> dayMap;
  final String? topCategory;
  final int topCategoryMinor;

  int get daysMissed => (totalDaysInPeriod - daysLogged).clamp(0, 366);
  int get netSaved => totalIncomeMinor - totalExpenseMinor;
  double get savingsRate =>
      totalIncomeMinor > 0 ? (netSaved / totalIncomeMinor) * 100 : 0.0;
}

class ShareSummarySheet extends ConsumerStatefulWidget {
  const ShareSummarySheet({
    super.key,
    this.initialYearly = false,
    this.initialAnchor,
  });

  final bool initialYearly;
  final DateTime? initialAnchor;

  @override
  ConsumerState<ShareSummarySheet> createState() => _ShareSummarySheetState();
}

class _ShareSummarySheetState extends ConsumerState<ShareSummarySheet> {
  final _cardKey = GlobalKey();
  late bool _yearly;
  bool _wrappedMode = false;
  late DateTime _anchor;
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    _yearly = widget.initialYearly;
    final now = widget.initialAnchor ?? DateTime.now();
    _anchor = DateTime(now.year, now.month, 1);
  }

  void _shift(int delta) {
    setState(() {
      _anchor = _yearly
          ? DateTime(_anchor.year + delta, 1, 1)
          : DateTime(_anchor.year, _anchor.month + delta, 1);
    });
  }

  _PeriodCardStats _computeStats(List<TxWithDetails> allTxs) {
    final start = _yearly
        ? DateTime(_anchor.year, 1, 1)
        : DateTime(_anchor.year, _anchor.month, 1);
    final end = _yearly
        ? DateTime(_anchor.year, 12, 31, 23, 59, 59)
        : DateTime(_anchor.year, _anchor.month + 1, 0, 23, 59, 59);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final endDay = DateTime(end.year, end.month, end.day);
    final effectiveEndDay = endDay.isAfter(today) && !start.isAfter(today)
        ? today
        : endDay;
    final totalDays = effectiveEndDay.isBefore(start)
        ? 0
        : effectiveEndDay.difference(start).inDays + 1;

    var totalExpense = 0;
    var totalIncome = 0;
    var totalLogs = 0;
    final dayMap = <DateTime, DayActivitySummary>{};
    final catMap = <String, int>{};

    for (final item in allTxs) {
      final tx = item.transaction;
      if (tx.occurredAt.isBefore(start) || tx.occurredAt.isAfter(end)) {
        continue;
      }
      totalLogs++;
      final isExp = item.txType == TxType.expense;
      final isInc = item.txType == TxType.income;
      if (isExp) {
        totalExpense += tx.amount;
        if (item.category != null) {
          catMap[item.category!.name] =
              (catMap[item.category!.name] ?? 0) + tx.amount;
        }
      }
      if (isInc) totalIncome += tx.amount;

      final day = DateTime(
        tx.occurredAt.year,
        tx.occurredAt.month,
        tx.occurredAt.day,
      );
      final prev = dayMap[day];
      dayMap[day] = DayActivitySummary(
        logCount: (prev?.logCount ?? 0) + 1,
        expenseCount: (prev?.expenseCount ?? 0) + (isExp ? 1 : 0),
        expenseMinor: (prev?.expenseMinor ?? 0) + (isExp ? tx.amount : 0),
      );
    }

    DateTime? peakDay;
    var peakLogs = 0;
    for (final entry in dayMap.entries) {
      if (entry.value.logCount > peakLogs ||
          (entry.value.logCount == peakLogs &&
              peakDay != null &&
              entry.value.expenseMinor > (dayMap[peakDay]?.expenseMinor ?? 0))) {
        peakLogs = entry.value.logCount;
        peakDay = entry.key;
      }
    }

    String? topCategory;
    var topCategoryMinor = 0;
    for (final e in catMap.entries) {
      if (e.value > topCategoryMinor) {
        topCategoryMinor = e.value;
        topCategory = e.key;
      }
    }

    return _PeriodCardStats(
      totalExpenseMinor: totalExpense,
      totalIncomeMinor: totalIncome,
      totalLogs: totalLogs,
      daysLogged: dayMap.length,
      totalDaysInPeriod: totalDays,
      peakDay: peakDay,
      peakDayLogs: peakLogs,
      dayMap: dayMap,
      topCategory: topCategory,
      topCategoryMinor: topCategoryMinor,
    );
  }

  Future<void> _sharePng(String periodLabel) async {
    setState(() => _sharing = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final bytes = byteData.buffer.asUint8List();
      final safeName = periodLabel.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');

      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              bytes,
              name: 'money_summary_$safeName.png',
              mimeType: 'image/png',
            ),
          ],
          text: 'My $periodLabel Money Clarity Card',
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not export card image: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final allTxs =
        ref.watch(allTransactionsForHabitProvider).value ??
        const <TxWithDetails>[];
    final settings = ref.watch(settingsStreamProvider).value;
    final habit = ref.watch(v2HabitSnapshotProvider);
    final colors = context.moneyColors;

    final stats = _computeStats(allTxs);
    final periodLabel = _yearly
        ? '${_anchor.year}'
        : DateFormat('MMMM yyyy').format(_anchor);

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: colors.hairline,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Share Clarity Card',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: false, label: Text('Month')),
                    ButtonSegment(value: true, label: Text('Year')),
                  ],
                  selected: {_yearly},
                  onSelectionChanged: (v) => setState(() => _yearly = v.first),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: () => _shift(-1),
                  icon: const Icon(LucideIcons.chevronLeft),
                ),
                Text(
                  periodLabel,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                IconButton(
                  onPressed: () => _shift(1),
                  icon: const Icon(LucideIcons.chevronRight),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Center(
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: false, label: Text('Heatmap')),
                  ButtonSegment(value: true, label: Text('Wrapped')),
                ],
                selected: {_wrappedMode},
                onSelectionChanged: (v) =>
                    setState(() => _wrappedMode = v.first),
              ),
            ),
            const SizedBox(height: 10),

            // Renderable PNG card
            RepaintBoundary(
              key: _cardKey,
              child: _ShareableSummaryCardGraphic(
                yearly: _yearly,
                wrappedMode: _wrappedMode,
                anchor: _anchor,
                periodLabel: periodLabel,
                stats: stats,
                settings: settings,
                currentStreak: habit.currentStreakDays,
              ),
            ),

            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _sharing ? null : () => _sharePng(periodLabel),
              icon: _sharing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(LucideIcons.share2),
              label: Text(
                _sharing ? 'Preparing Image...' : 'Share Card Image',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShareableSummaryCardGraphic extends StatelessWidget {
  const _ShareableSummaryCardGraphic({
    required this.yearly,
    required this.wrappedMode,
    required this.anchor,
    required this.periodLabel,
    required this.stats,
    required this.settings,
    required this.currentStreak,
  });

  final bool yearly;
  final bool wrappedMode;
  final DateTime anchor;
  final String periodLabel;
  final _PeriodCardStats stats;
  final AppSetting? settings;
  final int currentStreak;

  Color _cellColor(int level) {
    switch (level) {
      case 0:
        return const Color(0xFF262420);
      case 1:
        return const Color(0xFF164326);
      case 2:
        return const Color(0xFF226B3B);
      case 3:
        return const Color(0xFF369B55);
      default:
        return const Color(0xFF5DB872);
    }
  }

  @override
  Widget build(BuildContext context) {
    final peakText = stats.peakDay != null
        ? '${DateFormat('dd MMM').format(stats.peakDay!)} (${stats.peakDayLogs})'
        : 'None yet';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1F1D1A), Color(0xFF141311)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF38342E)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Image.asset(
                    'assets/icon/spender_mark.png',
                    width: 18,
                    height: 18,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'SPENDAR',
                    style: TextStyle(
                      color: Color(0xFFA09D96),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  periodLabel,
                  style: const TextStyle(
                    color: Color(0xFFFAF9F5),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            yearly ? 'THIS YEAR EXPENSE' : 'THIS MONTH EXPENSE',
            style: const TextStyle(
              color: Color(0xFFA09D96),
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            formatCurrencyRaw(stats.totalExpenseMinor, settings),
            style: const TextStyle(
              color: Color(0xFFFAF9F5),
              fontSize: 30,
              fontWeight: FontWeight.w800,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _statBox(
                  'Days Logged',
                  '${stats.daysLogged} / ${stats.totalDaysInPeriod}',
                  const Color(0xFF5DB872),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _statBox(
                  'Days Missed',
                  '${stats.daysMissed} days',
                  const Color(0xFFE36B6B),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _statBox(
                  'Peak Day',
                  peakText,
                  AppColors.accentAmber,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (wrappedMode)
            _buildWrappedStory()
          else if (yearly)
            _buildYearlyGrid()
          else
            _buildMonthlyGrid(),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                currentStreak > 0
                    ? '🔥 $currentStreak-day streak • ${stats.totalLogs} logs'
                    : '${stats.totalLogs} logs in $periodLabel',
                style: const TextStyle(
                  color: Color(0xFFA09D96),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Row(
                children: [
                  const Text(
                    'Less ',
                    style: TextStyle(color: Color(0xFF8E8B82), fontSize: 10),
                  ),
                  for (var lvl = 0; lvl <= 4; lvl++)
                    Container(
                      width: 9,
                      height: 9,
                      margin: const EdgeInsets.symmetric(horizontal: 1.5),
                      decoration: BoxDecoration(
                        color: _cellColor(lvl),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  const Text(
                    ' More',
                    style: TextStyle(color: Color(0xFF8E8B82), fontSize: 10),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statBox(String label, String value, Color accent) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF252320),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF33302B)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFFA09D96), fontSize: 10),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: accent,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWrappedStory() {
    final topCat = stats.topCategory ?? 'No expenses yet';
    final topCatAmt = stats.topCategory != null
        ? formatCurrencyRaw(stats.topCategoryMinor, settings)
        : '-';
    final netLabel = MoneyFormatter.format(
      stats.netSaved,
      symbol: settings?.currencySymbol ?? '৳',
      decimalDigits: settings?.decimalDigits ?? 2,
      showPlusSign: true,
    );
    final rateText = stats.totalIncomeMinor > 0
        ? '${stats.savingsRate.toStringAsFixed(0)}% saved'
        : '${stats.totalLogs} total logs';

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _statBox(
                'Top Category',
                '$topCat\n$topCatAmt',
                AppColors.primary,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _statBox(
                'Net Cashflow',
                '$netLabel\n$rateText',
                stats.netSaved >= 0
                    ? const Color(0xFF5DB872)
                    : const Color(0xFFE36B6B),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _statBox(
                'Total Income',
                formatCurrencyRaw(stats.totalIncomeMinor, settings),
                const Color(0xFF5DB872),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _statBox(
                'Clarity Streak',
                '$currentStreak days active',
                AppColors.accentAmber,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMonthlyGrid() {
    final firstDay = DateTime(anchor.year, anchor.month, 1);
    final daysInMonth = DateTime(anchor.year, anchor.month + 1, 0).day;
    final leadingBlanks = firstDay.weekday - 1; // Mon=0 .. Sun=6
    final totalCells = leadingBlanks + daysInMonth;
    final rows = (totalCells / 7).ceil();
    const weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: weekdays
              .map(
                (w) => Expanded(
                  child: Center(
                    child: Text(
                      w,
                      style: const TextStyle(
                        color: Color(0xFF8E8B82),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 6),
        for (var r = 0; r < rows; r++)
          Padding(
            padding: EdgeInsets.only(bottom: r < rows - 1 ? 5 : 0),
            child: Row(
              children: List.generate(7, (c) {
                final idx = r * 7 + c;
                final dayNum = idx - leadingBlanks + 1;
                if (dayNum < 1 || dayNum > daysInMonth) {
                  return const Expanded(child: SizedBox(height: 24));
                }
                final day = DateTime(anchor.year, anchor.month, dayNum);
                final summary = stats.dayMap[day];
                final level = summary?.intensityLevel ?? 0;
                return Expanded(
                  child: Container(
                    height: 24,
                    margin: const EdgeInsets.symmetric(horizontal: 2.5),
                    decoration: BoxDecoration(
                      color: _cellColor(level),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Center(
                      child: Text(
                        '$dayNum',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight:
                              level > 0 ? FontWeight.w700 : FontWeight.w400,
                          color: level >= 3
                              ? const Color(0xFF0E1F13)
                              : const Color(0xFFA09D96),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }

  Widget _buildYearlyGrid() {
    final jan1 = DateTime(anchor.year, 1, 1);
    final dec31 = DateTime(anchor.year, 12, 31);
    final firstMonday = jan1.subtract(Duration(days: jan1.weekday - 1));
    final totalWeeks = ((dec31.difference(firstMonday).inDays) / 7).ceil() + 1;

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 1.8;
        final cellSize =
            ((constraints.maxWidth - (gap * (totalWeeks - 1))) / totalWeeks)
                .clamp(3.0, 8.0);
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(totalWeeks, (col) {
            final weekStart = firstMonday.add(Duration(days: col * 7));
            return Padding(
              padding: EdgeInsets.only(
                right: col < totalWeeks - 1 ? gap : 0,
              ),
              child: Column(
                children: List.generate(7, (row) {
                  final day = weekStart.add(Duration(days: row));
                  final inYear = day.year == anchor.year;
                  final level = inYear
                      ? (stats.dayMap[day]?.intensityLevel ?? 0)
                      : -1;
                  return Padding(
                    padding: EdgeInsets.only(bottom: row < 6 ? gap : 0),
                    child: Container(
                      width: cellSize,
                      height: cellSize,
                      decoration: BoxDecoration(
                        color: inYear ? _cellColor(level) : Colors.transparent,
                        borderRadius: BorderRadius.circular(1.2),
                      ),
                    ),
                  );
                }),
              ),
            );
          }),
        );
      },
    );
  }
}
