import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/icon_catalog.dart';
import '../../core/database/app_database.dart';
import '../../core/database/daos/ledger_dao.dart';
import '../../core/database/tables/enums.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/money_formatter.dart';
import '../../core/widgets/liquid_glass_surface.dart';
import '../../core/widgets/money_text.dart';
import '../transactions/quick_add_sheet.dart';
import 'v2_engagement_service.dart';

void showV2RewardBanner(
  BuildContext context,
  V2RewardInsight insight, {
  VoidCallback? onLogAnother,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final theme = Theme.of(context);
  final colors = context.moneyColors;
  final primary = theme.colorScheme.primary;
  final isDark = theme.brightness == Brightness.dark;
  final bottomPad = MediaQuery.paddingOf(context).bottom;
  final path = GoRouter.maybeOf(context)?.state.uri.path ?? '';
  final hasShellDock = path.startsWith('/home') ||
      path.startsWith('/transactions') ||
      path.startsWith('/people') ||
      path.startsWith('/wallets');
  final actionLabel = onLogAnother != null
      ? 'Log Another'
      : insight.nextActionLabel;

  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 5),
      behavior: SnackBarBehavior.floating,
      dismissDirection: DismissDirection.horizontal,
      backgroundColor: Colors.transparent,
      elevation: 0,
      padding: EdgeInsets.zero,
      margin: EdgeInsets.fromLTRB(
        14,
        0,
        14,
        hasShellDock ? bottomPad + 84 : 16,
      ),
      content: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? const Color(0x66000000)
                  : const Color(0x1F141413),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: LiquidGlassCard(
          borderRadius: 16,
          fallbackColor: theme.colorScheme.surfaceContainerHighest,
          padding: const EdgeInsets.fromLTRB(12, 11, 10, 11),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: isDark ? 0.22 : 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: primary.withValues(alpha: 0.35),
                  ),
                ),
                child: Icon(
                  LucideIcons.sparkles,
                  size: 17,
                  color: primary,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      insight.headline,
                      style: TextStyle(
                        color: theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      insight.detail,
                      style: TextStyle(
                        color: colors.mutedText,
                        fontSize: 11.5,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: primary.withValues(alpha: isDark ? 0.24 : 0.14),
                borderRadius: BorderRadius.circular(999),
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () {
                    messenger.hideCurrentSnackBar();
                    if (onLogAnother != null) {
                      onLogAnother();
                    } else {
                      GoRouter.of(context).push(insight.nextActionRoute);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: primary.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      actionLabel,
                      style: TextStyle(
                        color: primary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class V2StreakHeaderPill extends ConsumerWidget {
  const V2StreakHeaderPill({
    super.key,
    required this.walletCount,
    required this.peopleCount,
  });

  final int walletCount;
  final int peopleCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = ref.watch(v2HabitSnapshotProvider);
    final colors = context.moneyColors;
    final accent = snapshot.shieldActive
        ? colors.transfer
        : (snapshot.loggedToday ? colors.income : AppColors.primary);
    final label = snapshot.currentStreakDays > 0
        ? '${snapshot.currentStreakDays}d'
        : 'Streak';

    return Tooltip(
      message: 'Clarity streak',
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => showModalBottomSheet<void>(
          context: context,
          useRootNavigator: true,
          useSafeArea: true,
          builder: (ctx) => Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                V2StreakPiggyBankCard(
                  walletCount: walletCount,
                  peopleCount: peopleCount,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    context.push('/analytics');
                  },
                  icon: const Icon(LucideIcons.calendarDays, size: 16),
                  label: const Text('View 1-Year Activity Heatmap'),
                ),
              ],
            ),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: colors.softSurface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: colors.hairline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                snapshot.shieldActive
                    ? LucideIcons.shieldCheck
                    : LucideIcons.flame,
                size: 14,
                color: accent,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 5),
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: snapshot.loggedToday ? colors.income : colors.warning,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class V2StreakPiggyBankCard extends ConsumerWidget {
  const V2StreakPiggyBankCard({
    super.key,
    required this.walletCount,
    required this.peopleCount,
  });

  final int walletCount;
  final int peopleCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = ref.watch(v2HabitSnapshotProvider);
    final colors = context.moneyColors;

    return LiquidGlassCard(
      fallbackColor: colors.softSurface,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                snapshot.shieldActive
                    ? LucideIcons.shieldCheck
                    : (snapshot.loggedToday
                        ? LucideIcons.flame
                        : LucideIcons.zap),
                color: snapshot.shieldActive
                    ? colors.transfer
                    : (snapshot.loggedToday
                        ? AppColors.primary
                        : colors.warning),
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  snapshot.shieldActive
                      ? 'Shield active • ${snapshot.currentStreakDays}-day streak'
                      : (snapshot.currentStreakDays > 0
                          ? '${snapshot.currentStreakDays}-day clarity streak'
                          : 'Start your clarity streak today'),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (snapshot.loggedToday
                          ? colors.income
                          : (snapshot.shieldActive
                              ? colors.transfer
                              : AppColors.primary))
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  snapshot.loggedToday
                      ? 'Today ✓'
                      : (snapshot.shieldActive ? 'Protected' : '1 log counts'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: snapshot.loggedToday
                        ? colors.income
                        : (snapshot.shieldActive
                            ? colors.transfer
                            : AppColors.primary),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: snapshot.weekDots.map((dot) {
              return Column(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: dot.logged
                          ? AppColors.primary
                          : Theme.of(context).colorScheme.surface,
                      border: Border.all(
                        color: dot.isToday
                            ? AppColors.primary
                            : colors.hairline,
                        width: dot.isToday ? 1.8 : 1,
                      ),
                    ),
                    child: dot.logged
                        ? const Icon(
                            LucideIcons.check,
                            size: 14,
                            color: Colors.white,
                          )
                        : null,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    dot.dayInitial,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight:
                          dot.isToday ? FontWeight.w700 : FontWeight.w500,
                      color: dot.isToday ? AppColors.primary : colors.mutedText,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${snapshot.totalEntries} logs • ${snapshot.activeMonthsCount} mo • ${snapshot.settledPeopleCount} settled',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.mutedText,
                  ),
                ),
              ),
              if (!snapshot.loggedToday)
                GestureDetector(
                  onTap: () => showQuickAddSheet(context),
                  child: const Text(
                    'Log now →',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class V2QuickPresetsStrip extends ConsumerWidget {
  const V2QuickPresetsStrip({super.key, this.showTitle = true});

  final bool showTitle;

  Future<void> _tapQuickLog(
    BuildContext context,
    WidgetRef ref, {
    required TxType type,
    required int amountMinor,
    required int walletId,
    required int categoryId,
    required String label,
  }) async {
    final ledger = ref.read(ledgerDaoProvider);
    final settings = ref.read(settingsStreamProvider).value;
    final snapshot = ref.read(v2HabitSnapshotProvider);
    final allTxs =
        ref.read(allTransactionsForHabitProvider).value ??
        const <TxWithDetails>[];
    final people = ref.read(peopleStreamProvider).value ?? const <Person>[];

    await ledger.createTransaction(
      TxInput(
        type: type,
        amount: amountMinor,
        walletId: walletId,
        categoryId: categoryId,
        occurredAt: DateTime.now(),
        note: label,
      ),
    );

    if (snapshot.shieldActive && !snapshot.loggedToday) {
      await ref
          .read(v2PrefsProvider.notifier)
          .consumeMonthlyShield(LedgerDao.monthKeyFor(DateTime.now()));
    }

    if (!context.mounted) return;
    final reward = V2RewardGenerator.buildAfterSave(
      savedType: type,
      savedAmount: amountMinor,
      settings: settings,
      snapshot: snapshot,
      allTxs: allTxs,
      people: people,
    );
    showV2RewardBanner(
      context,
      reward,
      onLogAnother: () => showQuickAddSheet(context),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = ref.watch(v2HabitSnapshotProvider);
    final pinnedTemplates =
        ref.watch(quickTemplatesProvider).value ??
        const <QuickTemplateWithDetails>[];
    final settings = ref.watch(settingsStreamProvider).value;
    final str = ref.watch(appStringsProvider);
    final colors = context.moneyColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showTitle) ...[
          Text(
            str.quickActions,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
        ],
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _uniformQuickPill(
                context,
                icon: LucideIcons.circleMinus,
                iconColor: colors.expense,
                label: str.expense,
                onTap: () => showQuickAddSheet(
                  context,
                  initialMode: QuickAddMode.expense,
                ),
              ),
              const SizedBox(width: 8),
              _uniformQuickPill(
                context,
                icon: LucideIcons.circlePlus,
                iconColor: colors.income,
                label: str.income,
                onTap: () => showQuickAddSheet(
                  context,
                  initialMode: QuickAddMode.income,
                ),
              ),
              const SizedBox(width: 8),
              _uniformQuickPill(
                context,
                icon: LucideIcons.arrowLeftRight,
                iconColor: colors.transfer,
                label: str.transfer,
                onTap: () => showQuickAddSheet(
                  context,
                  initialMode: QuickAddMode.transfer,
                ),
              ),
              const SizedBox(width: 8),
              _uniformQuickPill(
                context,
                icon: LucideIcons.users,
                iconColor: AppColors.primary,
                label: str.people,
                onTap: () => showQuickAddSheet(
                  context,
                  initialMode: QuickAddMode.people,
                ),
              ),
              ...pinnedTemplates.map((tpl) {
                final t = tpl.template;
                final type = TxType.fromDb(t.type);
                final icon = tpl.category != null
                    ? IconCatalog.byName(tpl.category!.iconName)
                    : LucideIcons.pin;
                final color = tpl.category != null
                    ? Color(tpl.category!.colorHex)
                    : AppColors.primary;
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: InputChip(
                    avatar: Icon(icon, size: 15, color: color),
                    label: Text(
                      '${t.label} • ${formatCurrencyRaw(t.amount, settings)}',
                    ),
                    onPressed: () => _tapQuickLog(
                      context,
                      ref,
                      type: type,
                      amountMinor: t.amount,
                      walletId: t.walletId,
                      categoryId: t.categoryId,
                      label: t.label,
                    ),
                    onDeleted: () => ref
                        .read(ledgerDaoProvider)
                        .deleteQuickTemplate(t.id),
                  ),
                );
              }),
              ...snapshot.presets.map((p) {
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ActionChip(
                    avatar: Icon(
                      IconCatalog.byName(p.iconName),
                      size: 16,
                      color: Color(p.colorHex),
                    ),
                    label: Text(
                      '${p.label} • ${formatCurrencyRaw(p.amountMinor, settings)}',
                    ),
                    onPressed: () => _tapQuickLog(
                      context,
                      ref,
                      type: TxType.expense,
                      amountMinor: p.amountMinor,
                      walletId: p.walletId,
                      categoryId: p.categoryId,
                      label: p.label,
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _uniformQuickPill(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String label,
    required VoidCallback onTap,
  }) {
    return ActionChip(
      avatar: Icon(icon, size: 17, color: iconColor),
      label: Text(label),
      onPressed: onTap,
    );
  }
}

Future<void> showV2CashAdjustDialog(
  BuildContext context,
  WidgetRef ref,
  Wallet cashWallet,
  AppSetting? settings,
) async {
  final decimals = settings?.decimalDigits ?? 2;
  final ctrl = TextEditingController(
    text: MoneyFormatter.toEditableString(
      cashWallet.currentBalance,
      decimalDigits: decimals,
    ),
  );
  final saved = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Check "${cashWallet.name}"'),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        decoration: InputDecoration(
          labelText: 'Actual Cash on Hand',
          prefixText: '${settings?.currencySymbol ?? '৳'} ',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Sync'),
        ),
      ],
    ),
  );
  if (saved == true) {
    final actual = MoneyFormatter.parseToMinorUnits(
      ctrl.text,
      decimalDigits: decimals,
    );
    if (actual != null && actual != cashWallet.currentBalance) {
      final diff = actual - cashWallet.currentBalance;
      await ref.read(ledgerDaoProvider).createTransaction(
            TxInput(
              type: TxType.adjustment,
              amount: diff.abs(),
              walletId: cashWallet.id,
              adjustmentSign: diff >= 0 ? 1 : -1,
              occurredAt: DateTime.now(),
              note: 'Weekly cash check-in',
            ),
          );
    }
    await ref.read(v2PrefsProvider.notifier).markCashCheckedNow();
  }
}

class V2CashCheckInCard extends ConsumerWidget {
  const V2CashCheckInCard({super.key, required this.wallets});

  final List<Wallet> wallets;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(v2PrefsProvider).value;
    final settings = ref.watch(settingsStreamProvider).value;
    if (settings?.cashCheckInEnabled != true) return const SizedBox.shrink();
    final colors = context.moneyColors;
    final cashWallet = wallets
        .where((w) => WalletType.fromDb(w.type) == WalletType.cash)
        .firstOrNull;

    if (cashWallet == null || prefs == null) return const SizedBox.shrink();
    final lastCheck = prefs.lastCashCheckAt ?? cashWallet.createdAt;
    if (DateTime.now().difference(lastCheck).inDays < 7) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LiquidGlassCard(
        fallbackColor: colors.softSurface,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(LucideIcons.banknote, color: AppColors.primary, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Still have ${formatCurrencyRaw(cashWallet.currentBalance, settings)} in ${cashWallet.name}?',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    'Quick 7-day cash reality check',
                    style: TextStyle(fontSize: 11.5, color: colors.mutedText),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () =>
                  showV2CashAdjustDialog(context, ref, cashWallet, settings),
              child: const Text('Adjust'),
            ),
            FilledButton.tonal(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                minimumSize: const Size(0, 32),
              ),
              onPressed: () =>
                  ref.read(v2PrefsProvider.notifier).markCashCheckedNow(),
              child: const Text('Exact'),
            ),
          ],
        ),
      ),
    );
  }
}

class V2WeeklyMysteryAuditCard extends ConsumerWidget {
  const V2WeeklyMysteryAuditCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsStreamProvider).value;
    if (settings?.weeklyDigestEnabled != true) {
      return const SizedBox.shrink();
    }

    final snapshot = ref.watch(v2HabitSnapshotProvider);
    final prefs = ref.watch(v2PrefsProvider).value;
    final colors = context.moneyColors;
    final now = DateTime.now();
    final weekKey = '${now.year}-W${DateFormat('D').format(now).padLeft(3, '0').substring(0, 2)}';

    if (snapshot.mysteryAuditTitle == null ||
        snapshot.mysteryAuditDetail == null ||
        prefs?.dismissedAuditWeek == weekKey) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LiquidGlassCard(
        fallbackColor: colors.cardSurface,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(LucideIcons.sparkles, color: AppColors.primary, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    snapshot.mysteryAuditTitle!,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    snapshot.mysteryAuditDetail!,
                    style: TextStyle(fontSize: 12, color: colors.mutedText),
                  ),
                ],
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: () => ref
                  .read(v2PrefsProvider.notifier)
                  .dismissWeeklyAudit(weekKey),
              icon: Icon(LucideIcons.x, size: 16, color: colors.mutedText),
            ),
          ],
        ),
      ),
    );
  }
}

class V2NextStepCard extends StatelessWidget {
  const V2NextStepCard({super.key, required this.hasDuePeople});

  final bool hasDuePeople;

  @override
  Widget build(BuildContext context) {
    final colors = context.moneyColors;
    return LiquidGlassCard(
      fallbackColor: colors.cardSurface,
      child: ListTile(
        leading: const Icon(LucideIcons.compass, color: AppColors.primary),
        title: Text(
          hasDuePeople
              ? 'Check who owes you or is due soon'
              : 'See where your money went this month',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          hasDuePeople
              ? 'Settle partial or full amounts in one tap'
              : 'Category donut & daily cashflow chart',
          style: TextStyle(fontSize: 12, color: colors.mutedText),
        ),
        trailing: const Icon(LucideIcons.arrowRight),
        onTap: () {
          if (hasDuePeople) {
            context.go('/people');
          } else {
            context.push('/analytics');
          }
        },
      ),
    );
  }
}
