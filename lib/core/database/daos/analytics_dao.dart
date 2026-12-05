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
}
