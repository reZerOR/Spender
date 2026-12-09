import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/daos/analytics_dao.dart';
import '../../core/database/daos/ledger_dao.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/home_widget_sync_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/money_text.dart';
import '../engagement/v2_engagement_service.dart';
import '../engagement/v2_widgets.dart';
import '../transactions/quick_add_sheet.dart';
import 'widgets/home_editorial_sections.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, this.initialQuickAdd});

  final String? initialQuickAdd;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String? _handledQuickAdd;
  String? _lastWidgetSignature;

  @override
  void initState() {
    super.initState();
    _maybeOpenDeepLinkedQuickAdd();
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialQuickAdd != oldWidget.initialQuickAdd) {
      _maybeOpenDeepLinkedQuickAdd();
    }
  }

  void _maybeOpenDeepLinkedQuickAdd() {
    final param = widget.initialQuickAdd;
    if (param == null || param.isEmpty || _handledQuickAdd == param) return;
    _handledQuickAdd = param;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final mode = param == 'people'
          ? QuickAddMode.people
          : (param == 'income' ? QuickAddMode.income : QuickAddMode.expense);
      showQuickAddSheet(context, initialMode: mode);
    });
  }

  @override
  Widget build(BuildContext context) {
    final wallets = ref.watch(activeWalletsProvider).value ?? const <Wallet>[];
    final people = ref.watch(peopleStreamProvider).value ?? const <Person>[];
    final monthSummary =
        ref.watch(currentMonthSummaryProvider).value ??
        const PeriodSummary(totalIncome: 0, totalExpense: 0);
    final monthBudgets =
        ref.watch(currentMonthBudgetsProvider).value ?? const [];
    final dueRecurring =
        ref.watch(dueRecurringRulesProvider).value ?? const [];
    final goals = ref.watch(savingsGoalsProvider).value ?? const [];
    final settings = ref.watch(settingsStreamProvider).value;
    final str = ref.watch(appStringsProvider);
    final recentTxs =
        ref.watch(recentTransactionsProvider).value ?? const <TxWithDetails>[];
    final colors = context.moneyColors;

    final catBudgetSum = monthBudgets.fold<int>(
      0,
      (s, b) => s + b.budget.limitAmount,
    );
    final budgetCap = (settings?.monthlyBudgetMinor ?? 0) > 0
        ? settings!.monthlyBudgetMinor
        : catBudgetSum;
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final remainingDays = (daysInMonth - now.day + 1).clamp(1, daysInMonth);
    final remainingBudget = budgetCap > monthSummary.totalExpense
        ? budgetCap - monthSummary.totalExpense
        : 0;
    final safeToSpendToday =
        budgetCap > 0 ? remainingBudget ~/ remainingDays : 0;

    final activityMap = ref.watch(dailyActivityMapProvider);
    final today = DateTime(now.year, now.month, now.day);
    final todayExpense = activityMap[today]?.expenseMinor ?? 0;
    final todayFmt = formatCurrencyRaw(
      todayExpense,
      settings,
      ignorePrivacy: true,
    );
    final widgetSubtitle = budgetCap > 0
        ? '${formatCurrencyRaw(safeToSpendToday, settings, ignorePrivacy: true)} safe today'
        : (dueRecurring.isNotEmpty
            ? '${dueRecurring.length} bill due'
            : 'Tap + Expense to log');
    final sig = '$todayFmt|$widgetSubtitle';
    if (_lastWidgetSignature != sig) {
      _lastWidgetSignature = sig;
      HomeWidgetSyncService.updateSummary(
        todaySpend: 'Spent $todayFmt',
        subtitle: widgetSubtitle,
      );
    }

    final totalWallets =
        wallets.fold<int>(0, (sum, w) => sum + w.currentBalance);
    var totalToGet = 0;
    var totalToGive = 0;
    for (final p in people) {
      if (p.netBalance > 0) totalToGet += p.netBalance;
      if (p.netBalance < 0) totalToGive += p.netBalance.abs();
    }
    final netWorth = totalWallets + totalToGet - totalToGive;

    final dueSoonPeople = people.where((p) {
      if (p.netBalance == 0 || p.nextDueDate == null) return false;
      final d = DateTime(
        p.nextDueDate!.year,
        p.nextDueDate!.month,
        p.nextDueDate!.day,
      );
      return d.difference(today).inDays <= 7;
    }).toList()
      ..sort((a, b) => a.nextDueDate!.compareTo(b.nextDueDate!));

    final isPrivacy = settings?.privacyMode ?? false;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 62,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              formatLocalizedDigits(
                DateFormat('EEE, MMM d').format(now),
                settings,
              ),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: colors.mutedText,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              str.appName,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
          ],
        ),
        actions: [
          V2StreakHeaderPill(
            walletCount: wallets.length,
            peopleCount: people.length,
          ),
          IconButton(
            onPressed: () => ref
                .read(ledgerDaoProvider)
                .updateSettings(privacyMode: !isPrivacy),
            icon: Icon(isPrivacy ? LucideIcons.eyeOff : LucideIcons.eye),
            tooltip: str.maskBalancesTooltip,
          ),
          IconButton(
            onPressed: () => context.push('/analytics'),
            icon: const Icon(LucideIcons.chartColumn),
            tooltip: str.analytics,
          ),
          IconButton(
            onPressed: () => context.push('/settings'),
            icon: const Icon(LucideIcons.settings),
            tooltip: str.settings,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 108),
        children: [
          TodayPaceHeroCard(
            now: now,
            budgetCap: budgetCap,
            safeToSpendToday: safeToSpendToday,
            todayExpense: todayExpense,
            remainingBudget: remainingBudget,
            remainingDays: remainingDays,
            totalWallets: totalWallets,
            totalToGet: totalToGet,
            totalToGive: totalToGive,
            netWorth: netWorth,
            monthSummary: monthSummary,
            settings: settings,
            str: str,
          ),
          const SizedBox(height: 16),
          const V2QuickPresetsStrip(),
          NeedsAttentionLedger(
            dueRecurring: dueRecurring,
            dueSoonPeople: dueSoonPeople,
            wallets: wallets,
            today: today,
            settings: settings,
            str: str,
          ),
          const SizedBox(height: 20),
          WalletsAndPlanningSection(
            wallets: wallets,
            goals: goals,
            dueRecurringCount: dueRecurring.length,
            str: str,
            settings: settings,
          ),
          const SizedBox(height: 20),
          GroupedRecentActivity(
            recentTxs: recentTxs,
            today: today,
            hasDuePeople:
                dueSoonPeople.isNotEmpty || totalToGet > 0 || totalToGive > 0,
            str: str,
            settings: settings,
          ),
        ],
      ),
    );
  }
}
