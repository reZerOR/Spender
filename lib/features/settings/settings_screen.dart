import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/currencies.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/notification_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/money_text.dart';
import '../engagement/v2_engagement_service.dart';
import '../transactions/trash_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _pickCurrency(
    BuildContext context,
    WidgetRef ref,
    String currentCode,
    AppStrings str,
  ) async {
    final chosen = await showDialog<CurrencyOption>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(str.isBn ? 'প্রধান মুদ্রা নির্বাচন করুন' : 'Select Primary Currency'),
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

  Future<void> _pickLanguage(
    BuildContext context,
    WidgetRef ref,
    String currentLang,
    AppStrings str,
  ) async {
    final chosen = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(str.language),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'en'),
            child: Row(
              children: [
                const Expanded(child: Text('English')),
                if (currentLang == 'en')
                  const Icon(LucideIcons.check, color: AppColors.primary),
              ],
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'bn'),
            child: Row(
              children: [
                const Expanded(child: Text('বাংলা (Bangla)')),
                if (currentLang == 'bn')
                  const Icon(LucideIcons.check, color: AppColors.primary),
              ],
            ),
          ),
        ],
      ),
    );
    if (chosen != null) {
      await ref.read(ledgerDaoProvider).updateSettings(
            languageCode: chosen,
            banglaDigits: chosen == 'bn',
          );
    }
  }

  Future<void> _pickTheme(
    BuildContext context,
    WidgetRef ref,
    String currentMode,
    AppStrings str,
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
              str.isBn ? 'থিম বেছে নিন' : 'Choose Theme',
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
    AppStrings str,
  ) async {
    final chosen = await showDialog<CheckInMoment>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(str.dailyCheckInReminder),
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
    final str = ref.watch(appStringsProvider);
    final trashedCount =
        ref.watch(trashedTransactionsProvider).value?.length ?? 0;
    final checkInMoment =
        ref.watch(v2CheckInMomentProvider).value ?? CheckInMoment.evening;
    final currentLang = settings?.languageCode ?? 'en';

    return Scaffold(
      appBar: AppBar(title: Text(str.settings)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(LucideIcons.arrowLeftRight),
                  title: Text(str.primaryCurrency),
                  subtitle: Text(
                    '${settings?.currencySymbol ?? '৳'} ${settings?.currencyCode ?? 'BDT'}',
                  ),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => _pickCurrency(
                    context,
                    ref,
                    settings?.currencyCode ?? 'BDT',
                    str,
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(LucideIcons.palette),
                  title: Text(str.theme),
                  subtitle: Text(AppThemePreset.fromDb(settings?.themeMode).label),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => _pickTheme(
                    context,
                    ref,
                    settings?.themeMode ?? 'system',
                    str,
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(LucideIcons.languages),
                  title: Text(str.language),
                  subtitle: Text(
                    currentLang == 'bn' ? 'বাংলা (Bangla)' : 'English',
                  ),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => _pickLanguage(context, ref, currentLang, str),
                ),
                const Divider(height: 1),
                SwitchListTile.adaptive(
                  secondary: const Icon(LucideIcons.hash),
                  title: Text(str.banglaDigitsLabel),
                  value: settings?.banglaDigits ?? false,
                  onChanged: (v) => ref
                      .read(ledgerDaoProvider)
                      .updateSettings(banglaDigits: v),
                ),
                const Divider(height: 1),
                SwitchListTile.adaptive(
                  secondary: const Icon(LucideIcons.eyeOff),
                  title: Text(str.privacyModeLabel),
                  value: settings?.privacyMode ?? false,
                  onChanged: (v) => ref
                      .read(ledgerDaoProvider)
                      .updateSettings(privacyMode: v),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(LucideIcons.bellRing),
                  title: Text(str.dailyCheckInReminder),
                  subtitle: Text(checkInMoment.label),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () =>
                      _pickCheckInMoment(context, ref, checkInMoment, str),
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
                  title: Text(str.monthlyBudgets),
                  subtitle: Text(
                    str.isBn
                        ? 'ক্যাটাগরি সীমা ও দৈনিক সেফ-টু-স্পেন্ড'
                        : 'Category caps & daily Safe-to-Spend',
                  ),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => context.push('/budgets'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(LucideIcons.repeat),
                  title: Text(str.recurringBills),
                  subtitle: Text(
                    str.isBn
                        ? 'নিয়মিত ভাড়া, বিল ও ১-ট্যাপ পরিশোধ'
                        : 'Scheduled rent, bills & 1-tap pay',
                  ),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => context.push('/recurring'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(LucideIcons.piggyBank),
                  title: Text(str.savingsGoals),
                  subtitle: Text(
                    str.isBn
                        ? 'টার্গেট ও সঞ্চয়ের মাইলফলক'
                        : 'Track target pots & milestones',
                  ),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => context.push('/goals'),
                ),
                const Divider(height: 1),
                SwitchListTile.adaptive(
                  secondary: const Icon(LucideIcons.banknote),
                  title: Text(str.cashRealityOptIn),
                  subtitle: Text(str.cashRealitySubtitle),
                  value: settings?.cashCheckInEnabled ?? false,
                  onChanged: (v) => ref
                      .read(ledgerDaoProvider)
                      .updateSettings(cashCheckInEnabled: v),
                ),
                const Divider(height: 1),
                SwitchListTile.adaptive(
                  secondary: const Icon(LucideIcons.sparkles),
                  title: Text(str.weeklyMysteryAudit),
                  subtitle: Text(str.weeklyMysteryAuditSubtitle),
                  value: settings?.weeklyDigestEnabled ?? false,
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
                  title: Text(str.categories),
                  subtitle: Text(
                    str.isBn
                        ? 'আয় ও খরচের ক্যাটাগরি কাস্টমাইজ করুন'
                        : 'Customize Expense & Income categories',
                  ),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => context.push('/settings/categories'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(LucideIcons.tag),
                  title: Text(str.tags),
                  subtitle: Text(
                    str.isBn
                        ? 'লেনদেনের জন্য #ট্যাগ ম্যানেজ করুন'
                        : 'Manage #tags for transactions',
                  ),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => context.push('/settings/tags'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(LucideIcons.trash2),
                  title: Text(str.trash),
                  subtitle: Text(
                    formatLocalizedDigits(
                      str.isBn
                          ? '$trashedCountটি আইটেম (৩০ দিনে অটো মুছবে)'
                          : '$trashedCount items (auto-purged after 30 days)',
                      settings,
                    ),
                  ),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => context.push('/trash'),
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
                  title: Text(str.backupRestore),
                  subtitle: Text(
                    str.isBn
                        ? 'লোকাল JSON ব্যাকআপ ও CSV স্প্রেডশিট'
                        : 'Local JSON snapshots & spreadsheets',
                  ),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => context.push('/settings/backup'),
                ),
                const Divider(height: 1),
                SwitchListTile.adaptive(
                  secondary: const Icon(LucideIcons.lock),
                  title: Text(str.appLock),
                  subtitle: Text(str.appLockSubtitle),
                  value: settings?.appLockEnabled ?? false,
                  onChanged: (v) => _toggleAppLock(context, ref, v),
                ),
                if (settings?.appLockEnabled == true) ...[
                  const Divider(height: 1),
                  SwitchListTile.adaptive(
                    secondary: const Icon(LucideIcons.fingerprintPattern),
                    title: Text(
                      str.isBn
                          ? 'ফিঙ্গারপ্রিন্ট / ফেস আনলক'
                          : 'Use Fingerprint / Face Unlock',
                    ),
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
            child: ExpansionTile(
              leading: const Icon(LucideIcons.slidersHorizontal),
              title: Text(str.advanced),
              children: [
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(LucideIcons.send),
                  title: Text(str.sendTestNotification),
                  subtitle: Text(
                    str.isBn
                        ? 'অ্যান্ড্রয়েড নোটিফিকেশন পারমিশন যাচাই করুন'
                        : 'Verify Android permissions & check your phone shade',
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
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(LucideIcons.wrench),
                  title: Text(str.recalculateBalances),
                  subtitle: Text(
                    str.isBn
                        ? 'সম্পূর্ণ লেনদেন ইতিহাস থেকে সব ব্যালেন্স যাচাই করুন'
                        : 'Verify wallet and person totals from full transaction history',
                  ),
                  onTap: () async {
                    await ref.read(ledgerDaoProvider).recalculateAllBalances();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            str.isBn
                                ? 'সব ওয়ালেট ও মানুষের ব্যালেন্স যাচাই হয়েছে।'
                                : 'All wallet and people balances verified.',
                          ),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
