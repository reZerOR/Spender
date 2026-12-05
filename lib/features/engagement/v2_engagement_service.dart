import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/daos/ledger_dao.dart';
import '../../core/database/tables/enums.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/notification_service.dart';
import '../../core/utils/money_formatter.dart';
import 'prefs_store_native.dart'
    if (dart.library.js_interop) 'prefs_store_web.dart';

enum CheckInMoment {
  evening('evening', 'Evening Wrap-up (9:00 PM)', 21, 0),
  lunch('lunch', 'Midday Lunch (2:00 PM)', 14, 0),
  morning('morning', 'Morning Commute (9:00 AM)', 9, 0),
  off('off', 'Off (No reminder)', 0, 0);

  const CheckInMoment(this.key, this.label, this.hour, this.minute);

  final String key;
  final String label;
  final int hour;
  final int minute;

  static CheckInMoment fromKey(String? key) => CheckInMoment.values.firstWhere(
    (e) => e.key == key,
    orElse: () => CheckInMoment.evening,
  );
}

class QuickLogPreset {
  const QuickLogPreset({
    required this.label,
    required this.amountMinor,
    required this.categoryId,
    required this.walletId,
    required this.iconName,
    required this.colorHex,
  });

  final String label;
  final int amountMinor;
  final int categoryId;
  final int walletId;
  final String iconName;
  final int colorHex;
}

class DayHabitDot {
  const DayHabitDot({
    required this.dayInitial,
    required this.logged,
    required this.isToday,
  });

  final String dayInitial;
  final bool logged;
  final bool isToday;
}

class V2HabitSnapshot {
  const V2HabitSnapshot({
    required this.currentStreakDays,
    required this.loggedToday,
    required this.weekDots,
    required this.totalEntries,
    required this.lastWalletId,
    required this.lastExpenseCategoryId,
    required this.lastIncomeCategoryId,
    required this.presets,
    required this.topCategoryName,
  });

  final int currentStreakDays;
  final bool loggedToday;
  final List<DayHabitDot> weekDots;
  final int totalEntries;
  final int? lastWalletId;
  final int? lastExpenseCategoryId;
  final int? lastIncomeCategoryId;
  final List<QuickLogPreset> presets;
  final String? topCategoryName;
}

class V2RewardInsight {
  const V2RewardInsight({
    required this.headline,
    required this.detail,
    required this.nextActionLabel,
    required this.nextActionRoute,
  });

  final String headline;
  final String detail;
  final String nextActionLabel;
  final String nextActionRoute;
}

class V2CheckInPrefsNotifier extends AsyncNotifier<CheckInMoment> {
  @override
  Future<CheckInMoment> build() async {
    try {
      final raw = await readCheckInPrefsJson();
      if (raw == null || raw.isEmpty) return CheckInMoment.evening;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return CheckInMoment.fromKey(map['checkInMoment'] as String?);
    } catch (_) {
      return CheckInMoment.evening;
    }
  }

  Future<void> setCheckInMoment(CheckInMoment moment) async {
    state = AsyncData(moment);
    try {
      await writeCheckInPrefsJson(jsonEncode({'checkInMoment': moment.key}));
    } catch (_) {}

    if (moment == CheckInMoment.off) {
      await NotificationService.instance.cancelDailyCheckIn();
    } else {
      final copy = switch (moment) {
        CheckInMoment.evening => (
          'Before today ends',
          '10 seconds to keep Hand Cash & Bank in sync.',
        ),
        CheckInMoment.lunch => (
          'Midday spend check',
          'Log lunch or pocket cash before it fades from memory.',
        ),
        CheckInMoment.morning => (
          'Start the day clear',
          'Check who owes you or log your morning commute.',
        ),
        CheckInMoment.off => ('', ''),
      };
      await NotificationService.instance.scheduleDailyCheckIn(
        hour: moment.hour,
        minute: moment.minute,
        title: copy.$1,
        body: copy.$2,
      );
    }
  }
}

final v2CheckInMomentProvider =
    AsyncNotifierProvider<V2CheckInPrefsNotifier, CheckInMoment>(
      V2CheckInPrefsNotifier.new,
    );

final allTransactionsForHabitProvider =
    StreamProvider<List<TxWithDetails>>((ref) {
  return ref.watch(ledgerDaoProvider).watchTransactions(const TxFilter());
});

class DayActivitySummary {
  const DayActivitySummary({
    required this.logCount,
    required this.expenseCount,
    required this.expenseMinor,
  });

  final int logCount;
  final int expenseCount;
  final int expenseMinor;

  /// Returns intensity 0..4 (more logs/expenses -> brighter square).
  int get intensityLevel {
    if (logCount <= 0) return 0;
    if (logCount == 1) return 1;
    if (logCount == 2) return 2;
    if (logCount == 3) return 3;
    return 4;
  }
}

final dailyActivityMapProvider = Provider<Map<DateTime, DayActivitySummary>>((ref) {
  final txs =
      ref.watch(allTransactionsForHabitProvider).value ??
      const <TxWithDetails>[];
  final map = <DateTime, DayActivitySummary>{};

  for (final item in txs) {
    final tx = item.transaction;
    final day = DateTime(
      tx.occurredAt.year,
      tx.occurredAt.month,
      tx.occurredAt.day,
    );
    final prev = map[day];
    final isExpense = item.txType == TxType.expense;
    map[day] = DayActivitySummary(
      logCount: (prev?.logCount ?? 0) + 1,
      expenseCount: (prev?.expenseCount ?? 0) + (isExpense ? 1 : 0),
      expenseMinor: (prev?.expenseMinor ?? 0) + (isExpense ? tx.amount : 0),
    );
  }
  return map;
});

final v2HabitSnapshotProvider = Provider<V2HabitSnapshot>((ref) {
  final txs =
      ref.watch(allTransactionsForHabitProvider).value ??
      const <TxWithDetails>[];
  final wallets = ref.watch(activeWalletsProvider).value ?? const <Wallet>[];
  final expCats =
      ref.watch(expenseCategoriesProvider).value ?? const <Category>[];

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  // Set of unique calendar days with >= 1 log ("1 log = day counted")
  final loggedDays = <DateTime>{};
  int? lastWalletId;
  int? lastExpCatId;
  int? lastIncCatId;

  final presetCounts = <String, ({TxWithDetails sample, int count})>{};
  final catTotals = <String, int>{};

  for (final item in txs) {
    final tx = item.transaction;
    final d = DateTime(
      tx.occurredAt.year,
      tx.occurredAt.month,
      tx.occurredAt.day,
    );
    loggedDays.add(d);

    lastWalletId ??= tx.walletId;
    if (item.txType == TxType.expense) {
      lastExpCatId ??= tx.categoryId;
      if (item.category != null) {
        catTotals[item.category!.name] =
            (catTotals[item.category!.name] ?? 0) + tx.amount;
      }
      if (tx.walletId != null && tx.categoryId != null) {
        final key = '${tx.categoryId}:${tx.walletId}:${tx.amount}';
        final existing = presetCounts[key];
        presetCounts[key] = (
          sample: item,
          count: (existing?.count ?? 0) + 1,
        );
      }
    } else if (item.txType == TxType.income) {
      lastIncCatId ??= tx.categoryId;
    }
  }

  final loggedToday = loggedDays.contains(today);

  // Calculate active streak ending today or yesterday
  var streak = 0;
  var cursor = loggedToday
      ? today
      : today.subtract(const Duration(days: 1));
  while (loggedDays.contains(cursor)) {
    streak++;
    cursor = cursor.subtract(const Duration(days: 1));
  }

  const weekdayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  final weekDots = <DayHabitDot>[];
  for (var offset = 6; offset >= 0; offset--) {
    final day = today.subtract(Duration(days: offset));
    weekDots.add(
      DayHabitDot(
        dayInitial: weekdayLetters[day.weekday - 1],
        logged: loggedDays.contains(day),
        isToday: offset == 0,
      ),
    );
  }

  // Build up to 3 learned 1-tap presets (or sensible defaults if fresh)
  final sortedPresets = presetCounts.values.toList()
    ..sort((a, b) => b.count.compareTo(a.count));

  final activeWalletIds = wallets.map((w) => w.id).toSet();
  final presets = <QuickLogPreset>[];
  for (final entry in sortedPresets) {
    final s = entry.sample;
    if (s.wallet == null ||
        s.category == null ||
        !activeWalletIds.contains(s.wallet!.id)) {
      continue;
    }
    presets.add(
      QuickLogPreset(
        label: s.transaction.note?.isNotEmpty == true
            ? s.transaction.note!
            : s.category!.name,
        amountMinor: s.transaction.amount,
        categoryId: s.category!.id,
        walletId: s.wallet!.id,
        iconName: s.category!.iconName,
        colorHex: s.category!.colorHex,
      ),
    );
    if (presets.length >= 3) break;
  }

  String? topCategoryName;
  if (catTotals.isNotEmpty) {
    final sortedCats = catTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    topCategoryName = sortedCats.first.key;
  }

  if (lastWalletId != null && !activeWalletIds.contains(lastWalletId)) {
    lastWalletId = wallets.isNotEmpty ? wallets.first.id : null;
  }
  lastWalletId ??= wallets.isNotEmpty ? wallets.first.id : null;
  lastExpCatId ??= expCats.isNotEmpty ? expCats.first.id : null;

  return V2HabitSnapshot(
    currentStreakDays: streak,
    loggedToday: loggedToday,
    weekDots: weekDots,
    totalEntries: txs.length,
    lastWalletId: lastWalletId,
    lastExpenseCategoryId: lastExpCatId,
    lastIncomeCategoryId: lastIncCatId,
    presets: presets,
    topCategoryName: topCategoryName,
  );
});

class V2RewardGenerator {
  V2RewardGenerator._();

  static final _rng = Random();

  static V2RewardInsight buildAfterSave({
    required TxType savedType,
    required int savedAmount,
    required AppSetting? settings,
    required V2HabitSnapshot snapshot,
    required List<TxWithDetails> allTxs,
    required List<Person> people,
  }) {
    final candidates = <V2RewardInsight>[];
    final amtStr = MoneyFormatter.format(
      savedAmount,
      symbol: settings?.currencySymbol ?? '৳',
      decimalDigits: settings?.decimalDigits ?? 2,
    );

    // 1. Streak celebration (especially on fresh or milestone days)
    final effectiveStreak =
        snapshot.loggedToday ? snapshot.currentStreakDays : snapshot.currentStreakDays + 1;
    if (effectiveStreak >= 2) {
      candidates.add(
        V2RewardInsight(
          headline: '$effectiveStreak-day clarity streak!',
          detail: 'Saved $amtStr. Small daily logs keep your wallets honest.',
          nextActionLabel: 'View Analytics',
          nextActionRoute: '/analytics',
        ),
      );
    }

    // 2. 7-day average comparison for expenses
    if (savedType == TxType.expense) {
      final now = DateTime.now();
      final weekAgo = now.subtract(const Duration(days: 7));
      final recentExpenses = allTxs.where(
        (t) =>
            t.txType == TxType.expense &&
            t.transaction.occurredAt.isAfter(weekAgo),
      );
      if (recentExpenses.length >= 3) {
        final avg = recentExpenses.fold<int>(
              0,
              (s, e) => s + e.transaction.amount,
            ) ~/
            recentExpenses.length;
        if (savedAmount < avg) {
          final pct = (((avg - savedAmount) / avg) * 100).round();
          candidates.add(
            V2RewardInsight(
              headline: '$pct% lighter than your 7-day average',
              detail: 'Logged $amtStr — nice restraint today.',
              nextActionLabel: 'See Breakdown',
              nextActionRoute: '/analytics',
            ),
          );
        }
      }
    }

    // 3. People receivable/payable nudge
    final unsettled = people.where((p) => p.netBalance != 0).toList();
    if (unsettled.isNotEmpty) {
      final top = unsettled.first;
      final topAmt = MoneyFormatter.format(
        top.netBalance.abs(),
        symbol: settings?.currencySymbol ?? '৳',
        decimalDigits: settings?.decimalDigits ?? 2,
      );
      candidates.add(
        V2RewardInsight(
          headline: top.netBalance > 0
              ? 'Reminder: ${top.name} owes you $topAmt'
              : 'Heads up: You owe ${top.name} $topAmt',
          detail: 'Saved $amtStr. Want to check or settle with ${top.name}?',
          nextActionLabel: 'Open People',
          nextActionRoute: '/people',
        ),
      );
    }

    // 4. Top category insight
    if (snapshot.topCategoryName != null) {
      candidates.add(
        V2RewardInsight(
          headline: 'Entry #${snapshot.totalEntries + 1} recorded',
          detail:
              'Saved $amtStr. Top spending category so far: ${snapshot.topCategoryName}.',
          nextActionLabel: 'Analytics',
          nextActionRoute: '/analytics',
        ),
      );
    }

    // 5. Fallback crisp confirmation
    candidates.add(
      V2RewardInsight(
        headline: 'Logged $amtStr in seconds',
        detail: 'Every tracked rupee/taka builds a sharper money picture.',
        nextActionLabel: 'History',
        nextActionRoute: '/transactions',
      ),
    );

    return candidates[_rng.nextInt(candidates.length)];
  }
}
