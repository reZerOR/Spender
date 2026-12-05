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
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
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
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
