import 'package:drift/native.dart';
import 'package:expense_track/app.dart';
import 'package:expense_track/core/database/app_database.dart';
import 'package:expense_track/core/providers/app_providers.dart';
import 'package:expense_track/features/engagement/share_card_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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

      // Home keeps the clean 7-day week streak card & uniform Quick Log pills
      expect(find.text('My Money'), findsOneWidget);
      expect(find.text('Start your clarity streak today'), findsOneWidget);
      expect(find.text('1-Tap Quick Log'), findsOneWidget);
      expect(find.text('NET POSITION'), findsOneWidget);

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
}
