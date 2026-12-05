import 'package:drift/native.dart';
import 'package:expense_track/core/database/app_database.dart';
import 'package:expense_track/core/database/daos/ledger_dao.dart';
import 'package:expense_track/core/database/tables/enums.dart';
import 'package:expense_track/core/providers/app_providers.dart';
import 'package:expense_track/core/theme/app_theme.dart';
import 'package:expense_track/features/analytics/analytics_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase db;
  late String categoryName;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    final walletId = await db.ledgerDao.createWallet(
      name: 'Cash',
      type: WalletType.cash,
      initialBalance: 100000,
      colorHex: 0xFFCC785C,
      iconName: 'cash',
    );
    final expCats =
        await db.ledgerDao.watchCategories(kind: CategoryKind.expense).first;
    categoryName = expCats.first.name;
    await db.ledgerDao.createTransaction(
      TxInput(
        type: TxType.expense,
        amount: 25000,
        walletId: walletId,
        categoryId: expCats.first.id,
        occurredAt: DateTime.now(),
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets(
    'AnalyticsScreen loads period summary and category breakdown',
    timeout: const Timeout(Duration(seconds: 20)),
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const AnalyticsScreen(),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Net Savings'), findsOneWidget);
      expect(find.text(categoryName), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
    },
  );
}
