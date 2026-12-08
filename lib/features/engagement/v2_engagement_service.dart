import 'dart:async';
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

class V2PrefsState {
  const V2PrefsState({
    this.checkInMoment = CheckInMoment.evening,
    this.shieldMonthKey,
    this.shieldUsedCount = 0,
    this.lastCashCheckAt,
    this.dismissedAuditWeek,
  });

  final CheckInMoment checkInMoment;
  final String? shieldMonthKey;
  final int shieldUsedCount;
  final DateTime? lastCashCheckAt;
  final String? dismissedAuditWeek;

  bool shieldAvailableFor(String monthKey) =>
      shieldMonthKey != monthKey || shieldUsedCount == 0;

  Map<String, dynamic> toJson() => {
    'checkInMoment': checkInMoment.key,
    'shieldMonthKey': shieldMonthKey,
    'shieldUsedCount': shieldUsedCount,
    'lastCashCheckAt': lastCashCheckAt?.toIso8601String(),
    'dismissedAuditWeek': dismissedAuditWeek,
  };

  factory V2PrefsState.fromJson(Map<String, dynamic> map) => V2PrefsState(
    checkInMoment: CheckInMoment.fromKey(map['checkInMoment'] as String?),
    shieldMonthKey: map['shieldMonthKey'] as String?,
    shieldUsedCount: (map['shieldUsedCount'] as int?) ?? 0,
    lastCashCheckAt: map['lastCashCheckAt'] != null
        ? DateTime.tryParse(map['lastCashCheckAt'] as String)
        : null,
    dismissedAuditWeek: map['dismissedAuditWeek'] as String?,
  );

  V2PrefsState copyWith({
    CheckInMoment? checkInMoment,
    String? shieldMonthKey,
    int? shieldUsedCount,
    DateTime? lastCashCheckAt,
    String? dismissedAuditWeek,
  }) => V2PrefsState(
    checkInMoment: checkInMoment ?? this.checkInMoment,
    shieldMonthKey: shieldMonthKey ?? this.shieldMonthKey,
    shieldUsedCount: shieldUsedCount ?? this.shieldUsedCount,
    lastCashCheckAt: lastCashCheckAt ?? this.lastCashCheckAt,
    dismissedAuditWeek: dismissedAuditWeek ?? this.dismissedAuditWeek,
  );
}

class V2PrefsNotifier extends AsyncNotifier<V2PrefsState> {
  @override
  Future<V2PrefsState> build() async {
    V2PrefsState loaded = const V2PrefsState();
    try {
      final raw = await readCheckInPrefsJson();
      if (raw != null && raw.isNotEmpty) {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        loaded = V2PrefsState.fromJson(map);
      }
    } catch (_) {}

    if (loaded.checkInMoment != CheckInMoment.off) {
      unawaited(
        _scheduleMoment(
          loaded.checkInMoment,
          requestPermission: false,
        ),
      );
    }
    return loaded;
  }

  Future<void> _save(V2PrefsState next) async {
    state = AsyncData(next);
    try {
      await writeCheckInPrefsJson(jsonEncode(next.toJson()));
    } catch (_) {}
  }

  Future<void> _scheduleMoment(
    CheckInMoment moment, {
    String? customBody,
    required bool requestPermission,
  }) async {
    if (moment == CheckInMoment.off) {
      await NotificationService.instance.cancelDailyCheckIn();
      return;
    }
    final copy = switch (moment) {
      CheckInMoment.evening => (
        'Before today ends',
        customBody ?? '10 seconds to keep Hand Cash & Bank in sync.',
      ),
      CheckInMoment.lunch => (
        'Midday spend check',
        customBody ?? 'Log lunch or pocket cash before it fades from memory.',
      ),
      CheckInMoment.morning => (
        'Start the day clear',
        customBody ?? 'Check who owes you or log your morning commute.',
      ),
      CheckInMoment.off => ('', ''),
    };
    await NotificationService.instance.scheduleDailyCheckIn(
      hour: moment.hour,
      minute: moment.minute,
      title: copy.$1,
      body: copy.$2,
      requestPermission: requestPermission,
    );
  }

  Future<void> setCheckInMoment(
    CheckInMoment moment, {
    String? customBody,
  }) async {
    final current = state.value ?? const V2PrefsState();
    await _save(current.copyWith(checkInMoment: moment));
    await _scheduleMoment(
      moment,
      customBody: customBody,
      requestPermission: true,
    );
  }

  Future<void> markCashCheckedNow() async {
    final current = state.value ?? const V2PrefsState();
    await _save(current.copyWith(lastCashCheckAt: DateTime.now()));
  }

  Future<void> consumeMonthlyShield(String monthKey) async {
    final current = state.value ?? const V2PrefsState();
    await _save(
      current.copyWith(shieldMonthKey: monthKey, shieldUsedCount: 1),
    );
  }

  Future<void> dismissWeeklyAudit(String weekKey) async {
    final current = state.value ?? const V2PrefsState();
    await _save(current.copyWith(dismissedAuditWeek: weekKey));
  }
}

final v2PrefsProvider = AsyncNotifierProvider<V2PrefsNotifier, V2PrefsState>(
  V2PrefsNotifier.new,
);

/// Backwards-compatible adapter for Onboarding & Settings check-in moment selector.
class V2CheckInPrefsNotifier extends AsyncNotifier<CheckInMoment> {
  @override
  Future<CheckInMoment> build() async {
    final prefs = await ref.watch(v2PrefsProvider.future);
    return prefs.checkInMoment;
  }

  Future<void> setCheckInMoment(
    CheckInMoment moment, {
    String? customBody,
  }) async {
    state = AsyncData(moment);
    await ref
        .read(v2PrefsProvider.notifier)
        .setCheckInMoment(moment, customBody: customBody);
  }
}

final v2CheckInMomentProvider =
    AsyncNotifierProvider<V2CheckInPrefsNotifier, CheckInMoment>(
      V2CheckInPrefsNotifier.new,
    );

class V2HabitSnapshot {
  const V2HabitSnapshot({
    required this.currentStreakDays,
    required this.loggedToday,
    required this.shieldActive,
    required this.weekDots,
    required this.totalEntries,
    required this.activeMonthsCount,
    required this.settledPeopleCount,
    required this.lastWalletId,
    required this.lastExpenseCategoryId,
    required this.lastIncomeCategoryId,
    required this.presets,
    required this.topCategoryName,
    this.mysteryAuditTitle,
    this.mysteryAuditDetail,
  });

  final int currentStreakDays;
  final bool loggedToday;
  final bool shieldActive;
  final List<DayHabitDot> weekDots;
  final int totalEntries;
  final int activeMonthsCount;
  final int settledPeopleCount;
  final int? lastWalletId;
  final int? lastExpenseCategoryId;
  final int? lastIncomeCategoryId;
  final List<QuickLogPreset> presets;
  final String? topCategoryName;
  final String? mysteryAuditTitle;
  final String? mysteryAuditDetail;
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

int _countBackwardsStreak(Set<DateTime> loggedDays, DateTime startCursor) {
  var streak = 0;
  var cursor = startCursor;
  while (loggedDays.contains(cursor)) {
    streak++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return streak;
}

final v2HabitSnapshotProvider = Provider<V2HabitSnapshot>((ref) {
  final txs =
      ref.watch(allTransactionsForHabitProvider).value ??
      const <TxWithDetails>[];
  final wallets = ref.watch(activeWalletsProvider).value ?? const <Wallet>[];
  final expCats =
      ref.watch(expenseCategoriesProvider).value ?? const <Category>[];
  final people = ref.watch(peopleStreamProvider).value ?? const <Person>[];
  final settings = ref.watch(settingsStreamProvider).value;
  final prefs = ref.watch(v2PrefsProvider).value ?? const V2PrefsState();

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final monthKey = LedgerDao.monthKeyFor(now);

  // Set of unique calendar days with >= 1 log ("1 log = day counted")
  final loggedDays = <DateTime>{};
  final activeMonths = <String>{};
  int? lastWalletId;
  int? lastExpCatId;
  int? lastIncCatId;

  final presetCounts = <String, ({TxWithDetails sample, int count})>{};
  final catTotals = <String, int>{};

  // Weekly micro-spend audit data
  final weekAgo = today.subtract(const Duration(days: 6));
  final factor = (settings?.decimalDigits ?? 2) == 0 ? 1 : 100;
  final microCap = 100 * factor;
  var microCount = 0;
  var microTotal = 0;

  for (final item in txs) {
    final tx = item.transaction;
    final d = DateTime(
      tx.occurredAt.year,
      tx.occurredAt.month,
      tx.occurredAt.day,
    );
    loggedDays.add(d);
    activeMonths.add('${d.year}-${d.month}');

    lastWalletId ??= tx.walletId;
    if (item.txType == TxType.expense) {
      lastExpCatId ??= tx.categoryId;
      if (!d.isBefore(weekAgo) && tx.amount <= microCap) {
        microCount++;
        microTotal += tx.amount;
      }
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
  final yesterday = today.subtract(const Duration(days: 1));
  final twoDaysAgo = today.subtract(const Duration(days: 2));

  var streak = _countBackwardsStreak(
    loggedDays,
    loggedToday ? today : yesterday,
  );
  var shieldActive = false;

  // Monthly Streak Shield: 1 grace day per month once streak >= 7
  if (!loggedToday && !loggedDays.contains(yesterday)) {
    final priorStreak = _countBackwardsStreak(loggedDays, twoDaysAgo);
    if (priorStreak >= 7 && prefs.shieldAvailableFor(monthKey)) {
      streak = priorStreak;
      shieldActive = true;
    }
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

  String? auditTitle;
  String? auditDetail;
  if (microCount >= 3) {
    final totalFmt = MoneyFormatter.format(
      microTotal,
      symbol: settings?.currencySymbol ?? '৳',
      decimalDigits: settings?.decimalDigits ?? 2,
    );
    auditTitle = 'Weekly Micro-Spend Pattern';
    auditDetail =
        'You logged $microCount small spends totalling $totalFmt over the past 7 days.';
  }

  final settledPeopleCount = people.where((p) => p.netBalance == 0).length;

  return V2HabitSnapshot(
    currentStreakDays: streak,
    loggedToday: loggedToday,
    shieldActive: shieldActive,
    weekDots: weekDots,
    totalEntries: txs.length,
    activeMonthsCount: activeMonths.length,
    settledPeopleCount: settledPeopleCount,
    lastWalletId: lastWalletId,
    lastExpenseCategoryId: lastExpCatId,
    lastIncomeCategoryId: lastIncCatId,
    presets: presets,
    topCategoryName: topCategoryName,
    mysteryAuditTitle: auditTitle,
    mysteryAuditDetail: auditDetail,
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

    // 0. Contextual Bottomless Pit next steps for Transfer & Repayments
    if (savedType == TxType.transfer) {
      return V2RewardInsight(
        headline: 'Transferred $amtStr',
        detail: 'Need to record a bank or mobile transfer fee?',
        nextActionLabel: 'See Txns',
        nextActionRoute: '/transactions',
      );
    }

    // 1. Streak celebration (including protected shield days)
    final effectiveStreak = snapshot.loggedToday
        ? snapshot.currentStreakDays
        : snapshot.currentStreakDays + 1;
    if (effectiveStreak >= 2) {
      candidates.add(
        V2RewardInsight(
          headline: snapshot.shieldActive
              ? 'Streak Shield kept your $effectiveStreak-day streak alive!'
              : '$effectiveStreak-day clarity streak!',
          detail: 'Saved $amtStr. Small daily logs keep your wallets honest.',
          nextActionLabel: 'View Analytics',
          nextActionRoute: '/analytics',
        ),
      );
    }

    // 2. Zero-spend days gap before this expense
    if (savedType == TxType.expense) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final prevExpenses = allTxs
          .where((t) => t.txType == TxType.expense)
          .map(
            (t) => DateTime(
              t.transaction.occurredAt.year,
              t.transaction.occurredAt.month,
              t.transaction.occurredAt.day,
            ),
          )
          .where((d) => d.isBefore(today))
          .toList()
        ..sort((a, b) => b.compareTo(a));

      if (prevExpenses.isNotEmpty) {
        final zeroDays = today.difference(prevExpenses.first).inDays - 1;
        if (zeroDays >= 2) {
          candidates.add(
            V2RewardInsight(
              headline: 'First spend after $zeroDays zero-spend days!',
              detail: 'Logged $amtStr — strong restraint streak.',
              nextActionLabel: 'See Breakdown',
              nextActionRoute: '/analytics',
            ),
          );
        }
      }
    }

    // 3. 7-day average comparison for expenses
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
        if (avg > 0 && savedAmount < avg) {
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

    // 4. Month-over-month spend pace comparison
    final now = DateTime.now();
    final curStart = DateTime(now.year, now.month, 1);
    final prevStart = DateTime(now.year, now.month - 1, 1);
    final prevSameDayEnd = DateTime(now.year, now.month - 1, now.day, 23, 59, 59);
    var curExp = savedType == TxType.expense ? savedAmount : 0;
    var prevExp = 0;
    for (final t in allTxs) {
      if (t.txType != TxType.expense) continue;
      final dt = t.transaction.occurredAt;
      if (!dt.isBefore(curStart)) {
        curExp += t.transaction.amount;
      } else if (!dt.isBefore(prevStart) && !dt.isAfter(prevSameDayEnd)) {
        prevExp += t.transaction.amount;
      }
    }
    if (prevExp > curExp && prevExp - curExp > 0) {
      final savedDelta = MoneyFormatter.format(
        prevExp - curExp,
        symbol: settings?.currencySymbol ?? '৳',
        decimalDigits: settings?.decimalDigits ?? 2,
      );
      candidates.add(
        V2RewardInsight(
          headline: '$savedDelta leaner than last month so far',
          detail: 'Saved $amtStr. You are pacing well ahead of last month.',
          nextActionLabel: 'View Budgets',
          nextActionRoute: '/budgets',
        ),
      );
    }

    // 5. People receivable/payable nudge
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

    // 6. Top category milestone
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

    // 7. Fallback
    candidates.add(
      V2RewardInsight(
        headline: 'Logged $amtStr in seconds',
        detail: 'Every tracked entry sharpens your financial picture.',
        nextActionLabel: 'History',
        nextActionRoute: '/transactions',
      ),
    );

    return candidates[_rng.nextInt(candidates.length)];
  }
}
