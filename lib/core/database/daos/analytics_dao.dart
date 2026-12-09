import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/enums.dart';
import '../tables/tables.dart';

part 'analytics_dao.g.dart';

class PeriodSummary {
  const PeriodSummary({
    required this.totalIncome,
    required this.totalExpense,
  });

  final int totalIncome;
  final int totalExpense;

  int get netSavings => totalIncome - totalExpense;
  double get savingsRate =>
      totalIncome <= 0 ? 0 : (netSavings / totalIncome) * 100;
}

class CategoryBreakdownItem {
  const CategoryBreakdownItem({
    required this.category,
    required this.totalAmount,
    required this.transactionCount,
  });

  final Category category;
  final int totalAmount;
  final int transactionCount;
}

class CashflowBucket {
  const CashflowBucket({
    required this.label,
    required this.income,
    required this.expense,
  });

  final String label;
  final int income;
  final int expense;
}

class PayeeInsight {
  const PayeeInsight({
    required this.name,
    required this.count,
    required this.totalAmount,
  });

  final String name;
  final int count;
  final int totalAmount;
}

class CategoryDeltaInsight {
  const CategoryDeltaInsight({
    required this.category,
    required this.currentAmount,
    required this.previousAmount,
  });

  final Category category;
  final int currentAmount;
  final int previousAmount;

  int get deltaAmount => currentAmount - previousAmount;
  double? get percentChange => previousAmount <= 0
      ? null
      : ((currentAmount - previousAmount) / previousAmount) * 100;
}

class UnusualSpendAlert {
  const UnusualSpendAlert({
    required this.title,
    required this.subtitle,
    required this.amount,
  });

  final String title;
  final String subtitle;
  final int amount;
}

class MonthlyInsights {
  const MonthlyInsights({
    required this.currentExpense,
    required this.previousExpense,
    required this.currentIncome,
    required this.previousIncome,
    required this.avgDailySpend,
    required this.projectedMonthExpense,
    required this.elapsedDays,
    required this.daysInMonth,
    required this.topPayees,
    required this.topCategoryChange,
    required this.unusualAlerts,
  });

  final int currentExpense;
  final int previousExpense;
  final int currentIncome;
  final int previousIncome;
  final int avgDailySpend;
  final int projectedMonthExpense;
  final int elapsedDays;
  final int daysInMonth;
  final List<PayeeInsight> topPayees;
  final CategoryDeltaInsight? topCategoryChange;
  final List<UnusualSpendAlert> unusualAlerts;

  double? get expenseChangePercent => previousExpense <= 0
      ? null
      : ((currentExpense - previousExpense) / previousExpense) * 100;

  double? get incomeChangePercent => previousIncome <= 0
      ? null
      : ((currentIncome - previousIncome) / previousIncome) * 100;
}

class PeriodAnalytics {
  const PeriodAnalytics({
    required this.summary,
    required this.expenseBreakdown,
    required this.incomeBreakdown,
    required this.cashflowBuckets,
  });

  final PeriodSummary summary;
  final List<CategoryBreakdownItem> expenseBreakdown;
  final List<CategoryBreakdownItem> incomeBreakdown;
  final List<CashflowBucket> cashflowBuckets;
}

@DriftAccessor(tables: [Transactions, Categories])
class AnalyticsDao extends DatabaseAccessor<AppDatabase>
    with _$AnalyticsDaoMixin {
  AnalyticsDao(super.db);

  Stream<PeriodSummary> watchPeriodSummary(DateTime start, DateTime end) {
    final query = select(transactions)
      ..where(
        (t) =>
            t.deletedAt.isNull() &
            t.occurredAt.isBiggerOrEqualValue(start) &
            t.occurredAt.isSmallerOrEqualValue(end) &
            t.type.isIn([TxType.income.dbValue, TxType.expense.dbValue]),
      );

    return query.watch().map((rows) {
      var inc = 0;
      var exp = 0;
      for (final tx in rows) {
        if (tx.type == TxType.income.dbValue) {
          inc += tx.amount;
        } else if (tx.type == TxType.expense.dbValue) {
          exp += tx.amount;
        }
      }
      return PeriodSummary(totalIncome: inc, totalExpense: exp);
    });
  }

  Stream<PeriodAnalytics> watchPeriodAnalytics({
    required DateTime start,
    required DateTime end,
    required bool groupByMonth,
  }) {
    final query = select(transactions).join([
      leftOuterJoin(categories, categories.id.equalsExp(transactions.categoryId)),
    ])
      ..where(
        transactions.deletedAt.isNull() &
            transactions.occurredAt.isBiggerOrEqualValue(start) &
            transactions.occurredAt.isSmallerOrEqualValue(end) &
            transactions.type.isIn([TxType.income.dbValue, TxType.expense.dbValue]),
      );

    return query.watch().map((rows) {
      var totalInc = 0;
      var totalExp = 0;

      final expTotals = <int, int>{};
      final expCounts = <int, int>{};
      final incTotals = <int, int>{};
      final incCounts = <int, int>{};
      final catMap = <int, Category>{};
      final bucketIncome = <int, int>{};
      final bucketExpense = <int, int>{};

      for (final r in rows) {
        final tx = r.readTable(transactions);
        final cat = r.readTableOrNull(categories);
        if (cat != null) {
          catMap[cat.id] = cat;
        }

        final bucketKey = groupByMonth ? tx.occurredAt.month : tx.occurredAt.day;

        if (tx.type == TxType.income.dbValue) {
          totalInc += tx.amount;
          bucketIncome[bucketKey] = (bucketIncome[bucketKey] ?? 0) + tx.amount;
          if (cat != null) {
            incTotals[cat.id] = (incTotals[cat.id] ?? 0) + tx.amount;
            incCounts[cat.id] = (incCounts[cat.id] ?? 0) + 1;
          }
        } else if (tx.type == TxType.expense.dbValue) {
          totalExp += tx.amount;
          bucketExpense[bucketKey] = (bucketExpense[bucketKey] ?? 0) + tx.amount;
          if (cat != null) {
            expTotals[cat.id] = (expTotals[cat.id] ?? 0) + tx.amount;
            expCounts[cat.id] = (expCounts[cat.id] ?? 0) + 1;
          }
        }
      }

      List<CategoryBreakdownItem> buildList(
        Map<int, int> totals,
        Map<int, int> counts,
      ) {
        final items = totals.entries
            .where((e) => catMap.containsKey(e.key))
            .map(
              (e) => CategoryBreakdownItem(
                category: catMap[e.key]!,
                totalAmount: e.value,
                transactionCount: counts[e.key] ?? 0,
              ),
            )
            .toList()
          ..sort((a, b) => b.totalAmount.compareTo(a.totalAmount));
        return items;
      }

      final buckets = <CashflowBucket>[];
      if (groupByMonth) {
        const monthNames = [
          'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
          'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
        ];
        for (var m = 1; m <= 12; m++) {
          buckets.add(
            CashflowBucket(
              label: monthNames[m - 1],
              income: bucketIncome[m] ?? 0,
              expense: bucketExpense[m] ?? 0,
            ),
          );
        }
      } else {
        final daysInRange = end.difference(start).inDays + 1;
        final maxDay = daysInRange.clamp(1, 31);
        for (var d = 1; d <= maxDay; d++) {
          buckets.add(
            CashflowBucket(
              label: d.toString(),
              income: bucketIncome[d] ?? 0,
              expense: bucketExpense[d] ?? 0,
            ),
          );
        }
      }

      return PeriodAnalytics(
        summary: PeriodSummary(
          totalIncome: totalInc,
          totalExpense: totalExp,
        ),
        expenseBreakdown: buildList(expTotals, expCounts),
        incomeBreakdown: buildList(incTotals, incCounts),
        cashflowBuckets: buckets,
      );
    });
  }

  Stream<MonthlyInsights> watchMonthlyInsights(DateTime monthAnchor) {
    final monthStart = DateTime(monthAnchor.year, monthAnchor.month, 1);
    final monthEnd = DateTime(
      monthAnchor.year,
      monthAnchor.month + 1,
      0,
      23,
      59,
      59,
    );
    final lookbackStart = DateTime(monthAnchor.year, monthAnchor.month - 3, 1);
    final prevMonthStart = DateTime(monthAnchor.year, monthAnchor.month - 1, 1);

    final query = select(transactions).join([
      leftOuterJoin(categories, categories.id.equalsExp(transactions.categoryId)),
    ])
      ..where(
        transactions.deletedAt.isNull() &
            transactions.occurredAt.isBiggerOrEqualValue(lookbackStart) &
            transactions.occurredAt.isSmallerOrEqualValue(monthEnd) &
            transactions.type.isIn([
              TxType.income.dbValue,
              TxType.expense.dbValue,
            ]),
      );

    return query.watch().map((rows) {
      var curExp = 0;
      var prevExp = 0;
      var curInc = 0;
      var prevInc = 0;

      final curCatExp = <int, int>{};
      final prevCatExp = <int, int>{};
      final histCatExp = <int, Map<String, int>>{};
      final catMap = <int, Category>{};

      final payeeStats = <String, ({String label, int count, int total})>{};
      final curExpenseTxs = <({int amount, String label})>[];

      for (final row in rows) {
        final tx = row.readTable(transactions);
        final cat = row.readTableOrNull(categories);
        if (cat != null) catMap[cat.id] = cat;

        final inCurrent = !tx.occurredAt.isBefore(monthStart);
        final inPrevious =
            !inCurrent && !tx.occurredAt.isBefore(prevMonthStart);

        if (tx.type == TxType.income.dbValue) {
          if (inCurrent) {
            curInc += tx.amount;
          } else if (inPrevious) {
            prevInc += tx.amount;
          }
          continue;
        }

        if (inCurrent) {
          curExp += tx.amount;
          if (cat != null) {
            curCatExp[cat.id] = (curCatExp[cat.id] ?? 0) + tx.amount;
          }
          final rawNote = (tx.note ?? '').trim();
          final displayLabel = rawNote.isNotEmpty
              ? rawNote
              : (cat?.name ?? 'Expense');
          final key = displayLabel.toLowerCase();
          final existing = payeeStats[key];
          payeeStats[key] = (
            label: existing?.label ?? displayLabel,
            count: (existing?.count ?? 0) + 1,
            total: (existing?.total ?? 0) + tx.amount,
          );
          curExpenseTxs.add((amount: tx.amount, label: displayLabel));
        } else {
          if (inPrevious) {
            prevExp += tx.amount;
            if (cat != null) {
              prevCatExp[cat.id] = (prevCatExp[cat.id] ?? 0) + tx.amount;
            }
          }
          if (cat != null) {
            final ym =
                '${tx.occurredAt.year}-${tx.occurredAt.month.toString().padLeft(2, '0')}';
            final bucket = histCatExp.putIfAbsent(cat.id, () => <String, int>{});
            bucket[ym] = (bucket[ym] ?? 0) + tx.amount;
          }
        }
      }

      final now = DateTime.now();
      final daysInMonth = DateTime(monthAnchor.year, monthAnchor.month + 1, 0).day;
      final isCurrentMonth =
          monthAnchor.year == now.year && monthAnchor.month == now.month;
      final elapsedDays = isCurrentMonth
          ? now.day.clamp(1, daysInMonth)
          : daysInMonth;
      final avgDaily = curExp ~/ elapsedDays;
      final projected = isCurrentMonth
          ? ((curExp / elapsedDays) * daysInMonth).round()
          : curExp;

      final topPayees = payeeStats.values
          .map(
            (v) => PayeeInsight(
              name: v.label,
              count: v.count,
              totalAmount: v.total,
            ),
          )
          .toList()
        ..sort((a, b) {
          final cmp = b.totalAmount.compareTo(a.totalAmount);
          return cmp != 0 ? cmp : b.count.compareTo(a.count);
        });

      CategoryDeltaInsight? topDelta;
      var maxAbsDelta = 0;
      final catIds = {...curCatExp.keys, ...prevCatExp.keys};
      for (final id in catIds) {
        final cat = catMap[id];
        if (cat == null) continue;
        final cAmt = curCatExp[id] ?? 0;
        final pAmt = prevCatExp[id] ?? 0;
        final absDiff = (cAmt - pAmt).abs();
        if (absDiff > maxAbsDelta && (cAmt > 0 || pAmt > 0)) {
          maxAbsDelta = absDiff;
          topDelta = CategoryDeltaInsight(
            category: cat,
            currentAmount: cAmt,
            previousAmount: pAmt,
          );
        }
      }

      final alerts = <UnusualSpendAlert>[];
      for (final entry in curCatExp.entries) {
        final cat = catMap[entry.key];
        final prevMonths = histCatExp[entry.key];
        if (cat == null || prevMonths == null || prevMonths.isEmpty) continue;
        final sumPrev = prevMonths.values.fold<int>(0, (s, v) => s + v);
        final avgPrev = sumPrev / prevMonths.length;
        if (avgPrev > 0 && entry.value >= avgPrev * 1.5) {
          final pct = (((entry.value - avgPrev) / avgPrev) * 100).round();
          alerts.add(
            UnusualSpendAlert(
              title: '${cat.name} +$pct%',
              subtitle: 'Higher than your ${prevMonths.length}-mo average',
              amount: entry.value,
            ),
          );
        }
      }
      if (curExpenseTxs.length >= 3 && curExp > 0) {
        final avgTx = curExp / curExpenseTxs.length;
        curExpenseTxs.sort((a, b) => b.amount.compareTo(a.amount));
        final biggest = curExpenseTxs.first;
        if (biggest.amount >= avgTx * 2.5) {
          alerts.add(
            UnusualSpendAlert(
              title: biggest.label,
              subtitle:
                  '${(biggest.amount / avgTx).toStringAsFixed(1)}× your average expense this month',
              amount: biggest.amount,
            ),
          );
        }
      }

      return MonthlyInsights(
        currentExpense: curExp,
        previousExpense: prevExp,
        currentIncome: curInc,
        previousIncome: prevInc,
        avgDailySpend: avgDaily,
        projectedMonthExpense: projected,
        elapsedDays: elapsedDays,
        daysInMonth: daysInMonth,
        topPayees: topPayees.take(5).toList(),
        topCategoryChange: topDelta,
        unusualAlerts: alerts.take(3).toList(),
      );
    });
  }
}
