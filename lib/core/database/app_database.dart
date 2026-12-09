import 'package:drift/drift.dart';

import '../constants/default_categories.dart';
import 'connection/connection_native.dart'
    if (dart.library.js_interop) 'connection/connection_web.dart';
import 'daos/analytics_dao.dart';
import 'daos/backup_dao.dart';
import 'daos/ledger_dao.dart';
import 'tables/tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    AppSettings,
    Wallets,
    Categories,
    People,
    Transactions,
    Tags,
    TransactionTags,
    Budgets,
    RecurringRules,
    SavingsGoals,
    QuickTemplates,
  ],
  daos: [
    LedgerDao,
    AnalyticsDao,
    BackupDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(openAppConnection());

  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _createIndexes();

      // Seed single-row settings
      await into(appSettings).insert(
        const AppSettingsCompanion(id: Value(1)),
      );

      // Seed default categories
      await batch((b) {
        b.insertAll(
          categories,
          kDefaultCategories
              .map(
                (c) => CategoriesCompanion.insert(
                  name: c.name,
                  kind: c.kind,
                  colorHex: c.colorHex,
                  iconName: c.iconName,
                  isDefault: const Value(true),
                  sortOrder: Value(c.sortOrder),
                ),
              )
              .toList(),
        );
      });
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(appSettings, appSettings.monthlyBudgetMinor);
        await m.addColumn(appSettings, appSettings.budgetAlertPercent);
        await m.addColumn(appSettings, appSettings.weeklyDigestEnabled);
        await m.addColumn(transactions, transactions.receiptPath);
        await m.createTable(budgets);
        await m.createTable(recurringRules);
        await m.createTable(savingsGoals);
        await m.createTable(quickTemplates);
        await _createIndexes();
      }
      if (from < 3) {
        await m.addColumn(appSettings, appSettings.cashCheckInEnabled);
        await m.addColumn(appSettings, appSettings.privacyMode);
        await m.addColumn(appSettings, appSettings.languageCode);
        await m.addColumn(appSettings, appSettings.banglaDigits);
        await m.addColumn(transactions, transactions.deletedAt);
        await _createIndexes();
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  Future<void> _createIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tx_occurred_at ON transactions(occurred_at DESC)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tx_wallet_id ON transactions(wallet_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tx_to_wallet_id ON transactions(to_wallet_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tx_person_id ON transactions(person_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tx_type_occurred ON transactions(type, occurred_at DESC)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tx_deleted_at ON transactions(deleted_at)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_budgets_month ON budgets(month_key)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_recurring_due ON recurring_rules(is_active, next_due_date)',
    );
  }
}
