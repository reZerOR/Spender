import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/icon_catalog.dart';
import '../../core/database/app_database.dart';
import '../../core/database/daos/analytics_dao.dart';
import '../../core/database/daos/ledger_dao.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/liquid_glass_surface.dart';
import '../../core/widgets/money_text.dart';
import '../engagement/v2_widgets.dart';
import '../transactions/quick_add_sheet.dart';
import '../transactions/widgets/transaction_tile.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallets = ref.watch(activeWalletsProvider).value ?? const <Wallet>[];
    final people = ref.watch(peopleStreamProvider).value ?? const <Person>[];
    final monthSummary = ref.watch(currentMonthSummaryProvider).value ??
        const PeriodSummary(totalIncome: 0, totalExpense: 0);
    final recentTxs =
        ref.watch(recentTransactionsProvider).value ?? const <TxWithDetails>[];
    final colors = context.moneyColors;

    final totalWallets =
        wallets.fold<int>(0, (sum, w) => sum + w.currentBalance);
    var totalToGet = 0;
    var totalToGive = 0;
    for (final p in people) {
      if (p.netBalance > 0) totalToGet += p.netBalance;
      if (p.netBalance < 0) totalToGive += p.netBalance.abs();
    }
    final netWorth = totalWallets + totalToGet - totalToGive;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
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

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Money',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            onPressed: () => context.push('/analytics'),
            icon: const Icon(LucideIcons.chartColumn),
            tooltip: 'Analytics',
          ),
          IconButton(
            onPressed: () => context.push('/settings'),
            icon: const Icon(LucideIcons.settings),
            tooltip: 'Settings',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        children: [
          V2StreakPiggyBankCard(
            walletCount: wallets.length,
            peopleCount: people.length,
          ),
          const SizedBox(height: 12),
          // Net Position Hero Card
          LiquidGlassCard(
            fallbackColor: colors.cardSurface,
            padding: const EdgeInsets.all(18),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'NET POSITION',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: colors.mutedText,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        DateFormat('MMM yyyy').format(now),
                        style: Theme.of(context)
                            .textTheme
                            .labelSmall
                            ?.copyWith(color: colors.mutedText),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  MoneyText(
                    netWorth,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        'Total in Wallets: ',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: colors.mutedText),
                      ),
                      MoneyText(
                        totalWallets,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => context.go('/people'),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: colors.hairline),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "You'll Get",
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(color: colors.mutedText),
                                ),
                                const SizedBox(height: 2),
                                MoneyText(
                                  totalToGet,
                                  color: colors.income,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: InkWell(
                          onTap: () => context.go('/people'),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: colors.hairline),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'You Owe',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(color: colors.mutedText),
                                ),
                                const SizedBox(height: 2),
                                MoneyText(
                                  totalToGive,
                                  color: colors.expense,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
          ),
          const SizedBox(height: 12),

          // Monthly Income vs Expense strip
          LiquidGlassCard(
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => context.push('/analytics'),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'This Month Income',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: colors.mutedText),
                          ),
                          const SizedBox(height: 2),
                          MoneyText(
                            monthSummary.totalIncome,
                            color: colors.income,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 32,
                      color: colors.hairline,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'This Month Expense',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: colors.mutedText),
                          ),
                          const SizedBox(height: 2),
                          MoneyText(
                            monthSummary.totalExpense,
                            color: colors.expense,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    Icon(LucideIcons.chevronRight, color: colors.mutedText),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),

          const V2QuickPresetsStrip(),
          const SizedBox(height: 18),

          // Wallets quick strip
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Wallets',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              TextButton(
                onPressed: () => context.go('/wallets'),
                child: const Text('See all'),
              ),
            ],
          ),
          if (wallets.isEmpty)
            const Text('No wallets yet.')
          else
            SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: wallets.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final w = wallets[index];
                  return SizedBox(
                    width: 155,
                    child: Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => context.push('/wallets/${w.id}'),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    IconCatalog.byName(w.iconName),
                                    size: 18,
                                    color: Color(w.colorHex),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      w.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelLarge,
                                    ),
                                  ),
                                ],
                              ),
                              MoneyText(
                                w.currentBalance,
                                color: w.currentBalance < 0
                                    ? colors.warning
                                    : null,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

          if (dueSoonPeople.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              'Due Soon & Overdue',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            ...dueSoonPeople.take(3).map((p) {
              final d = DateTime(
                p.nextDueDate!.year,
                p.nextDueDate!.month,
                p.nextDueDate!.day,
              );
              final diff = d.difference(today).inDays;
              final dueText = diff < 0
                  ? 'Overdue by ${-diff}d'
                  : (diff == 0 ? 'Due today' : 'Due in ${diff}d');
              final isGet = p.netBalance > 0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    onTap: () => context.push('/people/${p.id}'),
                    leading: Icon(
                      LucideIcons.bellRing,
                      color: diff <= 0 ? colors.warning : colors.mutedText,
                    ),
                    title: Text(p.name),
                    subtitle: Text(
                      '${isGet ? "You'll get" : 'You owe'} • $dueText',
                    ),
                    trailing: MoneyText(
                      p.netBalance.abs(),
                      color: isGet ? colors.income : colors.expense,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              );
            }),
          ],

          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Activity',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              TextButton(
                onPressed: () => context.go('/transactions'),
                child: const Text('See all'),
              ),
            ],
          ),
          if (recentTxs.isEmpty)
            EmptyStateCard(
              icon: LucideIcons.circlePlus,
              title: 'Every untracked note disappears quietly',
              subtitle:
                  'Log your very first spend or income in 3 seconds to start your clarity streak.',
              action: FilledButton(
                onPressed: () => showQuickAddSheet(context),
                child: const Text('Log First Entry'),
              ),
            )
          else ...[
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < recentTxs.length; i++) ...[
                    TransactionTile(
                      item: recentTxs[i],
                      onTap: () => showQuickAddSheet(
                        context,
                        existingTx: recentTxs[i],
                      ),
                    ),
                    if (i < recentTxs.length - 1) const Divider(height: 1),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            V2NextStepCard(
              hasDuePeople:
                  dueSoonPeople.isNotEmpty || totalToGet > 0 || totalToGive > 0,
            ),
          ],
        ],
      ),
    );
  }
}
