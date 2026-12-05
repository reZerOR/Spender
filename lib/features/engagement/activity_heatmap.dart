import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/money_text.dart';
import 'v2_engagement_service.dart';

class ActivityHeatmapGrid extends StatefulWidget {
  const ActivityHeatmapGrid({
    super.key,
    required this.activityMap,
    required this.settings,
    this.weeksCount = 20,
    this.endDate,
    this.cellSize = 12,
    this.cellGap = 3,
    this.interactive = true,
  });

  final Map<DateTime, DayActivitySummary> activityMap;
  final AppSetting? settings;
  final int weeksCount;
  final DateTime? endDate;
  final double cellSize;
  final double cellGap;
  final bool interactive;

  @override
  State<ActivityHeatmapGrid> createState() => _ActivityHeatmapGridState();
}

class _ActivityHeatmapGridState extends State<ActivityHeatmapGrid> {
  final _scrollCtrl = ScrollController();
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
      }
    });
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  Color _colorForLevel(int level, bool isDark) {
    if (isDark) {
      switch (level) {
        case 0:
          return const Color(0xFF201F1C);
        case 1:
          return const Color(0xFF164326);
        case 2:
          return const Color(0xFF226B3B);
        case 3:
          return const Color(0xFF369B55);
        default:
          return const Color(0xFF5DB872);
      }
    } else {
      switch (level) {
        case 0:
          return const Color(0xFFEBE5DA);
        case 1:
          return const Color(0xFFC5E5CF);
        case 2:
          return const Color(0xFF86CE9D);
        case 3:
          return const Color(0xFF47AB65);
        default:
          return const Color(0xFF22783C);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = context.moneyColors;

    final rawEnd = widget.endDate ?? DateTime.now();
    final endDay = DateTime(rawEnd.year, rawEnd.month, rawEnd.day);
    // Align grid columns to Monday..Sunday weeks, ending on the week containing endDay.
    final endWeekStart = endDay.subtract(Duration(days: endDay.weekday - 1));
    final firstWeekStart = endWeekStart.subtract(
      Duration(days: (widget.weeksCount - 1) * 7),
    );

    final colWidth = widget.cellSize + widget.cellGap;

    // Month labels above columns where a new month starts.
    final monthHeaders = <(int col, String label)>[];
    int? lastMonth;
    for (var col = 0; col < widget.weeksCount; col++) {
      final weekMon = firstWeekStart.add(Duration(days: col * 7));
      if (lastMonth != weekMon.month) {
        monthHeaders.add((col, DateFormat('MMM').format(weekMon)));
        lastMonth = weekMon.month;
      }
    }

    final selectedInfo =
        _selectedDay != null ? widget.activityMap[_selectedDay!] : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Weekday labels column
            Padding(
              padding: EdgeInsets.only(top: 18, right: 6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SizedBox(
                    height: widget.cellSize,
                    child: Text(
                      'Mon',
                      style: TextStyle(fontSize: 9, color: colors.mutedText),
                    ),
                  ),
                  SizedBox(height: widget.cellGap + widget.cellSize),
                  SizedBox(
                    height: widget.cellSize,
                    child: Text(
                      'Wed',
                      style: TextStyle(fontSize: 9, color: colors.mutedText),
                    ),
                  ),
                  SizedBox(height: widget.cellGap + widget.cellSize),
                  SizedBox(
                    height: widget.cellSize,
                    child: Text(
                      'Fri',
                      style: TextStyle(fontSize: 9, color: colors.mutedText),
                    ),
                  ),
                  SizedBox(height: widget.cellGap + widget.cellSize),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollCtrl,
                scrollDirection: Axis.horizontal,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 16,
                      width: widget.weeksCount * colWidth,
                      child: Stack(
                        children: monthHeaders.map((mh) {
                          return Positioned(
                            left: mh.$1 * colWidth,
                            child: Text(
                              mh.$2,
                              style: TextStyle(
                                fontSize: 10,
                                color: colors.mutedText,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: List.generate(widget.weeksCount, (col) {
                        final weekStart = firstWeekStart.add(
                          Duration(days: col * 7),
                        );
                        return Padding(
                          padding: EdgeInsets.only(
                            right: col < widget.weeksCount - 1
                                ? widget.cellGap
                                : 0,
                          ),
                          child: Column(
                            children: List.generate(7, (row) {
                              final day = weekStart.add(Duration(days: row));
                              final isFuture = day.isAfter(endDay);
                              final summary = widget.activityMap[day];
                              final level = isFuture
                                  ? -1
                                  : (summary?.intensityLevel ?? 0);
                              final isSelected = _selectedDay == day;

                              return Padding(
                                padding: EdgeInsets.only(
                                  bottom: row < 6 ? widget.cellGap : 0,
                                ),
                                child: GestureDetector(
                                  onTap: !widget.interactive || isFuture
                                      ? null
                                      : () => setState(() {
                                          _selectedDay =
                                              _selectedDay == day ? null : day;
                                        }),
                                  child: Container(
                                    width: widget.cellSize,
                                    height: widget.cellSize,
                                    decoration: BoxDecoration(
                                      color: isFuture
                                          ? Colors.transparent
                                          : _colorForLevel(level, isDark),
                                      borderRadius: BorderRadius.circular(2.5),
                                      border: isSelected
                                          ? Border.all(
                                              color: AppColors.primary,
                                              width: 1.4,
                                            )
                                          : (level == 0
                                              ? Border.all(
                                                  color: colors.hairline
                                                      .withValues(alpha: 0.4),
                                                  width: 0.5,
                                                )
                                              : null),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                _selectedDay == null
                    ? (widget.interactive
                        ? 'Tap a square to inspect day logs'
                        : '')
                    : '${DateFormat('dd MMM').format(_selectedDay!)}: ${selectedInfo?.logCount ?? 0} logs'
                        '${(selectedInfo?.expenseMinor ?? 0) > 0 ? ' • ${formatCurrencyRaw(selectedInfo!.expenseMinor, widget.settings)}' : ''}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: _selectedDay != null
                      ? Theme.of(context).colorScheme.onSurface
                      : colors.mutedText,
                  fontWeight:
                      _selectedDay != null ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Less ',
                  style: TextStyle(fontSize: 10, color: colors.mutedText),
                ),
                for (var lvl = 0; lvl <= 4; lvl++)
                  Container(
                    width: 10,
                    height: 10,
                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                    decoration: BoxDecoration(
                      color: _colorForLevel(lvl, isDark),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                Text(
                  ' More',
                  style: TextStyle(fontSize: 10, color: colors.mutedText),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
