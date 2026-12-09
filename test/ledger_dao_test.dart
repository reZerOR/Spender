import 'package:drift/native.dart';
import 'package:expense_track/core/database/app_database.dart';
import 'package:expense_track/core/database/daos/ledger_dao.dart';
import 'package:expense_track/core/database/tables/enums.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late LedgerDao ledger;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    ledger = db.ledgerDao;
  });

  tearDown(() async {
    await db.close();
  });

  test('seeds settings and default categories on create', () async {
    final settings = await ledger.getSettings();
    expect(settings.id, 1);
    expect(settings.onboardingDone, isFalse);

    final expCats = await ledger
        .watchCategories(kind: CategoryKind.expense)
        .first;
    final incCats = await ledger
        .watchCategories(kind: CategoryKind.income)
        .first;
    expect(expCats, isNotEmpty);
    expect(incCats, isNotEmpty);
  });

  test('expense, income, and transfer update wallet balances atomically', () async {
    final cashId = await ledger.createWallet(
      name: 'Hand Cash',
      type: WalletType.cash,
      initialBalance: 50000, // 500.00
      colorHex: 0xFFCC785C,
      iconName: 'cash',
    );
    final bankId = await ledger.createWallet(
      name: 'City Bank',
      type: WalletType.bank,
      initialBalance: 100000, // 1000.00
      colorHex: 0xFF3E9454,
      iconName: 'bank',
    );

    final expCats = await ledger.watchCategories(kind: CategoryKind.expense).first;
    final incCats = await ledger.watchCategories(kind: CategoryKind.income).first;

    // Spend 120.00 from Hand Cash
    final expTxId = await ledger.createTransaction(
      TxInput(
        type: TxType.expense,
        amount: 12000,
        walletId: cashId,
        categoryId: expCats.first.id,
        occurredAt: DateTime(2026, 11, 30),
      ),
    );

    // Earn 500.00 into Bank
    await ledger.createTransaction(
      TxInput(
        type: TxType.income,
        amount: 50000,
        walletId: bankId,
        categoryId: incCats.first.id,
        occurredAt: DateTime(2026, 11, 30),
      ),
    );

    // Transfer 300.00 from Bank -> Hand Cash
    await ledger.createTransaction(
      TxInput(
        type: TxType.transfer,
        amount: 30000,
        walletId: bankId,
        toWalletId: cashId,
        occurredAt: DateTime(2026, 11, 30),
      ),
    );

    var cash = (await ledger.watchWalletById(cashId).first)!;
    var bank = (await ledger.watchWalletById(bankId).first)!;
    expect(cash.currentBalance, 68000); // 500 - 120 + 300 = 680
    expect(bank.currentBalance, 120000); // 1000 + 500 - 300 = 1200

    // Edit expense from 120.00 to 200.00
    await ledger.updateTransaction(
      expTxId,
      TxInput(
        type: TxType.expense,
        amount: 20000,
        walletId: cashId,
        categoryId: expCats.first.id,
        occurredAt: DateTime(2026, 11, 30),
      ),
    );
    cash = (await ledger.watchWalletById(cashId).first)!;
    expect(cash.currentBalance, 60000);

    // Delete expense -> restores 200.00
    await ledger.deleteTransaction(expTxId);
    cash = (await ledger.watchWalletById(cashId).first)!;
    expect(cash.currentBalance, 80000);
  });

  test('people lend, borrow, partial repay, and skip_wallet work properly', () async {
    final cashId = await ledger.createWallet(
      name: 'Hand Cash',
      type: WalletType.cash,
      initialBalance: 100000,
      colorHex: 0xFFCC785C,
      iconName: 'cash',
    );
    final bankId = await ledger.createWallet(
      name: 'Bank',
      type: WalletType.bank,
      initialBalance: 100000,
      colorHex: 0xFF3E9454,
      iconName: 'bank',
    );
    final rahimId = await ledger.createPerson(name: 'Rahim');

    // Pre-existing debt: Rahim already owed 500.00 (skip wallet)
    await ledger.createTransaction(
      TxInput(
        type: TxType.lend,
        amount: 50000,
        personId: rahimId,
        skipWallet: true,
        occurredAt: DateTime(2026, 11, 20),
        dueDate: DateTime(2026, 12, 5),
      ),
    );

    var cash = (await ledger.watchWalletById(cashId).first)!;
    var rahim = (await ledger.watchPersonById(rahimId).first)!;
    expect(cash.currentBalance, 100000); // unchanged
    expect(rahim.netBalance, 50000); // +500 you'll get
    expect(rahim.nextDueDate, DateTime(2026, 12, 5));

    // Lend another 300.00 from Hand Cash
    await ledger.createTransaction(
      TxInput(
        type: TxType.lend,
        amount: 30000,
        walletId: cashId,
        personId: rahimId,
        occurredAt: DateTime(2026, 11, 25),
      ),
    );
    cash = (await ledger.watchWalletById(cashId).first)!;
    rahim = (await ledger.watchPersonById(rahimId).first)!;
    expect(cash.currentBalance, 70000);
    expect(rahim.netBalance, 80000);

    // Rahim pays back 400.00 into Bank
    await ledger.createTransaction(
      TxInput(
        type: TxType.repayIn,
        amount: 40000,
        walletId: bankId,
        personId: rahimId,
        occurredAt: DateTime(2026, 11, 28),
      ),
    );
    final bank = (await ledger.watchWalletById(bankId).first)!;
    rahim = (await ledger.watchPersonById(rahimId).first)!;
    expect(bank.currentBalance, 140000);
    expect(rahim.netBalance, 40000);

    // Borrow 600.00 from Rahim into Hand Cash -> net flips to -200.00 (you owe 200)
    await ledger.createTransaction(
      TxInput(
        type: TxType.borrow,
        amount: 60000,
        walletId: cashId,
        personId: rahimId,
        occurredAt: DateTime(2026, 11, 29),
      ),
    );
    cash = (await ledger.watchWalletById(cashId).first)!;
    rahim = (await ledger.watchPersonById(rahimId).first)!;
    expect(cash.currentBalance, 130000);
    expect(rahim.netBalance, -20000);

    // Pay Rahim back 200.00 from Hand Cash -> settled (0) & due date cleared
    await ledger.createTransaction(
      TxInput(
        type: TxType.repayOut,
        amount: 20000,
        walletId: cashId,
        personId: rahimId,
        occurredAt: DateTime(2026, 11, 30),
      ),
    );
    cash = (await ledger.watchWalletById(cashId).first)!;
    rahim = (await ledger.watchPersonById(rahimId).first)!;
    expect(cash.currentBalance, 110000);
    expect(rahim.netBalance, 0);
    expect(rahim.nextDueDate, isNull);
  });

  test('reassignAndDeleteWallet preserves ledger and recomputes balance', () async {
    final w1 = await ledger.createWallet(
      name: 'Old Card',
      type: WalletType.card,
      initialBalance: 0,
      colorHex: 0xFFCC785C,
      iconName: 'card',
    );
    final w2 = await ledger.createWallet(
      name: 'Bank',
      type: WalletType.bank,
      initialBalance: 50000,
      colorHex: 0xFF3E9454,
      iconName: 'bank',
    );
    final expCats = await ledger.watchCategories(kind: CategoryKind.expense).first;

    await ledger.createTransaction(
      TxInput(
        type: TxType.expense,
        amount: 10000,
        walletId: w1,
        categoryId: expCats.first.id,
        occurredAt: DateTime(2026, 11, 30),
      ),
    );
    // Internal transfer between w2 -> w1
    await ledger.createTransaction(
      TxInput(
        type: TxType.transfer,
        amount: 20000,
        walletId: w2,
        toWalletId: w1,
        occurredAt: DateTime(2026, 11, 30),
      ),
    );

    await ledger.reassignAndDeleteWallet(
      sourceWalletId: w1,
      targetWalletId: w2,
    );

    expect(await ledger.watchWalletById(w1).first, isNull);
    final bank = (await ledger.watchWalletById(w2).first)!;
    // Bank initial 500.00 - expense 100.00 = 400.00 (internal transfer removed)
    expect(bank.currentBalance, 40000);
  });

  test('backup export and restore preserves state accurately', () async {
    final cashId = await ledger.createWallet(
      name: 'Hand Cash',
      type: WalletType.cash,
      initialBalance: 25000,
      colorHex: 0xFFCC785C,
      iconName: 'cash',
    );
    final expCats = await ledger.watchCategories(kind: CategoryKind.expense).first;
    await ledger.createTransaction(
      TxInput(
        type: TxType.expense,
        amount: 5000,
        walletId: cashId,
        categoryId: expCats.first.id,
        occurredAt: DateTime(2026, 11, 30),
        note: 'Coffee',
      ),
    );

    final snapshot = await db.backupDao.exportSnapshot();

    // Mutate DB after export
    await ledger.createWallet(
      name: 'Extra',
      type: WalletType.other,
      initialBalance: 99999,
      colorHex: 0xFF000000,
      iconName: 'wallet',
    );

    await db.backupDao.restoreSnapshot(snapshot);
    final restoredWallets = await ledger.watchWallets(includeHidden: true).first;
    expect(restoredWallets.length, 1);
    expect(restoredWallets.first.currentBalance, 20000);
  });

  test('budgets, recurring pay/skip, goals, and quick templates round-trip cleanly', () async {
    final cashId = await ledger.createWallet(
      name: 'Cash',
      type: WalletType.cash,
      initialBalance: 100000,
      colorHex: 0xFFCC785C,
      iconName: 'cash',
    );
    final bankId = await ledger.createWallet(
      name: 'Bank',
      type: WalletType.bank,
      initialBalance: 200000,
      colorHex: 0xFF3E9454,
      iconName: 'bank',
    );
    final expCats = await ledger.watchCategories(kind: CategoryKind.expense).first;
    final foodCat = expCats.first;

    // 1. Budgets & copyBudgetsFromMonth
    await ledger.upsertBudget(
      categoryId: foodCat.id,
      monthKey: '2026-11',
      limitAmount: 50000,
    );
    await ledger.createTransaction(
      TxInput(
        type: TxType.expense,
        amount: 15000,
        walletId: cashId,
        categoryId: foodCat.id,
        occurredAt: DateTime(2026, 11, 15),
      ),
    );
    final novBudgets = await ledger.watchMonthBudgets(2026, 11).first;
    expect(novBudgets.length, 1);
    expect(novBudgets.first.spentAmount, 15000);

    final copied = await ledger.copyBudgetsFromMonth(
      fromMonthKey: '2026-11',
      toMonthKey: '2026-12',
    );
    expect(copied, 1);
    final decBudgets = await ledger.watchMonthBudgets(2026, 12).first;
    expect(decBudgets.length, 1);
    expect(decBudgets.first.budget.limitAmount, 50000);

    // 2. Recurring pay & skip
    final ruleId = await ledger.createRecurringRule(
      title: 'Wi-Fi',
      type: TxType.expense,
      amount: 10000,
      walletId: cashId,
      categoryId: foodCat.id,
      frequency: RecurringFrequency.monthly,
      nextDueDate: DateTime(2026, 12, 1),
    );
    await ledger.payRecurringRule(ruleId);
    final cashAfterPay = (await ledger.watchWalletById(cashId).first)!;
    expect(cashAfterPay.currentBalance, 75000); // 1000 - 150 - 100
    var rules = await ledger.watchRecurringRules().first;
    expect(rules.first.rule.nextDueDate.month, 1); // Jan 2027

    await ledger.skipRecurringCycle(ruleId);
    rules = await ledger.watchRecurringRules().first;
    expect(rules.first.rule.nextDueDate.month, 2); // Feb 2027

    // 3. Savings Goal & transfer contribution
    final goalId = await ledger.createSavingsGoal(
      name: 'Emergency',
      targetAmount: 50000,
      walletId: bankId,
      colorHex: 0xFF3E9454,
      iconName: 'savings',
    );
    await ledger.contributeToGoal(
      goalId: goalId,
      deltaAmount: 50000,
      sourceWalletId: cashId,
    );
    final goals = await ledger.watchSavingsGoals().first;
    expect(goals.first.isCompleted, isTrue);
    expect((await ledger.watchWalletById(cashId).first)!.currentBalance, 25000);
    expect((await ledger.watchWalletById(bankId).first)!.currentBalance, 250000);

    // 4. Quick Templates & Backup v2 restore
    await ledger.createQuickTemplate(
      label: 'Cha',
      type: TxType.expense,
      amount: 2000,
      walletId: cashId,
      categoryId: foodCat.id,
    );
    final snap = await db.backupDao.exportSnapshot();
    expect(snap['schemaVersion'], 3);
    expect((snap['budgets'] as List).length, 2);
    expect((snap['recurringRules'] as List).length, 1);
    expect((snap['savingsGoals'] as List).length, 1);
    expect((snap['quickTemplates'] as List).length, 1);

    await db.backupDao.restoreSnapshot(snap);
    expect((await ledger.watchSavingsGoals().first).length, 1);
    expect((await ledger.watchQuickTemplates().first).length, 1);
    expect((await ledger.watchRecurringRules().first).length, 1);
  });

  test('soft delete moves transaction to trash, supports restore, and purges after 30 days', () async {
    final cashId = await ledger.createWallet(
      name: 'Cash',
      type: WalletType.cash,
      initialBalance: 10000,
      colorHex: 0xFFCC785C,
      iconName: 'cash',
    );
    final expCats = await ledger.watchCategories(kind: CategoryKind.expense).first;
    final txId = await ledger.createTransaction(
      TxInput(
        type: TxType.expense,
        amount: 2500,
        walletId: cashId,
        categoryId: expCats.first.id,
        occurredAt: DateTime.now(),
        note: 'Coffee',
      ),
    );
    expect((await ledger.watchWalletById(cashId).first)!.currentBalance, 7500);

    // Soft delete moves to trash and restores balance
    await ledger.deleteTransaction(txId);
    expect((await ledger.watchWalletById(cashId).first)!.currentBalance, 10000);
    expect((await ledger.watchTransactions(const TxFilter()).first).length, 0);
    expect((await ledger.watchTrashedTransactions().first).length, 1);

    // Restore brings it back and re-applies balance
    await ledger.restoreTransaction(txId);
    expect((await ledger.watchWalletById(cashId).first)!.currentBalance, 7500);
    expect((await ledger.watchTransactions(const TxFilter()).first).length, 1);
    expect((await ledger.watchTrashedTransactions().first).length, 0);

    // Purge expired items older than 30 days
    await ledger.deleteTransaction(txId);
    final purged = await ledger.purgeExpiredTrash(
      retention: const Duration(seconds: -1),
    );
    expect(purged, 1);
    expect((await ledger.watchTrashedTransactions().first).length, 0);
  });

  test('MonthlyInsights computes month-vs-last-month, top payees, forecast & unusual alerts', () async {
    final cashId = await ledger.createWallet(
      name: 'Cash',
      type: WalletType.cash,
      initialBalance: 500000,
      colorHex: 0xFFCC785C,
      iconName: 'cash',
    );
    final expCats = await ledger.watchCategories(kind: CategoryKind.expense).first;
    final foodCat = expCats.first;

    // Previous month (Oct 2026): 100.00
    await ledger.createTransaction(
      TxInput(
        type: TxType.expense,
        amount: 10000,
        walletId: cashId,
        categoryId: foodCat.id,
        occurredAt: DateTime(2026, 10, 10),
        note: 'Coffee',
      ),
    );
    // Current month (Nov 2026): 2x Coffee (1000 each) + 1x Big Dinner (20000)
    await ledger.createTransaction(
      TxInput(
        type: TxType.expense,
        amount: 1000,
        walletId: cashId,
        categoryId: foodCat.id,
        occurredAt: DateTime(2026, 11, 2),
        note: 'Coffee',
      ),
    );
    await ledger.createTransaction(
      TxInput(
        type: TxType.expense,
        amount: 1000,
        walletId: cashId,
        categoryId: foodCat.id,
        occurredAt: DateTime(2026, 11, 4),
        note: 'Coffee',
      ),
    );
    await ledger.createTransaction(
      TxInput(
        type: TxType.expense,
        amount: 20000,
        walletId: cashId,
        categoryId: foodCat.id,
        occurredAt: DateTime(2026, 11, 8),
        note: 'Big Dinner',
      ),
    );

    final insights = await db.analyticsDao
        .watchMonthlyInsights(DateTime(2026, 11, 1))
        .first;
    expect(insights.currentExpense, 22000);
    expect(insights.previousExpense, 10000);
    expect(insights.expenseChangePercent, closeTo(120.0, 0.1));
    expect(insights.topPayees.first.name, 'Big Dinner');
    expect(insights.topPayees[1].name, 'Coffee');
    expect(insights.topPayees[1].count, 2);
    expect(insights.unusualAlerts, isNotEmpty);
  });
}
