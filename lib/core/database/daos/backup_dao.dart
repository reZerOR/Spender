import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/tables.dart';

part 'backup_dao.g.dart';

class BackupPreview {
  const BackupPreview({
    required this.schemaVersion,
    required this.exportedAt,
    required this.walletCount,
    required this.categoryCount,
    required this.personCount,
    required this.transactionCount,
  });

  final int schemaVersion;
  final String exportedAt;
  final int walletCount;
  final int categoryCount;
  final int personCount;
  final int transactionCount;
}

@DriftAccessor(
  tables: [
    AppSettings,
    Wallets,
    Categories,
    People,
    Transactions,
    Tags,
    TransactionTags,
  ],
)
class BackupDao extends DatabaseAccessor<AppDatabase> with _$BackupDaoMixin {
  BackupDao(super.db);

  Future<Map<String, dynamic>> exportSnapshot() async {
    final settings = await (select(appSettings)..where((t) => t.id.equals(1)))
        .getSingle();
    final allWallets = await select(wallets).get();
    final allCategories = await select(categories).get();
    final allPeople = await select(people).get();
    final allTags = await select(tags).get();
    final allTxs = await select(transactions).get();
    final allTxTags = await select(transactionTags).get();

    return {
      'schemaVersion': 1,
      'appVersion': '1.0.0',
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'settings': {
        'currencyCode': settings.currencyCode,
        'currencySymbol': settings.currencySymbol,
        'decimalDigits': settings.decimalDigits,
        'themeMode': settings.themeMode,
      },
      'wallets': allWallets
          .map(
            (w) => {
              'id': w.id,
              'name': w.name,
              'type': w.type,
              'initialBalance': w.initialBalance,
              'currentBalance': w.currentBalance,
              'colorHex': w.colorHex,
              'iconName': w.iconName,
              'note': w.note,
              'isHidden': w.isHidden,
              'sortOrder': w.sortOrder,
              'createdAt': w.createdAt.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'categories': allCategories
          .map(
            (c) => {
              'id': c.id,
              'name': c.name,
              'kind': c.kind,
              'colorHex': c.colorHex,
              'iconName': c.iconName,
              'isDefault': c.isDefault,
              'isArchived': c.isArchived,
              'sortOrder': c.sortOrder,
            },
          )
          .toList(),
      'people': allPeople
          .map(
            (p) => {
              'id': p.id,
              'name': p.name,
              'phone': p.phone,
              'note': p.note,
              'netBalance': p.netBalance,
              'nextDueDate': p.nextDueDate?.toUtc().toIso8601String(),
              'createdAt': p.createdAt.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'tags': allTags
          .map(
            (t) => {
              'id': t.id,
              'name': t.name,
              'colorHex': t.colorHex,
            },
          )
          .toList(),
      'transactions': allTxs
          .map(
            (tx) => {
              'id': tx.id,
              'type': tx.type,
              'amount': tx.amount,
              'walletId': tx.walletId,
              'toWalletId': tx.toWalletId,
              'categoryId': tx.categoryId,
              'personId': tx.personId,
              'skipWallet': tx.skipWallet,
              'adjustmentSign': tx.adjustmentSign,
              'occurredAt': tx.occurredAt.toUtc().toIso8601String(),
              'dueDate': tx.dueDate?.toUtc().toIso8601String(),
              'note': tx.note,
              'createdAt': tx.createdAt.toUtc().toIso8601String(),
              'updatedAt': tx.updatedAt.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'transactionTags': allTxTags
          .map(
            (tt) => {
              'transactionId': tt.transactionId,
              'tagId': tt.tagId,
            },
          )
          .toList(),
    };
  }

  BackupPreview parsePreview(Map<String, dynamic> data) {
    final version = data['schemaVersion'];
    if (version is! int || version != 1) {
      throw const FormatException('Unsupported backup schema version.');
    }
    if (data['wallets'] is! List ||
        data['categories'] is! List ||
        data['people'] is! List ||
        data['transactions'] is! List) {
      throw const FormatException('Invalid backup structure.');
    }
    return BackupPreview(
      schemaVersion: version,
      exportedAt: (data['exportedAt'] as String?) ?? '',
      walletCount: (data['wallets'] as List).length,
      categoryCount: (data['categories'] as List).length,
      personCount: (data['people'] as List).length,
      transactionCount: (data['transactions'] as List).length,
    );
  }

  Future<void> restoreSnapshot(Map<String, dynamic> data) async {
    parsePreview(data);

    await transaction(() async {
      await customStatement('PRAGMA foreign_keys = OFF');
      try {
        await delete(transactionTags).go();
        await delete(transactions).go();
        await delete(tags).go();
        await delete(people).go();
        await delete(categories).go();
        await delete(wallets).go();

        final settingsMap = data['settings'] as Map<String, dynamic>?;
        if (settingsMap != null) {
          await (update(appSettings)..where((t) => t.id.equals(1))).write(
            AppSettingsCompanion(
              currencyCode: Value(
                (settingsMap['currencyCode'] as String?) ?? 'BDT',
              ),
              currencySymbol: Value(
                (settingsMap['currencySymbol'] as String?) ?? '৳',
              ),
              decimalDigits: Value(
                (settingsMap['decimalDigits'] as int?) ?? 2,
              ),
              themeMode: Value(
                (settingsMap['themeMode'] as String?) ?? 'system',
              ),
              onboardingDone: const Value(true),
            ),
          );
        }

        final walletRows = (data['wallets'] as List)
            .cast<Map<String, dynamic>>();
        for (final w in walletRows) {
          await into(wallets).insert(
            WalletsCompanion.insert(
              id: Value(w['id'] as int),
              name: w['name'] as String,
              type: w['type'] as String,
              initialBalance: Value(w['initialBalance'] as int),
              currentBalance: Value(w['currentBalance'] as int),
              colorHex: w['colorHex'] as int,
              iconName: w['iconName'] as String,
              note: Value(w['note'] as String?),
              isHidden: Value((w['isHidden'] as bool?) ?? false),
              sortOrder: Value((w['sortOrder'] as int?) ?? 0),
              createdAt: Value(
                DateTime.parse(w['createdAt'] as String).toLocal(),
              ),
            ),
          );
        }

        final catRows = (data['categories'] as List)
            .cast<Map<String, dynamic>>();
        for (final c in catRows) {
          await into(categories).insert(
            CategoriesCompanion.insert(
              id: Value(c['id'] as int),
              name: c['name'] as String,
              kind: c['kind'] as String,
              colorHex: c['colorHex'] as int,
              iconName: c['iconName'] as String,
              isDefault: Value((c['isDefault'] as bool?) ?? false),
              isArchived: Value((c['isArchived'] as bool?) ?? false),
              sortOrder: Value((c['sortOrder'] as int?) ?? 0),
            ),
          );
        }

        final peopleRows = (data['people'] as List)
            .cast<Map<String, dynamic>>();
        for (final p in peopleRows) {
          await into(people).insert(
            PeopleCompanion.insert(
              id: Value(p['id'] as int),
              name: p['name'] as String,
              phone: Value(p['phone'] as String?),
              note: Value(p['note'] as String?),
              netBalance: Value((p['netBalance'] as int?) ?? 0),
              nextDueDate: Value(
                p['nextDueDate'] != null
                    ? DateTime.parse(p['nextDueDate'] as String).toLocal()
                    : null,
              ),
              createdAt: Value(
                DateTime.parse(p['createdAt'] as String).toLocal(),
              ),
            ),
          );
        }

        final tagRows = ((data['tags'] as List?) ?? const [])
            .cast<Map<String, dynamic>>();
        for (final t in tagRows) {
          await into(tags).insert(
            TagsCompanion.insert(
              id: Value(t['id'] as int),
              name: t['name'] as String,
              colorHex: t['colorHex'] as int,
            ),
          );
        }

        final txRows = (data['transactions'] as List)
            .cast<Map<String, dynamic>>();
        for (final tx in txRows) {
          await into(transactions).insert(
            TransactionsCompanion.insert(
              id: Value(tx['id'] as int),
              type: tx['type'] as String,
              amount: tx['amount'] as int,
              walletId: Value(tx['walletId'] as int?),
              toWalletId: Value(tx['toWalletId'] as int?),
              categoryId: Value(tx['categoryId'] as int?),
              personId: Value(tx['personId'] as int?),
              skipWallet: Value((tx['skipWallet'] as bool?) ?? false),
              adjustmentSign: Value(tx['adjustmentSign'] as int?),
              occurredAt: DateTime.parse(tx['occurredAt'] as String).toLocal(),
              dueDate: Value(
                tx['dueDate'] != null
                    ? DateTime.parse(tx['dueDate'] as String).toLocal()
                    : null,
              ),
              note: Value(tx['note'] as String?),
              createdAt: Value(
                DateTime.parse(tx['createdAt'] as String).toLocal(),
              ),
              updatedAt: Value(
                DateTime.parse(tx['updatedAt'] as String).toLocal(),
              ),
            ),
          );
        }

        final txTagRows = ((data['transactionTags'] as List?) ?? const [])
            .cast<Map<String, dynamic>>();
        for (final tt in txTagRows) {
          await into(transactionTags).insert(
            TransactionTagsCompanion.insert(
              transactionId: tt['transactionId'] as int,
              tagId: tt['tagId'] as int,
            ),
          );
        }
      } finally {
        await customStatement('PRAGMA foreign_keys = ON');
      }
    });

    // Deterministically verify & recompute all balances after restore.
    await attachedDatabase.ledgerDao.recalculateAllBalances();
  }
}
