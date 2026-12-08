import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/currencies.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/notification_service.dart';
import '../../core/theme/app_theme.dart';
import '../engagement/v2_engagement_service.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _pickCurrency(
    BuildContext context,
    WidgetRef ref,
    String currentCode,
  ) async {
    final chosen = await showDialog<CurrencyOption>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Select Primary Currency'),
        children: kCurrencyOptions.map((c) {
          return SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, c),
            child: Row(
              children: [
                SizedBox(
                  width: 34,
                  child: Text(
                    c.symbol,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Expanded(child: Text('${c.code} — ${c.name}')),
                if (c.code == currentCode)
                  const Icon(LucideIcons.check, color: AppColors.primary),
              ],
            ),
          );
        }).toList(),
      ),
    );
    if (chosen != null) {
      await ref.read(ledgerDaoProvider).updateSettings(
            currencyCode: chosen.code,
            currencySymbol: chosen.symbol,
            decimalDigits: chosen.decimalDigits,
          );
    }
  }

  Future<void> _pickTheme(
    BuildContext context,
    WidgetRef ref,
    String currentMode,
  ) async {
    final chosen = await showModalBottomSheet<AppThemePreset>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Choose Theme',
              style: Theme.of(ctx)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: AppThemePreset.values.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final preset = AppThemePreset.values[i];
                  final selected = preset.dbKey == currentMode;
                  return Card(
                    child: ListTile(
                      onTap: () => Navigator.pop(ctx, preset),
                      leading: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: preset.bgPreview,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: preset.accentPreview,
                            width: 3,
                          ),
                        ),
                      ),
                      title: Text(
                        preset.label,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        preset.description,
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: selected
                          ? Icon(
                              LucideIcons.circleCheck,
                              color: Theme.of(ctx).colorScheme.primary,
                            )
                          : null,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (chosen != null) {
      await ref.read(ledgerDaoProvider).updateSettings(themeMode: chosen.dbKey);
    }
  }

  Future<String?> _promptPin(BuildContext context, String title) async {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          obscureText: true,
          maxLength: 6,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: '4–6 digit PIN',
            counterText: '',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final pin = ctrl.text.trim();
              if (pin.length < 4) return;
              Navigator.pop(ctx, pin);
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleAppLock(
    BuildContext context,
    WidgetRef ref,
    bool enable,
  ) async {
    final lockSvc = ref.read(appLockServiceProvider);
    final ledger = ref.read(ledgerDaoProvider);

    if (enable) {
      final pin1 = await _promptPin(context, 'Set App Lock PIN');
      if (pin1 == null || !context.mounted) return;
      final pin2 = await _promptPin(context, 'Confirm PIN');
      if (pin2 == null || !context.mounted) return;
      if (pin1 != pin2) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PINs did not match.')),
        );
        return;
      }
      await lockSvc.setPin(pin1);
      final canBio = await lockSvc.canUseBiometrics();
      await ledger.updateSettings(
        appLockEnabled: true,
        biometricEnabled: canBio,
      );
    } else {
      await lockSvc.clearPin();
      await ledger.updateSettings(
        appLockEnabled: false,
        biometricEnabled: false,
      );
    }
  }

  Future<void> _pickCheckInMoment(
    BuildContext context,
    WidgetRef ref,
    CheckInMoment current,
  ) async {
    final chosen = await showDialog<CheckInMoment>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Daily Check-in Moment'),
        children: CheckInMoment.values.map((m) {
          return SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, m),
            child: Row(
              children: [
                Expanded(child: Text(m.label)),
                if (m == current)
                  const Icon(LucideIcons.check, color: AppColors.primary),
              ],
            ),
          );
        }).toList(),
      ),
    );
    if (chosen != null) {
      await ref.read(v2CheckInMomentProvider.notifier).setCheckInMoment(chosen);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsStreamProvider).value;
    final hiddenCount = ref.watch(hiddenWalletsProvider).value?.length ?? 0;
    final checkInMoment =
        ref.watch(v2CheckInMomentProvider).value ?? CheckInMoment.evening;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(LucideIcons.arrowLeftRight),
                  title: const Text('Primary Currency'),
                  subtitle: Text(
                    '${settings?.currencySymbol ?? '৳'} ${settings?.currencyCode ?? 'BDT'}',
                  ),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => _pickCurrency(
                    context,
                    ref,
                    settings?.currencyCode ?? 'BDT',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(LucideIcons.palette),
                  title: const Text('Theme'),
                  subtitle: Text(AppThemePreset.fromDb(settings?.themeMode).label),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => _pickTheme(
                    context,
                    ref,
                    settings?.themeMode ?? 'system',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(LucideIcons.bellRing),
                  title: const Text('Daily Check-in Reminder'),
                  subtitle: Text(checkInMoment.label),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => _pickCheckInMoment(context, ref, checkInMoment),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(LucideIcons.send),
                  title: const Text('Send Test Notification'),
                  subtitle: const Text(
                    'Verify Android permissions & check your phone shade',
                  ),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () async {
                    final ok = await NotificationService.instance
                        .showTestNotification();
                    final status =
                        await NotificationService.instance.getStatus();
                    if (!context.mounted) return;
                    final msg = ok
                        ? 'Test notification sent (${status.pendingCount} scheduled${status.exactAlarmsEnabled ? ', exact alarms on' : ''}).'
                        : 'Notifications are blocked or unavailable. Allow notifications for Spendar in phone Settings.';
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(msg)),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(LucideIcons.gauge),
                  title: const Text('Monthly Budgets'),
                  subtitle: const Text('Category caps & daily Safe-to-Spend'),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => context.push('/budgets'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(LucideIcons.repeat),
                  title: const Text('Recurring Bills & Salary'),
                  subtitle: const Text('Scheduled rent, bills & 1-tap pay'),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => context.push('/recurring'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(LucideIcons.piggyBank),
                  title: const Text('Savings Goals'),
                  subtitle: const Text('Track target pots & milestones'),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => context.push('/goals'),
                ),
                const Divider(height: 1),
                SwitchListTile.adaptive(
                  secondary: const Icon(LucideIcons.sparkles),
                  title: const Text('Weekly Mystery Audit'),
                  subtitle: const Text('Show Sunday spending pattern insights'),
                  value: settings?.weeklyDigestEnabled ?? true,
                  onChanged: (v) => ref
                      .read(ledgerDaoProvider)
                      .updateSettings(weeklyDigestEnabled: v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(LucideIcons.layoutGrid),
                  title: const Text('Categories'),
                  subtitle: const Text('Customize Expense & Income categories'),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => context.push('/settings/categories'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(LucideIcons.tag),
                  title: const Text('Tags'),
                  subtitle: const Text('Manage #tags for transactions'),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => context.push('/settings/tags'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(LucideIcons.eyeOff),
                  title: const Text('Hidden Wallets'),
                  subtitle: Text('$hiddenCount hidden'),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => context.push('/settings/hidden-wallets'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(LucideIcons.cloudUpload),
                  title: const Text('Backup, Restore & CSV Export'),
                  subtitle: const Text('Local JSON snapshots & spreadsheets'),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => context.push('/settings/backup'),
                ),
                const Divider(height: 1),
                SwitchListTile.adaptive(
                  secondary: const Icon(LucideIcons.lock),
                  title: const Text('App Lock (PIN / Biometric)'),
                  subtitle: const Text('Require PIN or fingerprint on resume'),
                  value: settings?.appLockEnabled ?? false,
                  onChanged: (v) => _toggleAppLock(context, ref, v),
                ),
                if (settings?.appLockEnabled == true) ...[
                  const Divider(height: 1),
                  SwitchListTile.adaptive(
                    secondary: const Icon(LucideIcons.fingerprintPattern),
                    title: const Text('Use Fingerprint / Face Unlock'),
                    value: settings?.biometricEnabled ?? false,
                    onChanged: (v) => ref
                        .read(ledgerDaoProvider)
                        .updateSettings(biometricEnabled: v),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: ListTile(
              leading: const Icon(LucideIcons.wrench),
              title: const Text('Recalculate All Balances'),
              subtitle: const Text(
                'Verify wallet and person totals from full transaction history',
              ),
              onTap: () async {
                await ref.read(ledgerDaoProvider).recalculateAllBalances();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('All wallet and people balances verified.'),
                    ),
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
