import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/icon_catalog.dart';
import '../../core/database/app_database.dart';
import '../../core/database/daos/ledger_dao.dart';
import '../../core/database/tables/enums.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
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
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 5),
      behavior: SnackBarBehavior.floating,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            insight.headline,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          const SizedBox(height: 2),
          Text(insight.detail, style: const TextStyle(fontSize: 12)),
        ],
      ),
      action: SnackBarAction(
        label: onLogAnother != null ? 'Log Another' : insight.nextActionLabel,
        onPressed: () {
          if (onLogAnother != null) {
            onLogAnother();
          } else {
            GoRouter.of(context).push(insight.nextActionRoute);
          }
        },
      ),
    ),
  );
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
                  snapshot.loggedToday
                      ? LucideIcons.flame
                      : LucideIcons.zap,
                  color: snapshot.loggedToday
                      ? AppColors.primary
                      : colors.warning,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    snapshot.currentStreakDays > 0
                        ? '${snapshot.currentStreakDays}-day clarity streak'
                        : 'Start your clarity streak today',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: (snapshot.loggedToday
                            ? colors.income
                            : AppColors.primary)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    snapshot.loggedToday ? 'Today ✓' : '1 log counts',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: snapshot.loggedToday
                          ? colors.income
                          : AppColors.primary,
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
                Text(
                  '${snapshot.totalEntries} logs • $walletCount wallets • $peopleCount people',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: colors.mutedText),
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
  const V2QuickPresetsStrip({super.key});

  Future<void> _tapPreset(
    BuildContext context,
    WidgetRef ref,
    QuickLogPreset preset,
  ) async {
    final ledger = ref.read(ledgerDaoProvider);
    final settings = ref.read(settingsStreamProvider).value;
    final snapshot = ref.read(v2HabitSnapshotProvider);
    final allTxs =
        ref.read(allTransactionsForHabitProvider).value ??
        const <TxWithDetails>[];
    final people = ref.read(peopleStreamProvider).value ?? const <Person>[];

    await ledger.createTransaction(
      TxInput(
        type: TxType.expense,
        amount: preset.amountMinor,
        walletId: preset.walletId,
        categoryId: preset.categoryId,
        occurredAt: DateTime.now(),
        note: preset.label,
      ),
    );

    if (!context.mounted) return;
    final reward = V2RewardGenerator.buildAfterSave(
      savedType: TxType.expense,
      savedAmount: preset.amountMinor,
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
    final settings = ref.watch(settingsStreamProvider).value;
    final colors = context.moneyColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '1-Tap Quick Log',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ...snapshot.presets.map((p) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    avatar: Icon(
                      IconCatalog.byName(p.iconName),
                      size: 16,
                      color: Color(p.colorHex),
                    ),
                    label: Text(
                      '${p.label} • ${formatCurrencyRaw(p.amountMinor, settings)}',
                    ),
                    onPressed: () => _tapPreset(context, ref, p),
                  ),
                );
              }),
              _uniformQuickPill(
                context,
                icon: LucideIcons.circleMinus,
                iconColor: colors.expense,
                label: 'Expense',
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
                label: 'Income',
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
                label: 'Transfer',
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
                label: 'People',
                onTap: () => showQuickAddSheet(
                  context,
                  initialMode: QuickAddMode.people,
                ),
              ),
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
