import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/icon_catalog.dart';
import '../../core/database/tables/enums.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/liquid_glass_surface.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/option_picker_sheet.dart';
import '../transactions/quick_add_sheet.dart';
import 'wallet_delete_dialog.dart';
import 'wallet_form_sheet.dart';

class WalletsScreen extends ConsumerWidget {
  const WalletsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final walletsAsync = ref.watch(activeWalletsProvider);
    final hiddenAsync = ref.watch(hiddenWalletsProvider);
    final colors = context.moneyColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Wallets'),
        actions: [
          if ((hiddenAsync.value ?? const []).isNotEmpty)
            TextButton.icon(
              onPressed: () => context.push('/settings/hidden-wallets'),
              icon: const Icon(LucideIcons.eyeOff, size: 18),
              label: Text('Hidden (${hiddenAsync.value!.length})'),
            ),
          IconButton(
            onPressed: () => showModalBottomSheet(
              context: context,
              useRootNavigator: true,
              isScrollControlled: true,
              useSafeArea: true,
              builder: (_) => const WalletFormSheet(),
            ),
            icon: const Icon(LucideIcons.plus),
            tooltip: 'Add Wallet',
          ),
          IconButton(
            onPressed: () => context.push('/settings'),
            icon: const Icon(LucideIcons.settings),
            tooltip: 'Settings',
          ),
        ],
      ),
      body: walletsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (wallets) {
          final totalLiquid =
              wallets.fold<int>(0, (sum, w) => sum + w.currentBalance);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            children: [
              LiquidGlassCard(
                fallbackColor: colors.cardSurface,
                padding: const EdgeInsets.all(18),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TOTAL LIQUID BALANCE',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: colors.mutedText,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      MoneyText(
                        totalLiquid,
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: wallets.length < 2
                                ? null
                                : () => showQuickAddSheet(
                                      context,
                                      initialMode: QuickAddMode.transfer,
                                    ),
                            icon: const Icon(LucideIcons.arrowLeftRight, size: 18),
                            label: const Text('Transfer'),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            onPressed: () => showModalBottomSheet(
                              context: context,
                              useRootNavigator: true,
                              isScrollControlled: true,
                              useSafeArea: true,
                              builder: (_) => const WalletFormSheet(),
                            ),
                            icon: const Icon(LucideIcons.plus, size: 18),
                            label: const Text('Add Wallet'),
                          ),
                        ],
                      ),
                    ],
                  ),
              ),
              const SizedBox(height: 16),
              if (wallets.isEmpty)
                EmptyStateCard(
                  icon: LucideIcons.wallet,
                  title: 'No active wallets',
                  subtitle:
                      'Add Hand Cash, a Bank Account, or any custom wallet to start tracking.',
                  action: FilledButton(
                    onPressed: () => showModalBottomSheet(
                      context: context,
                      useRootNavigator: true,
                      isScrollControlled: true,
                      useSafeArea: true,
                      builder: (_) => const WalletFormSheet(),
                    ),
                    child: const Text('Create Wallet'),
                  ),
                )
              else
                ...wallets.map((w) {
                  final type = WalletType.fromDb(w.type);
                  final isNegative = w.currentBalance < 0;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => context.push('/wallets/${w.id}'),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 22,
                                backgroundColor:
                                    Color(w.colorHex).withValues(alpha: 0.16),
                                child: Icon(
                                  IconCatalog.byName(w.iconName),
                                  color: Color(w.colorHex),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            w.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                        ),
                                        if (isNegative) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: colors.warning
                                                  .withValues(alpha: 0.18),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              'Overdrawn',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: colors.warning,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      w.note != null && w.note!.isNotEmpty
                                          ? '${type.label} • ${w.note}'
                                          : type.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(color: colors.mutedText),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  MoneyText(
                                    w.currentBalance,
                                    color: isNegative ? colors.warning : null,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 2),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    icon: Icon(
                                      LucideIcons.ellipsis,
                                      size: 20,
                                      color: colors.mutedText,
                                    ),
                                    onPressed: () async {
                                      final pick =
                                          await showAppOptionPickerSheet<String>(
                                        context,
                                        title: w.name,
                                        selectedValue: '',
                                        options: [
                                          AppPickerOption(
                                            value: 'income',
                                            label: 'Add Income',
                                            icon: LucideIcons.circlePlus,
                                            accentColor: colors.income,
                                          ),
                                          const AppPickerOption(
                                            value: 'edit',
                                            label: 'Edit Wallet',
                                            icon: LucideIcons.pencil,
                                          ),
                                          AppPickerOption(
                                            value: 'delete',
                                            label: 'Delete / Hide',
                                            icon: LucideIcons.trash2,
                                            accentColor: colors.expense,
                                          ),
                                        ],
                                      );
                                      if (!context.mounted || pick == null) return;
                                      final action = pick.value;
                                      if (action == 'income') {
                                        await showQuickAddSheet(
                                          context,
                                          initialMode: QuickAddMode.income,
                                          initialWalletId: w.id,
                                        );
                                      } else if (action == 'edit') {
                                        await showModalBottomSheet(
                                          context: context,
                                          useRootNavigator: true,
                                          isScrollControlled: true,
                                          useSafeArea: true,
                                          builder: (_) =>
                                              WalletFormSheet(existing: w),
                                        );
                                      } else if (action == 'delete') {
                                        await showDeleteWalletFlow(
                                          context: context,
                                          ref: ref,
                                          wallet: w,
                                        );
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}
