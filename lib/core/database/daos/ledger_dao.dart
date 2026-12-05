import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/enums.dart';
import '../tables/tables.dart';

part 'ledger_dao.g.dart';

class StarterWalletInput {
  const StarterWalletInput({
    required this.name,
    required this.type,
    required this.initialBalance,
    required this.colorHex,
    required this.iconName,
  });

  final String name;
  final WalletType type;
  final int initialBalance;
  final int colorHex;
  final String iconName;
}

class TxInput {
  const TxInput({
    required this.type,
    required this.amount,
    required this.occurredAt,
    this.walletId,
    this.toWalletId,
    this.categoryId,
    this.personId,
    this.skipWallet = false,
    this.adjustmentSign,
    this.dueDate,
    this.note,
    this.tagIds = const [],
  });

  final TxType type;
  final int amount;
  final DateTime occurredAt;
  final int? walletId;
  final int? toWalletId;
  final int? categoryId;
  final int? personId;
  final bool skipWallet;
  final int? adjustmentSign;
  final DateTime? dueDate;
  final String? note;
  final List<int> tagIds;
}

class TxFilter {
  const TxFilter({
    this.searchQuery = '',
    this.type,
    this.walletId,
    this.categoryId,
    this.personId,
    this.startDate,
    this.endDate,
    this.limit,
  });

  final String searchQuery;
  final TxType? type;
  final int? walletId;
  final int? categoryId;
  final int? personId;
  final DateTime? startDate;
  final DateTime? endDate;
  final int? limit;

  TxFilter copyWith({
    String? searchQuery,
    TxType? Function()? type,
    int? Function()? walletId,
    int? Function()? categoryId,
    int? Function()? personId,
    DateTime? Function()? startDate,
    DateTime? Function()? endDate,
    int? Function()? limit,
  }) {
    return TxFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      type: type != null ? type() : this.type,
      walletId: walletId != null ? walletId() : this.walletId,
      categoryId: categoryId != null ? categoryId() : this.categoryId,
      personId: personId != null ? personId() : this.personId,
      startDate: startDate != null ? startDate() : this.startDate,
      endDate: endDate != null ? endDate() : this.endDate,
      limit: limit != null ? limit() : this.limit,
    );
  }
}

class TxWithDetails {
  const TxWithDetails({
    required this.transaction,
    this.wallet,
    this.toWallet,
    this.category,
    this.person,
    this.tags = const [],
  });

  final Transaction transaction;
  final Wallet? wallet;
  final Wallet? toWallet;
  final Category? category;
  final Person? person;
  final List<Tag> tags;

  TxType get txType => TxType.fromDb(transaction.type);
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
class LedgerDao extends DatabaseAccessor<AppDatabase> with _$LedgerDaoMixin {
  LedgerDao(super.db);

  // ---------------------------------------------------------------------------
  // Streams & Queries
  // ---------------------------------------------------------------------------

  Stream<AppSetting> watchSettings() {
    return (select(appSettings)..where((t) => t.id.equals(1)))
        .watchSingle();
  }

  Future<AppSetting> getSettings() {
    return (select(appSettings)..where((t) => t.id.equals(1)))
        .getSingle();
  }

  Stream<List<Wallet>> watchWallets({bool includeHidden = false}) {
    final query = select(wallets)
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.asc(t.id),
      ]);
    if (!includeHidden) {
      query.where((t) => t.isHidden.equals(false));
    }
    return query.watch();
  }

  Stream<Wallet?> watchWalletById(int id) {
    return (select(wallets)..where((t) => t.id.equals(id))).watchSingleOrNull();
  }

  Stream<List<Category>> watchCategories({
    CategoryKind? kind,
    bool includeArchived = false,
  }) {
    final query = select(categories)
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.asc(t.id),
      ]);
    if (kind != null) {
      query.where((t) => t.kind.equals(kind.dbValue));
    }
    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(false));
    }
    return query.watch();
  }

  Stream<List<Person>> watchPeople() {
    return (select(people)
          ..orderBy([
            (t) => OrderingTerm.asc(t.name),
          ]))
        .watch();
  }

  Stream<Person?> watchPersonById(int id) {
    return (select(people)..where((t) => t.id.equals(id))).watchSingleOrNull();
  }

  Stream<List<Tag>> watchTags() {
    return (select(tags)..orderBy([(t) => OrderingTerm.asc(t.name)])).watch();
  }

  Stream<List<TxWithDetails>> watchTransactions(TxFilter filter) {
    // Watch relevant tables by joining transactions with lookup tables.
    final fromWallet = alias(wallets, 'from_wallet');
    final destWallet = alias(wallets, 'to_wallet');

    final query = select(transactions).join([
      leftOuterJoin(fromWallet, fromWallet.id.equalsExp(transactions.walletId)),
      leftOuterJoin(destWallet, destWallet.id.equalsExp(transactions.toWalletId)),
      leftOuterJoin(categories, categories.id.equalsExp(transactions.categoryId)),
      leftOuterJoin(people, people.id.equalsExp(transactions.personId)),
    ]);

    if (filter.type != null) {
      query.where(transactions.type.equals(filter.type!.dbValue));
    }
    if (filter.walletId != null) {
      query.where(
        transactions.walletId.equals(filter.walletId!) |
            transactions.toWalletId.equals(filter.walletId!),
      );
    }
    if (filter.categoryId != null) {
      query.where(transactions.categoryId.equals(filter.categoryId!));
    }
    if (filter.personId != null) {
      query.where(transactions.personId.equals(filter.personId!));
    }
    if (filter.startDate != null) {
      query.where(
        transactions.occurredAt.isBiggerOrEqualValue(filter.startDate!),
      );
    }
    if (filter.endDate != null) {
      query.where(
        transactions.occurredAt.isSmallerOrEqualValue(filter.endDate!),
      );
    }

    query.orderBy([
      OrderingTerm.desc(transactions.occurredAt),
      OrderingTerm.desc(transactions.id),
    ]);

    if (filter.limit != null) {
      query.limit(filter.limit!);
    }

    return query.watch().asyncMap((rows) async {
      if (rows.isEmpty) return const <TxWithDetails>[];

      final txIds = rows.map((r) => r.readTable(transactions).id).toList();
      final tagRows = await (select(transactionTags).join([
        innerJoin(tags, tags.id.equalsExp(transactionTags.tagId)),
      ])..where(transactionTags.transactionId.isIn(txIds)))
          .get();

      final tagsByTx = <int, List<Tag>>{};
      for (final tr in tagRows) {
        final link = tr.readTable(transactionTags);
        final tag = tr.readTable(tags);
        tagsByTx.putIfAbsent(link.transactionId, () => []).add(tag);
      }

      final q = filter.searchQuery.trim().toLowerCase();
      final results = <TxWithDetails>[];

      for (final row in rows) {
        final tx = row.readTable(transactions);
        final w = row.readTableOrNull(fromWallet);
        final tw = row.readTableOrNull(destWallet);
        final cat = row.readTableOrNull(categories);
        final person = row.readTableOrNull(people);
        final txTags = tagsByTx[tx.id] ?? const <Tag>[];

        if (q.isNotEmpty) {
          final matchesNote = (tx.note ?? '').toLowerCase().contains(q);
          final matchesCat = (cat?.name ?? '').toLowerCase().contains(q);
          final matchesPerson = (person?.name ?? '').toLowerCase().contains(q);
          final matchesWallet = (w?.name ?? '').toLowerCase().contains(q) ||
              (tw?.name ?? '').toLowerCase().contains(q);
          final matchesTag = txTags.any((t) => t.name.toLowerCase().contains(q));
          if (!matchesNote &&
              !matchesCat &&
              !matchesPerson &&
              !matchesWallet &&
              !matchesTag) {
            continue;
          }
        }

        results.add(
          TxWithDetails(
            transaction: tx,
            wallet: w,
            toWallet: tw,
            category: cat,
            person: person,
            tags: txTags,
          ),
        );
      }

      return results;
    });
  }

  // ---------------------------------------------------------------------------
  // Onboarding & Settings
  // ---------------------------------------------------------------------------

  Future<void> completeOnboarding({
    required String currencyCode,
    required String currencySymbol,
    required int decimalDigits,
    required List<StarterWalletInput> starterWallets,
  }) async {
    await transaction(() async {
      await (update(appSettings)..where((t) => t.id.equals(1))).write(
        AppSettingsCompanion(
          currencyCode: Value(currencyCode),
          currencySymbol: Value(currencySymbol),
          decimalDigits: Value(decimalDigits),
          onboardingDone: const Value(true),
        ),
      );

      final existingWallets = await select(wallets).get();
      if (existingWallets.isEmpty) {
        for (var i = 0; i < starterWallets.length; i++) {
          final sw = starterWallets[i];
          await into(wallets).insert(
            WalletsCompanion.insert(
              name: sw.name.trim(),
              type: sw.type.dbValue,
              initialBalance: Value(sw.initialBalance),
              currentBalance: Value(sw.initialBalance),
              colorHex: sw.colorHex,
              iconName: sw.iconName,
              sortOrder: Value(i + 1),
            ),
          );
        }
      }
    });
  }

  Future<void> updateSettings({
    String? currencyCode,
    String? currencySymbol,
    int? decimalDigits,
    String? themeMode,
    bool? appLockEnabled,
    bool? biometricEnabled,
  }) async {
    await (update(appSettings)..where((t) => t.id.equals(1))).write(
      AppSettingsCompanion(
        currencyCode:
            currencyCode != null ? Value(currencyCode) : const Value.absent(),
        currencySymbol: currencySymbol != null
            ? Value(currencySymbol)
            : const Value.absent(),
        decimalDigits:
            decimalDigits != null ? Value(decimalDigits) : const Value.absent(),
        themeMode: themeMode != null ? Value(themeMode) : const Value.absent(),
        appLockEnabled: appLockEnabled != null
            ? Value(appLockEnabled)
            : const Value.absent(),
        biometricEnabled: biometricEnabled != null
            ? Value(biometricEnabled)
            : const Value.absent(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Wallets
  // ---------------------------------------------------------------------------

  Future<int> createWallet({
    required String name,
    required WalletType type,
    required int initialBalance,
    required int colorHex,
    required String iconName,
    String? note,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Wallet name cannot be empty.');
    }
    return transaction(() async {
      final count = await select(wallets).get().then((l) => l.length);
      return into(wallets).insert(
        WalletsCompanion.insert(
          name: trimmed,
          type: type.dbValue,
          initialBalance: Value(initialBalance),
          currentBalance: Value(initialBalance),
          colorHex: colorHex,
          iconName: iconName,
          note: Value(note?.trim().isEmpty == true ? null : note?.trim()),
          sortOrder: Value(count + 1),
        ),
      );
    });
  }

  Future<void> updateWallet({
    required int id,
    required String name,
    required WalletType type,
    required int initialBalance,
    required int colorHex,
    required String iconName,
    String? note,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Wallet name cannot be empty.');
    }
    await transaction(() async {
      final existing = await (select(wallets)..where((t) => t.id.equals(id)))
          .getSingle();
      final delta = initialBalance - existing.initialBalance;
      await (update(wallets)..where((t) => t.id.equals(id))).write(
        WalletsCompanion(
          name: Value(trimmed),
          type: Value(type.dbValue),
          initialBalance: Value(initialBalance),
          currentBalance: Value(existing.currentBalance + delta),
          colorHex: Value(colorHex),
          iconName: Value(iconName),
          note: Value(note?.trim().isEmpty == true ? null : note?.trim()),
        ),
      );
    });
  }

  Future<void> setWalletHidden(int walletId, bool hidden) async {
    await (update(wallets)..where((t) => t.id.equals(walletId))).write(
      WalletsCompanion(isHidden: Value(hidden)),
    );
  }

  Future<int> getWalletTransactionCount(int walletId) async {
    final rows = await (select(transactions)
          ..where(
            (t) => t.walletId.equals(walletId) | t.toWalletId.equals(walletId),
          ))
        .get();
    return rows.length;
  }

  Future<void> deleteEmptyWallet(int walletId) async {
    await transaction(() async {
      final txCount = await getWalletTransactionCount(walletId);
      if (txCount > 0) {
        throw StateError('Cannot directly delete a wallet with transactions.');
      }
      await (delete(wallets)..where((t) => t.id.equals(walletId))).go();
    });
  }

  Future<void> reassignAndDeleteWallet({
    required int sourceWalletId,
    required int targetWalletId,
  }) async {
    if (sourceWalletId == targetWalletId) {
      throw ArgumentError('Target wallet must be different from source wallet.');
    }

    await transaction(() async {
      // Remove internal transfers directly between source and target so we don't create self-transfers.
      await (delete(transactions)
            ..where(
              (t) =>
                  t.type.equals(TxType.transfer.dbValue) &
                  ((t.walletId.equals(sourceWalletId) &
                          t.toWalletId.equals(targetWalletId)) |
                      (t.walletId.equals(targetWalletId) &
                          t.toWalletId.equals(sourceWalletId))),
            ))
          .go();

      // Reassign outgoing references.
      await (update(transactions)
            ..where((t) => t.walletId.equals(sourceWalletId)))
          .write(TransactionsCompanion(walletId: Value(targetWalletId)));

      // Reassign incoming transfer references.
      await (update(transactions)
            ..where((t) => t.toWalletId.equals(sourceWalletId)))
          .write(TransactionsCompanion(toWalletId: Value(targetWalletId)));

      // Delete source wallet.
      await (delete(wallets)..where((t) => t.id.equals(sourceWalletId))).go();

      // Deterministically recalculate target wallet balance.
      await _recalculateWalletBalance(targetWalletId);
    });
  }

  // ---------------------------------------------------------------------------
  // Categories
  // ---------------------------------------------------------------------------

  Future<int> createCategory({
    required String name,
    required CategoryKind kind,
    required int colorHex,
    required String iconName,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Category name cannot be empty.');
    }
    final count = await (select(categories)
          ..where((t) => t.kind.equals(kind.dbValue)))
        .get()
        .then((l) => l.length);
    return into(categories).insert(
      CategoriesCompanion.insert(
        name: trimmed,
        kind: kind.dbValue,
        colorHex: colorHex,
        iconName: iconName,
        sortOrder: Value(count + 1),
      ),
    );
  }

  Future<void> updateCategory({
    required int id,
    required String name,
    required int colorHex,
    required String iconName,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Category name cannot be empty.');
    }
    await (update(categories)..where((t) => t.id.equals(id))).write(
      CategoriesCompanion(
        name: Value(trimmed),
        colorHex: Value(colorHex),
        iconName: Value(iconName),
      ),
    );
  }

  Future<int> getCategoryTransactionCount(int categoryId) async {
    final rows = await (select(transactions)
          ..where((t) => t.categoryId.equals(categoryId)))
        .get();
    return rows.length;
  }

  Future<void> deleteOrArchiveCategory({
    required int categoryId,
    int? reassignToCategoryId,
  }) async {
    await transaction(() async {
      final count = await getCategoryTransactionCount(categoryId);
      if (count == 0) {
        await (delete(categories)..where((t) => t.id.equals(categoryId))).go();
        return;
      }
      if (reassignToCategoryId != null && reassignToCategoryId != categoryId) {
        await (update(transactions)
              ..where((t) => t.categoryId.equals(categoryId)))
            .write(TransactionsCompanion(categoryId: Value(reassignToCategoryId)));
        await (delete(categories)..where((t) => t.id.equals(categoryId))).go();
      } else {
        await (update(categories)..where((t) => t.id.equals(categoryId)))
            .write(const CategoriesCompanion(isArchived: Value(true)));
      }
    });
  }

  // ---------------------------------------------------------------------------
  // People
  // ---------------------------------------------------------------------------

  Future<int> createPerson({
    required String name,
    String? phone,
    String? note,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Person name cannot be empty.');
    }
    return into(people).insert(
      PeopleCompanion.insert(
        name: trimmed,
        phone: Value(phone?.trim().isEmpty == true ? null : phone?.trim()),
        note: Value(note?.trim().isEmpty == true ? null : note?.trim()),
      ),
    );
  }

  Future<void> updatePerson({
    required int id,
    required String name,
    String? phone,
    String? note,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Person name cannot be empty.');
    }
    await (update(people)..where((t) => t.id.equals(id))).write(
      PeopleCompanion(
        name: Value(trimmed),
        phone: Value(phone?.trim().isEmpty == true ? null : phone?.trim()),
        note: Value(note?.trim().isEmpty == true ? null : note?.trim()),
      ),
    );
  }

  Future<void> deletePersonWithHistory(int personId) async {
    await transaction(() async {
      final personTxs = await (select(transactions)
            ..where((t) => t.personId.equals(personId)))
          .get();
      for (final tx in personTxs) {
        await _applyTransactionEffect(tx, multiplier: -1);
      }
      await (delete(transactions)..where((t) => t.personId.equals(personId)))
          .go();
      await (delete(people)..where((t) => t.id.equals(personId))).go();
    });
  }

  // ---------------------------------------------------------------------------
  // Tags
  // ---------------------------------------------------------------------------

  Future<int> createTag({required String name, required int colorHex}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Tag name cannot be empty.');
    }
    return into(tags).insert(
      TagsCompanion.insert(name: trimmed, colorHex: colorHex),
    );
  }

  Future<void> deleteTag(int tagId) async {
    await (delete(tags)..where((t) => t.id.equals(tagId))).go();
  }

  // ---------------------------------------------------------------------------
  // Transactions (Atomic Ledger Operations)
  // ---------------------------------------------------------------------------

  void _validateTxInput(TxInput input) {
    if (input.amount <= 0) {
      throw ArgumentError('Transaction amount must be greater than zero.');
    }
    switch (input.type) {
      case TxType.expense:
      case TxType.income:
        if (input.walletId == null) {
          throw ArgumentError('Wallet is required for ${input.type.label}.');
        }
        if (input.categoryId == null) {
          throw ArgumentError('Category is required for ${input.type.label}.');
        }
        break;
      case TxType.transfer:
        if (input.walletId == null || input.toWalletId == null) {
          throw ArgumentError('Both source and destination wallets are required.');
        }
        if (input.walletId == input.toWalletId) {
          throw ArgumentError('Source and destination wallets must differ.');
        }
        break;
      case TxType.lend:
      case TxType.borrow:
        if (input.personId == null) {
          throw ArgumentError('Person is required for ${input.type.label}.');
        }
        if (!input.skipWallet && input.walletId == null) {
          throw ArgumentError(
            'Select a wallet or enable "Pre-existing debt (skip wallet)".',
          );
        }
        break;
      case TxType.repayIn:
      case TxType.repayOut:
        if (input.personId == null) {
          throw ArgumentError('Person is required for ${input.type.label}.');
        }
        if (input.walletId == null) {
          throw ArgumentError('Wallet is required for ${input.type.label}.');
        }
        break;
      case TxType.adjustment:
        if (input.walletId == null) {
          throw ArgumentError('Wallet is required for balance adjustment.');
        }
        if (input.adjustmentSign != 1 && input.adjustmentSign != -1) {
          throw ArgumentError('Adjustment sign must be +1 or -1.');
        }
        break;
    }
  }

  Future<int> createTransaction(TxInput input) async {
    _validateTxInput(input);
    return transaction(() async {
      final effectiveWalletId = input.skipWallet &&
              (input.type == TxType.lend || input.type == TxType.borrow)
          ? null
          : input.walletId;

      final now = DateTime.now();
      final txId = await into(transactions).insert(
        TransactionsCompanion.insert(
          type: input.type.dbValue,
          amount: input.amount,
          walletId: Value(effectiveWalletId),
          toWalletId: Value(input.type == TxType.transfer ? input.toWalletId : null),
          categoryId: Value(
            input.type == TxType.expense || input.type == TxType.income
                ? input.categoryId
                : null,
          ),
          personId: Value(input.type.isPeopleType ? input.personId : null),
          skipWallet: Value(
            input.skipWallet &&
                (input.type == TxType.lend || input.type == TxType.borrow),
          ),
          adjustmentSign: Value(
            input.type == TxType.adjustment ? input.adjustmentSign : null,
          ),
          occurredAt: input.occurredAt,
          dueDate: Value(
            input.type == TxType.lend || input.type == TxType.borrow
                ? input.dueDate
                : null,
          ),
          note: Value(input.note?.trim().isEmpty == true ? null : input.note?.trim()),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      for (final tagId in input.tagIds.toSet()) {
        await into(transactionTags).insert(
          TransactionTagsCompanion.insert(transactionId: txId, tagId: tagId),
        );
      }

      final inserted = await (select(transactions)..where((t) => t.id.equals(txId)))
          .getSingle();
      await _applyTransactionEffect(inserted, multiplier: 1);

      if (inserted.personId != null) {
        await _refreshPersonDueDate(inserted.personId!);
      }

      return txId;
    });
  }

  Future<void> updateTransaction(int txId, TxInput input) async {
    _validateTxInput(input);
    await transaction(() async {
      final oldTx = await (select(transactions)..where((t) => t.id.equals(txId)))
          .getSingle();

      // Reverse old effect first.
      await _applyTransactionEffect(oldTx, multiplier: -1);

      final effectiveWalletId = input.skipWallet &&
              (input.type == TxType.lend || input.type == TxType.borrow)
          ? null
          : input.walletId;

      await (update(transactions)..where((t) => t.id.equals(txId))).write(
        TransactionsCompanion(
          type: Value(input.type.dbValue),
          amount: Value(input.amount),
          walletId: Value(effectiveWalletId),
          toWalletId: Value(input.type == TxType.transfer ? input.toWalletId : null),
          categoryId: Value(
            input.type == TxType.expense || input.type == TxType.income
                ? input.categoryId
                : null,
          ),
          personId: Value(input.type.isPeopleType ? input.personId : null),
          skipWallet: Value(
            input.skipWallet &&
                (input.type == TxType.lend || input.type == TxType.borrow),
          ),
          adjustmentSign: Value(
            input.type == TxType.adjustment ? input.adjustmentSign : null,
          ),
          occurredAt: Value(input.occurredAt),
          dueDate: Value(
            input.type == TxType.lend || input.type == TxType.borrow
                ? input.dueDate
                : null,
          ),
          note: Value(input.note?.trim().isEmpty == true ? null : input.note?.trim()),
          updatedAt: Value(DateTime.now()),
        ),
      );

      await (delete(transactionTags)..where((t) => t.transactionId.equals(txId)))
          .go();
      for (final tagId in input.tagIds.toSet()) {
        await into(transactionTags).insert(
          TransactionTagsCompanion.insert(transactionId: txId, tagId: tagId),
        );
      }

      final newTx = await (select(transactions)..where((t) => t.id.equals(txId)))
          .getSingle();
      await _applyTransactionEffect(newTx, multiplier: 1);

      final affectedPeople = <int>{
        if (oldTx.personId != null) oldTx.personId!,
        if (newTx.personId != null) newTx.personId!,
      };
      for (final pid in affectedPeople) {
        await _refreshPersonDueDate(pid);
      }
    });
  }

  Future<void> deleteTransaction(int txId) async {
    await transaction(() async {
      final oldTx = await (select(transactions)..where((t) => t.id.equals(txId)))
          .getSingle();
      await _applyTransactionEffect(oldTx, multiplier: -1);
      await (delete(transactions)..where((t) => t.id.equals(txId))).go();

      if (oldTx.personId != null) {
        await _refreshPersonDueDate(oldTx.personId!);
      }
    });
  }

  Future<void> _applyTransactionEffect(
    Transaction tx, {
    required int multiplier,
  }) async {
    final type = TxType.fromDb(tx.type);
    final amt = tx.amount * multiplier;

    switch (type) {
      case TxType.expense:
        if (tx.walletId != null) {
          await _adjustWalletBalance(tx.walletId!, -amt);
        }
        break;
      case TxType.income:
        if (tx.walletId != null) {
          await _adjustWalletBalance(tx.walletId!, amt);
        }
        break;
      case TxType.transfer:
        if (tx.walletId != null) {
          await _adjustWalletBalance(tx.walletId!, -amt);
        }
        if (tx.toWalletId != null) {
          await _adjustWalletBalance(tx.toWalletId!, amt);
        }
        break;
      case TxType.lend:
        if (!tx.skipWallet && tx.walletId != null) {
          await _adjustWalletBalance(tx.walletId!, -amt);
        }
        if (tx.personId != null) {
          await _adjustPersonBalance(tx.personId!, amt);
        }
        break;
      case TxType.borrow:
        if (!tx.skipWallet && tx.walletId != null) {
          await _adjustWalletBalance(tx.walletId!, amt);
        }
        if (tx.personId != null) {
          await _adjustPersonBalance(tx.personId!, -amt);
        }
        break;
      case TxType.repayIn:
        if (tx.walletId != null) {
          await _adjustWalletBalance(tx.walletId!, amt);
        }
        if (tx.personId != null) {
          await _adjustPersonBalance(tx.personId!, -amt);
        }
        break;
      case TxType.repayOut:
        if (tx.walletId != null) {
          await _adjustWalletBalance(tx.walletId!, -amt);
        }
        if (tx.personId != null) {
          await _adjustPersonBalance(tx.personId!, amt);
        }
        break;
      case TxType.adjustment:
        if (tx.walletId != null) {
          final sign = tx.adjustmentSign ?? 1;
          await _adjustWalletBalance(tx.walletId!, amt * sign);
        }
        break;
    }
  }

  Future<void> _adjustWalletBalance(int walletId, int delta) async {
    await customUpdate(
      'UPDATE wallets SET current_balance = current_balance + ? WHERE id = ?',
      variables: [Variable.withInt(delta), Variable.withInt(walletId)],
      updates: {wallets},
    );
  }

  Future<void> _adjustPersonBalance(int personId, int delta) async {
    await customUpdate(
      'UPDATE people SET net_balance = net_balance + ? WHERE id = ?',
      variables: [Variable.withInt(delta), Variable.withInt(personId)],
      updates: {people},
    );
  }

  Future<void> _refreshPersonDueDate(int personId) async {
    final person = await (select(people)..where((t) => t.id.equals(personId)))
        .getSingleOrNull();
    if (person == null) return;

    if (person.netBalance == 0) {
      await (update(people)..where((t) => t.id.equals(personId))).write(
        const PeopleCompanion(nextDueDate: Value(null)),
      );
      return;
    }

    final preferredType = person.netBalance > 0
        ? TxType.lend.dbValue
        : TxType.borrow.dbValue;

    final preferredRows = await (select(transactions)
          ..where(
            (t) =>
                t.personId.equals(personId) &
                t.type.equals(preferredType) &
                t.dueDate.isNotNull(),
          )
          ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)])
          ..limit(1))
        .get();

    DateTime? nextDue = preferredRows.isNotEmpty ? preferredRows.first.dueDate : null;
    if (nextDue == null) {
      final fallbackRows = await (select(transactions)
            ..where((t) => t.personId.equals(personId) & t.dueDate.isNotNull())
            ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)])
            ..limit(1))
          .get();
      if (fallbackRows.isNotEmpty) {
        nextDue = fallbackRows.first.dueDate;
      }
    }

    await (update(people)..where((t) => t.id.equals(personId))).write(
      PeopleCompanion(nextDueDate: Value(nextDue)),
    );
  }

  // ---------------------------------------------------------------------------
  // Deterministic Self-Healing Balance Recalculation
  // ---------------------------------------------------------------------------

  Future<void> recalculateAllBalances() async {
    await transaction(() async {
      final allWallets = await select(wallets).get();
      for (final w in allWallets) {
        await _recalculateWalletBalance(w.id);
      }

      final allPeople = await select(people).get();
      for (final p in allPeople) {
        await _recalculatePersonBalance(p.id);
        await _refreshPersonDueDate(p.id);
      }
    });
  }

  Future<void> _recalculateWalletBalance(int walletId) async {
    final w = await (select(wallets)..where((t) => t.id.equals(walletId)))
        .getSingle();
    final txs = await (select(transactions)
          ..where(
            (t) => t.walletId.equals(walletId) | t.toWalletId.equals(walletId),
          ))
        .get();

    var bal = w.initialBalance;
    for (final tx in txs) {
      final type = TxType.fromDb(tx.type);
      switch (type) {
        case TxType.expense:
          if (tx.walletId == walletId) bal -= tx.amount;
          break;
        case TxType.income:
          if (tx.walletId == walletId) bal += tx.amount;
          break;
        case TxType.transfer:
          if (tx.walletId == walletId) bal -= tx.amount;
          if (tx.toWalletId == walletId) bal += tx.amount;
          break;
        case TxType.lend:
          if (!tx.skipWallet && tx.walletId == walletId) bal -= tx.amount;
          break;
        case TxType.borrow:
          if (!tx.skipWallet && tx.walletId == walletId) bal += tx.amount;
          break;
        case TxType.repayIn:
          if (tx.walletId == walletId) bal += tx.amount;
          break;
        case TxType.repayOut:
          if (tx.walletId == walletId) bal -= tx.amount;
          break;
        case TxType.adjustment:
          if (tx.walletId == walletId) {
            bal += tx.amount * (tx.adjustmentSign ?? 1);
          }
          break;
      }
    }

    await (update(wallets)..where((t) => t.id.equals(walletId))).write(
      WalletsCompanion(currentBalance: Value(bal)),
    );
  }

  Future<void> _recalculatePersonBalance(int personId) async {
    final txs = await (select(transactions)
          ..where((t) => t.personId.equals(personId)))
        .get();
    var net = 0;
    for (final tx in txs) {
      switch (TxType.fromDb(tx.type)) {
        case TxType.lend:
        case TxType.repayOut:
          net += tx.amount;
          break;
        case TxType.borrow:
        case TxType.repayIn:
          net -= tx.amount;
          break;
        case TxType.expense:
        case TxType.income:
        case TxType.transfer:
        case TxType.adjustment:
          break;
      }
    }
    await (update(people)..where((t) => t.id.equals(personId))).write(
      PeopleCompanion(netBalance: Value(net)),
    );
  }
}
