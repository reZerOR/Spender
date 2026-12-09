import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'liquid_glass_surface.dart';

class SlideDateRangeResult {
  const SlideDateRangeResult({this.start, this.end, this.cleared = false});

  final DateTime? start;
  final DateTime? end;
  final bool cleared;
}

/// Opens a slide-friendly date range picker where pressing either Start or End
/// and sliding across the calendar moves only that endpoint while keeping the
/// rest of the selected range intact.
Future<SlideDateRangeResult?> showSlideDateRangeSheet(
  BuildContext context, {
  DateTime? initialStart,
  DateTime? initialEnd,
}) {
  return showModalBottomSheet<SlideDateRangeResult>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _SlideDateRangeSheet(
      initialStart: initialStart,
      initialEnd: initialEnd,
    ),
  );
}

enum _RangeEdge { start, end }

class _SlideDateRangeSheet extends StatefulWidget {
  const _SlideDateRangeSheet({this.initialStart, this.initialEnd});

  final DateTime? initialStart;
  final DateTime? initialEnd;

  @override
  State<_SlideDateRangeSheet> createState() => _SlideDateRangeSheetState();
}

class _SlideDateRangeSheetState extends State<_SlideDateRangeSheet> {
  late DateTime _start;
  late DateTime _end;
  late DateTime _displayMonth;
  _RangeEdge _activeEdge = _RangeEdge.start;

  /// Fixed opposite date held steady while the user drags a handle.
  DateTime? _dragAnchor;

  static DateTime _dayOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  @override
  void initState() {
    super.initState();
    final now = _dayOnly(DateTime.now());
    final rawStart = widget.initialStart != null
        ? _dayOnly(widget.initialStart!)
        : DateTime(now.year, now.month, 1);
    final rawEnd =
        widget.initialEnd != null ? _dayOnly(widget.initialEnd!) : now;
    if (rawStart.isAfter(rawEnd)) {
      _start = rawEnd;
      _end = rawStart;
    } else {
      _start = rawStart;
      _end = rawEnd;
    }
    _displayMonth = DateTime(_end.year, _end.month, 1);
  }

  List<DateTime?> _monthCells() {
    final firstDay = DateTime(_displayMonth.year, _displayMonth.month, 1);
    final daysInMonth =
        DateTime(_displayMonth.year, _displayMonth.month + 1, 0).day;
    // Monday = 1 ... Sunday = 7 -> leading blanks 0..6
    final leadingBlanks = firstDay.weekday - 1;
    final cells = <DateTime?>[
      for (var i = 0; i < leadingBlanks; i++) null,
      for (var d = 1; d <= daysInMonth; d++)
        DateTime(_displayMonth.year, _displayMonth.month, d),
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    return cells;
  }

  DateTime? _dayFromPosition(
    Offset localPos,
    Size gridSize,
    List<DateTime?> cells,
  ) {
    final rowCount = (cells.length / 7).ceil();
    if (rowCount == 0 || gridSize.width <= 0 || gridSize.height <= 0) {
      return null;
    }
    final col = ((localPos.dx / gridSize.width) * 7).floor().clamp(0, 6);
    final row = ((localPos.dy / gridSize.height) * rowCount).floor().clamp(
      0,
      rowCount - 1,
    );
    final idx = row * 7 + col;
    if (idx < 0 || idx >= cells.length) return null;
    return cells[idx];
  }

  void _beginSlide(DateTime day) {
    setState(() {
      if (day == _start && day != _end) {
        _activeEdge = _RangeEdge.start;
        _dragAnchor = _end;
      } else if (day == _end && day != _start) {
        _activeEdge = _RangeEdge.end;
        _dragAnchor = _start;
      } else if (_activeEdge == _RangeEdge.start) {
        _dragAnchor = _end;
        _applyDraggedDay(day);
      } else {
        _dragAnchor = _start;
        _applyDraggedDay(day);
      }
    });
  }

  void _updateSlide(DateTime day) {
    if (_dragAnchor == null) return;
    setState(() => _applyDraggedDay(day));
  }

  void _applyDraggedDay(DateTime day) {
    final anchor = _dragAnchor;
    if (anchor == null) return;
    if (day.isBefore(anchor)) {
      _start = day;
      _end = anchor;
      _activeEdge = _RangeEdge.start;
    } else {
      _start = anchor;
      _end = day;
      _activeEdge = _RangeEdge.end;
    }
  }

  void _endSlide() {
    _dragAnchor = null;
  }

  void _tapDay(DateTime day) {
    setState(() {
      if (day == _start && _start != _end) {
        _activeEdge = _RangeEdge.start;
        return;
      }
      if (day == _end && _start != _end) {
        _activeEdge = _RangeEdge.end;
        return;
      }
      if (_activeEdge == _RangeEdge.start) {
        if (!day.isAfter(_end)) {
          _start = day;
        } else {
          // Keep previous end intact as the start when moving past it.
          _start = _end;
          _end = day;
          _activeEdge = _RangeEdge.end;
        }
      } else {
        if (!day.isBefore(_start)) {
          _end = day;
        } else {
          // Keep previous start intact as the end when moving before it.
          _end = _start;
          _start = day;
          _activeEdge = _RangeEdge.start;
        }
      }
    });
  }

  void _applyPreset(DateTime start, DateTime end) {
    setState(() {
      _start = _dayOnly(start);
      _end = _dayOnly(end);
      _displayMonth = DateTime(_end.year, _end.month, 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.moneyColors;
    final primary = theme.colorScheme.primary;
    final isDark = theme.brightness == Brightness.dark;
    final now = _dayOnly(DateTime.now());
    final cells = _monthCells();
    final rowCount = (cells.length / 7).ceil();
    final daySpan = _end.difference(_start).inDays + 1;
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    final body = Padding(
      padding: EdgeInsets.fromLTRB(18, 10, 18, bottomPad + 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: colors.mutedText.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Filter by Date Range',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => Navigator.of(context).pop(
                  const SlideDateRangeResult(cleared: true),
                ),
                icon: const Icon(LucideIcons.rotateCcw, size: 15),
                label: const Text('Reset'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _presetChip('Today', () => _applyPreset(now, now)),
                _presetChip(
                  'Last 7 Days',
                  () => _applyPreset(now.subtract(const Duration(days: 6)), now),
                ),
                _presetChip(
                  'Last 30 Days',
                  () =>
                      _applyPreset(now.subtract(const Duration(days: 29)), now),
                ),
                _presetChip(
                  'This Month',
                  () => _applyPreset(DateTime(now.year, now.month, 1), now),
                ),
                _presetChip(
                  'Last Month',
                  () => _applyPreset(
                    DateTime(now.year, now.month - 1, 1),
                    DateTime(now.year, now.month, 0),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _EdgePillButton(
                  label: 'Start Date',
                  date: _start,
                  active: _activeEdge == _RangeEdge.start,
                  onTap: () => setState(() {
                    _activeEdge = _RangeEdge.start;
                    _displayMonth = DateTime(_start.year, _start.month, 1);
                  }),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Icon(
                  LucideIcons.arrowRight,
                  size: 16,
                  color: colors.mutedText,
                ),
              ),
              Expanded(
                child: _EdgePillButton(
                  label: 'End Date',
                  date: _end,
                  active: _activeEdge == _RangeEdge.end,
                  onTap: () => setState(() {
                    _activeEdge = _RangeEdge.end;
                    _displayMonth = DateTime(_end.year, _end.month, 1);
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Press & slide Start or End date across the calendar, or tap a pill to adjust one side.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.mutedText,
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => setState(() {
                  _displayMonth = DateTime(
                    _displayMonth.year,
                    _displayMonth.month - 1,
                    1,
                  );
                }),
                icon: const Icon(LucideIcons.chevronLeft, size: 18),
              ),
              Text(
                DateFormat('MMMM yyyy').format(_displayMonth),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              IconButton(
                onPressed: () => setState(() {
                  _displayMonth = DateTime(
                    _displayMonth.year,
                    _displayMonth.month + 1,
                    1,
                  );
                }),
                icon: const Icon(LucideIcons.chevronRight, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: const ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                .map(
                  (d) => Expanded(
                    child: Center(
                      child: Text(
                        d,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 6),
          LayoutBuilder(
            builder: (context, constraints) {
              const cellHeight = 42.0;
              final cellWidth = constraints.maxWidth / 7;
              final circleInset =
                  ((cellWidth - 34) / 2).clamp(0.0, cellWidth);
              final gridSize = Size(
                constraints.maxWidth,
                rowCount * cellHeight,
              );
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) {
                  final day = _dayFromPosition(
                    details.localPosition,
                    gridSize,
                    cells,
                  );
                  if (day != null) _tapDay(day);
                },
                onPanStart: (details) {
                  final day = _dayFromPosition(
                    details.localPosition,
                    gridSize,
                    cells,
                  );
                  if (day != null) _beginSlide(day);
                },
                onPanUpdate: (details) {
                  final day = _dayFromPosition(
                    details.localPosition,
                    gridSize,
                    cells,
                  );
                  if (day != null) _updateSlide(day);
                },
                onPanEnd: (_) => _endSlide(),
                onPanCancel: _endSlide,
                child: SizedBox(
                  height: gridSize.height,
                  child: Column(
                    children: [
                      for (var r = 0; r < rowCount; r++)
                        _buildCalendarRow(
                          rowDays: cells.sublist(r * 7, (r + 1) * 7),
                          cellHeight: cellHeight,
                          cellWidth: cellWidth,
                          circleInset: circleInset,
                          today: now,
                          primary: primary,
                          mutedText: colors.mutedText,
                          onSurface: theme.colorScheme.onSurface,
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(
                    SlideDateRangeResult(
                      start: _start,
                      end: DateTime(
                        _end.year,
                        _end.month,
                        _end.day,
                        23,
                        59,
                        59,
                      ),
                    ),
                  ),
                  child: Text(
                    'Apply ($daySpan ${daySpan == 1 ? 'day' : 'days'})',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (colors.isGlass) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        child: LiquidGlassSurface(
          borderRadius: 24,
          isDark: isDark,
          child: Material(
            type: MaterialType.transparency,
            borderRadius: BorderRadius.circular(24),
            clipBehavior: Clip.antiAlias,
            child: body,
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: theme.bottomSheetTheme.backgroundColor ?? colors.cardSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: colors.hairline)),
      ),
      child: body,
    );
  }

  Widget _buildCalendarRow({
    required List<DateTime?> rowDays,
    required double cellHeight,
    required double cellWidth,
    required double circleInset,
    required DateTime today,
    required Color primary,
    required Color mutedText,
    required Color onSurface,
  }) {
    int? firstInRange;
    int? lastInRange;
    if (_start != _end) {
      for (var c = 0; c < 7; c++) {
        final d = rowDays[c];
        if (d != null && !d.isBefore(_start) && !d.isAfter(_end)) {
          firstInRange ??= c;
          lastInRange = c;
        }
      }
    }

    final showBand =
        firstInRange != null &&
        lastInRange != null &&
        (firstInRange < lastInRange ||
            (rowDays[firstInRange] != _start && rowDays[lastInRange] != _end));

    return SizedBox(
      height: cellHeight,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (showBand)
            Positioned(
              top: 4,
              bottom: 4,
              left: firstInRange * cellWidth + circleInset,
              width:
                  ((lastInRange - firstInRange + 1) * cellWidth -
                          2 * circleInset)
                      .clamp(0.0, 7 * cellWidth),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(17),
                ),
              ),
            ),
          Row(
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(
                  child: _CalendarDayCell(
                    day: rowDays[c],
                    start: _start,
                    end: _end,
                    today: today,
                    primary: primary,
                    mutedText: mutedText,
                    onSurface: onSurface,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _presetChip(String label, VoidCallback onTap) {
    final colors = context.moneyColors;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          minimumSize: const Size(0, 32),
          side: BorderSide(color: colors.hairline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        child: Text(label),
      ),
    );
  }
}

class _EdgePillButton extends StatelessWidget {
  const _EdgePillButton({
    required this.label,
    required this.date,
    required this.active,
    required this.onTap,
  });

  final String label;
  final DateTime date;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.moneyColors;
    final primary = theme.colorScheme.primary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: active
              ? primary.withValues(alpha: 0.14)
              : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: active ? primary : colors.hairline,
            width: active ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: active ? primary : colors.mutedText,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              DateFormat('dd MMM yyyy').format(date),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  const _CalendarDayCell({
    required this.day,
    required this.start,
    required this.end,
    required this.today,
    required this.primary,
    required this.mutedText,
    required this.onSurface,
  });

  final DateTime? day;
  final DateTime start;
  final DateTime end;
  final DateTime today;
  final Color primary;
  final Color mutedText;
  final Color onSurface;

  @override
  Widget build(BuildContext context) {
    if (day == null) return const SizedBox.shrink();
    final d = day!;
    final isStart = d == start;
    final isEnd = d == end;
    final isSelectedEdge = isStart || isEnd;
    final inRange = !d.isBefore(start) && !d.isAfter(end);
    final isToday = d == today;

    return Center(
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isSelectedEdge ? primary : Colors.transparent,
          border: isToday && !isSelectedEdge
              ? Border.all(
                  color: primary.withValues(alpha: 0.65),
                  width: 1.2,
                )
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          '${d.day}',
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelectedEdge || isToday
                ? FontWeight.w700
                : FontWeight.w500,
            color: isSelectedEdge
                ? Colors.white
                : (inRange ? onSurface : onSurface.withValues(alpha: 0.85)),
          ),
        ),
      ),
    );
  }
}
