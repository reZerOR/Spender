import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../database/daos/analytics_dao.dart';
import '../database/daos/backup_dao.dart';
import '../database/daos/ledger_dao.dart';
import '../database/tables/enums.dart';
import '../security/app_lock_service.dart';
import '../services/backup_service.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final ledgerDaoProvider = Provider<LedgerDao>((ref) {
  return ref.watch(appDatabaseProvider).ledgerDao;
});

final analyticsDaoProvider = Provider<AnalyticsDao>((ref) {
  return ref.watch(appDatabaseProvider).analyticsDao;
});

final backupDaoProvider = Provider<BackupDao>((ref) {
  return ref.watch(appDatabaseProvider).backupDao;
});

final appLockServiceProvider = Provider<AppLockService>((ref) {
  return AppLockService();
});

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(ref.watch(backupDaoProvider));
});

/// True when the app is currently locked behind PIN/Biometric.
class LockStateNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setLocked(bool locked) => state = locked;
}

final isAppLockedProvider = NotifierProvider<LockStateNotifier, bool>(
  LockStateNotifier.new,
);

final settingsStreamProvider = StreamProvider<AppSetting>((ref) {
  return ref.watch(ledgerDaoProvider).watchSettings();
});

final activeWalletsProvider = StreamProvider<List<Wallet>>((ref) {
  return ref.watch(ledgerDaoProvider).watchWallets(includeHidden: false);
});

final allWalletsProvider = StreamProvider<List<Wallet>>((ref) {
  return ref.watch(ledgerDaoProvider).watchWallets(includeHidden: true);
});

final hiddenWalletsProvider = Provider<AsyncValue<List<Wallet>>>((ref) {
  return ref.watch(allWalletsProvider).whenData(
        (list) => list.where((w) => w.isHidden).toList(),
      );
});

final expenseCategoriesProvider = StreamProvider<List<Category>>((ref) {
  return ref
      .watch(ledgerDaoProvider)
      .watchCategories(kind: CategoryKind.expense);
});

final incomeCategoriesProvider = StreamProvider<List<Category>>((ref) {
  return ref
      .watch(ledgerDaoProvider)
      .watchCategories(kind: CategoryKind.income);
});

final allCategoriesProvider = StreamProvider<List<Category>>((ref) {
  return ref
      .watch(ledgerDaoProvider)
      .watchCategories(includeArchived: false);
});

final peopleStreamProvider = StreamProvider<List<Person>>((ref) {
  return ref.watch(ledgerDaoProvider).watchPeople();
});

final tagsStreamProvider = StreamProvider<List<Tag>>((ref) {
  return ref.watch(ledgerDaoProvider).watchTags();
});

final recentTransactionsProvider = StreamProvider<List<TxWithDetails>>((ref) {
  return ref
      .watch(ledgerDaoProvider)
      .watchTransactions(const TxFilter(limit: 8));
});

final currentMonthSummaryProvider = StreamProvider<PeriodSummary>((ref) {
  final now = DateTime.now();
  final start = DateTime(now.year, now.month, 1);
  final end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
  return ref.watch(analyticsDaoProvider).watchPeriodSummary(start, end);
});

final currentMonthBudgetsProvider =
    StreamProvider<List<BudgetWithCategory>>((ref) {
  final now = DateTime.now();
  return ref.watch(ledgerDaoProvider).watchMonthBudgets(now.year, now.month);
});

final recurringRulesProvider =
    StreamProvider<List<RecurringWithDetails>>((ref) {
  return ref.watch(ledgerDaoProvider).watchRecurringRules();
});

final dueRecurringRulesProvider =
    Provider<AsyncValue<List<RecurringWithDetails>>>((ref) {
  final now = DateTime.now();
  final horizon = DateTime(now.year, now.month, now.day, 23, 59, 59)
      .add(const Duration(days: 3));
  return ref.watch(recurringRulesProvider).whenData(
        (list) => list
            .where((r) => r.rule.isActive && !r.rule.nextDueDate.isAfter(horizon))
            .toList(),
      );
});

final savingsGoalsProvider = StreamProvider<List<SavingsGoal>>((ref) {
  return ref.watch(ledgerDaoProvider).watchSavingsGoals();
});

final quickTemplatesProvider =
    StreamProvider<List<QuickTemplateWithDetails>>((ref) {
  return ref.watch(ledgerDaoProvider).watchQuickTemplates();
});
