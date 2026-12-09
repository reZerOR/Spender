import 'package:drift/native.dart';
import 'package:expense_track/app.dart';
import 'package:expense_track/core/database/app_database.dart';
import 'package:expense_track/core/database/daos/ledger_dao.dart';
import 'package:expense_track/core/database/tables/enums.dart';
import 'package:expense_track/core/providers/app_providers.dart';
import 'package:expense_track/features/engagement/share_card_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets(
    'Home keeps 7-day week streak, uniform Quick Log pills, and navigates to Analytics heatmap + Share Card',
    timeout: const Timeout(Duration(seconds: 25)),
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
          ],
          child: const ExpenseTrackApp(),
        ),
      );

      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Never wonder where your cash went'), findsOneWidget);

      await tester.ensureVisible(find.text('Start My Streak'));
      await tester.pump();
      await tester.tap(find.text('Start My Streak'));

      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 400));

      // Home leads with Spendar editorial header, today's spend/pace hero & quick actions
      expect(find.text('Spendar'), findsOneWidget);
      expect(find.text('Spent today'), findsOneWidget);
      expect(find.text('Quick actions'), findsOneWidget);
      expect(find.text('Expense'), findsOneWidget);

      // Tap-to-expand hero reveals Wallets, People net, and Net worth
      await tester.tap(find.text('Wallets & flow'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('People net'), findsOneWidget);
      expect(find.text('Net worth'), findsOneWidget);

      // Privacy mode eye toggle masks balances
      await tester.tap(find.byTooltip('Mask balances'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('•••••'), findsWidgets);
      await tester.tap(find.byTooltip('Mask balances'));
      await tester.pump(const Duration(milliseconds: 200));

      // Tapping the compact header streak pill opens the 7-day clarity sheet
      await tester.tap(find.byTooltip('Clarity streak'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Start your clarity streak today'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 300));

      // Navigate to Analytics for GitHub-style heatmap and Share Card
      await tester.tap(find.byTooltip('Analytics'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Activity Heatmap (1 Year)'), findsOneWidget);
      expect(find.text('Share Card'), findsOneWidget);

      await tester.tap(find.text('Share Card'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Share Clarity Card'), findsOneWidget);
      expect(find.text('THIS MONTH EXPENSE'), findsOneWidget);
      expect(find.text('Days Logged'), findsOneWidget);
      expect(find.text('Days Missed'), findsOneWidget);
      expect(find.text('Peak Day'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(ShareSummarySheet),
          matching: find.text('Year'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('THIS YEAR EXPENSE'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
    },
  );

  testWidgets(
    'Settings lets user pick Liquid Glass (Dark) theme',
    timeout: const Timeout(Duration(seconds: 20)),
    (WidgetTester tester) async {
      await db.ledgerDao.completeOnboarding(
        currencyCode: 'BDT',
        currencySymbol: '৳',
        decimalDigits: 2,
        starterWallets: const [],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: const ExpenseTrackApp(),
        ),
      );

      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.byTooltip('Settings'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.text('Theme'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Liquid Glass (Dark)'), findsOneWidget);
      expect(find.text('Liquid Glass (Light)'), findsOneWidget);
      expect(find.text('Midnight OLED'), findsOneWidget);
      expect(find.text('Forest Emerald'), findsOneWidget);

      await tester.tap(find.text('Liquid Glass (Dark)'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Liquid Glass (Dark)'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
    },
  );

  testWidgets(
    'QuickAdd numeric keypad logs expense and Safe-to-Spend budget card updates',
    timeout: const Timeout(Duration(seconds: 25)),
    (WidgetTester tester) async {
      await db.ledgerDao.completeOnboarding(
        currencyCode: 'BDT',
        currencySymbol: '৳',
        decimalDigits: 2,
        starterWallets: const [],
      );
      await db.ledgerDao.createWallet(
        name: 'Hand Cash',
        type: WalletType.cash,
        initialBalance: 500000,
        colorHex: 0xFFCC785C,
        iconName: 'cash',
      );
      await db.ledgerDao.updateSettings(monthlyBudgetMinor: 300000);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: const ExpenseTrackApp(),
        ),
      );

      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Safe to spend today'), findsOneWidget);

      // Open QuickAdd via detached LucideIcons.plus button
      await tester.tap(find.byIcon(LucideIcons.plus).last);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Quick Add'), findsOneWidget);
      await tester.tap(find.text('1'));
      await tester.tap(find.text('5'));
      await tester.tap(find.text('0'));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.text('Save'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.textContaining('4,850'), findsWidgets);

      // Reward banner uses horizontal swipe dismissal and styled Log Another pill
      final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(snackBar.dismissDirection, DismissDirection.horizontal);
      expect(find.text('Log Another'), findsOneWidget);

      // Dismiss banner by swiping horizontally and verify WalletDetail uses navbar +
      await tester.fling(
        find.textContaining('Logged'),
        const Offset(500, 0),
        1000,
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(SnackBar), findsNothing);

      await tester.tap(find.text('Hand Cash').first);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Wallet History'), findsOneWidget);
      expect(find.text('Record'), findsNothing);
      expect(find.byIcon(LucideIcons.plus), findsWidgets);

      await tester.tap(find.byIcon(LucideIcons.plus).last);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Quick Add'), findsOneWidget);
      expect(find.text('Hand Cash'), findsWidgets);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
    },
  );

  testWidgets(
    'SwipeableTransactionTile supports swipe-right to repeat and swipe-left to trash with undo',
    timeout: const Timeout(Duration(seconds: 25)),
    (WidgetTester tester) async {
      await tester.runAsync(() async {
        await db.ledgerDao.completeOnboarding(
          currencyCode: 'BDT',
          currencySymbol: '৳',
          decimalDigits: 2,
          starterWallets: const [],
        );
        final walletId = await db.ledgerDao.createWallet(
          name: 'Hand Cash',
          type: WalletType.cash,
          initialBalance: 100000,
          colorHex: 0xFFCC785C,
          iconName: 'cash',
        );
        final cats = await db.ledgerDao
            .watchCategories(kind: CategoryKind.expense)
            .first;
        await db.ledgerDao.createTransaction(
          TxInput(
            type: TxType.expense,
            amount: 4500,
            walletId: walletId,
            categoryId: cats.first.id,
            occurredAt: DateTime.now(),
            note: 'Morning Tea',
          ),
        );
      });

      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: const ExpenseTrackApp(),
          ),
        );

        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 400));

        // Navigate to Txns tab
        await tester.tap(find.text('Txns'));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.textContaining('Morning Tea'), findsOneWidget);

        // Swipe right -> opens Quick Add prefilled to repeat without removing item
        await tester.fling(
          find.textContaining('Morning Tea'),
          const Offset(500, 0),
          1200,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Quick Add'), findsOneWidget);
        expect(find.text('45'), findsOneWidget);

        // Close Quick Add sheet and confirm original row is still intact
        Navigator.of(tester.element(find.text('Quick Add'))).pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.textContaining('Morning Tea'), findsOneWidget);

        // Swipe left -> moves transaction to Trash and shows Undo SnackBar
        await tester.fling(
          find.textContaining('Morning Tea'),
          const Offset(-500, 0),
          1200,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pump(const Duration(milliseconds: 250));

        expect(find.textContaining('Morning Tea'), findsNothing);
        expect(find.text('Moved to Trash'), findsOneWidget);
        expect(find.text('Undo'), findsOneWidget);

        // Tap Undo -> restores transaction
        await tester.tap(find.text('Undo'));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.textContaining('Morning Tea'), findsOneWidget);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 100));
      }
    },
  );
}
