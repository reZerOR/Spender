import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/currencies.dart';
import '../../core/constants/icon_catalog.dart';
import '../../core/database/daos/ledger_dao.dart';
import '../../core/database/tables/enums.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/money_formatter.dart';
import '../engagement/v2_engagement_service.dart';

class _StarterDraft {
  _StarterDraft({
    required this.name,
    required this.type,
    required this.colorHex,
    required this.iconName,
    String initialText = '0',
  }) : controller = TextEditingController(text: initialText);

  final String name;
  final WalletType type;
  final int colorHex;
  final String iconName;
  bool enabled = true;
  final TextEditingController controller;
}

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  CurrencyOption _selectedCurrency = kCurrencyOptions.first;
  CheckInMoment _checkInMoment = CheckInMoment.evening;
  bool _saving = false;

  final List<_StarterDraft> _starters = [
    _StarterDraft(
      name: 'Hand Cash',
      type: WalletType.cash,
      colorHex: 0xFFCC785C,
      iconName: 'cash',
    ),
    _StarterDraft(
      name: 'Bank Account',
      type: WalletType.bank,
      colorHex: 0xFF3E9454,
      iconName: 'bank',
    ),
  ];

  final _customNameCtrl = TextEditingController();
  final _customBalCtrl = TextEditingController(text: '0');

  @override
  void dispose() {
    for (final s in _starters) {
      s.controller.dispose();
    }
    _customNameCtrl.dispose();
    _customBalCtrl.dispose();
    super.dispose();
  }

  Future<void> _addCustomStarter() async {
    final name = _customNameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() {
      _starters.add(
        _StarterDraft(
          name: name,
          type: WalletType.mobileWallet,
          colorHex: 0xFF3C8D7D,
          iconName: 'mobile',
          initialText: _customBalCtrl.text.trim().isEmpty
              ? '0'
              : _customBalCtrl.text.trim(),
        ),
      );
      _customNameCtrl.clear();
      _customBalCtrl.text = '0';
    });
  }

  Future<void> _finish() async {
    final chosen = _starters.where((s) => s.enabled).toList();
    if (chosen.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enable at least one starter wallet.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final inputs = <StarterWalletInput>[];
      for (final s in chosen) {
        final parsed = MoneyFormatter.parseToMinorUnits(
              s.controller.text,
              decimalDigits: _selectedCurrency.decimalDigits,
            ) ??
            0;
        inputs.add(
          StarterWalletInput(
            name: s.name,
            type: s.type,
            initialBalance: parsed,
            colorHex: s.colorHex,
            iconName: s.iconName,
          ),
        );
      }

      await ref.read(ledgerDaoProvider).completeOnboarding(
            currencyCode: _selectedCurrency.code,
            currencySymbol: _selectedCurrency.symbol,
            decimalDigits: _selectedCurrency.decimalDigits,
            starterWallets: inputs,
          );
      await ref
          .read(v2CheckInMomentProvider.notifier)
          .setCheckInMoment(_checkInMoment);
      if (mounted) {
        context.go('/home');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.moneyColors;
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Image.asset(
                    'assets/icon/spender_mark.png',
                    width: 34,
                    height: 34,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Never wonder where your cash went',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '10 seconds a day keeps your wallets and who owes you crystal clear. 100% offline, no login.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              '1. Choose Primary Currency',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: kCurrencyOptions.map((c) {
                final selected = c.code == _selectedCurrency.code;
                return ChoiceChip(
                  showCheckmark: false,
                  label: Text('${c.symbol} ${c.code}'),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedCurrency = c),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            Text(
              '2. Starter Wallets & Current Balances',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'You can add more wallets anytime (Bank, Cash, bKash, Savings, etc.).',
              style: theme.textTheme.bodySmall?.copyWith(color: colors.mutedText),
            ),
            const SizedBox(height: 12),
            ..._starters.map(
              (s) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Checkbox(
                          value: s.enabled,
                          onChanged: (v) =>
                              setState(() => s.enabled = v ?? true),
                        ),
                        CircleAvatar(
                          backgroundColor:
                              Color(s.colorHex).withValues(alpha: 0.15),
                          child: Icon(
                            IconCatalog.byName(s.iconName),
                            color: Color(s.colorHex),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.name,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                s.type.label,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.mutedText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 115,
                          child: TextField(
                            controller: s.controller,
                            enabled: s.enabled,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                              signed: true,
                            ),
                            decoration: InputDecoration(
                              prefixText: '${_selectedCurrency.symbol} ',
                              isDense: true,
                              labelText: 'Balance',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Add another wallet (optional)',
                      style: theme.textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: _customNameCtrl,
                            decoration: const InputDecoration(
                              hintText: 'e.g. bKash / Savings',
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _customBalCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              prefixText: '${_selectedCurrency.symbol} ',
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          onPressed: _addCustomStarter,
                          icon: const Icon(LucideIcons.plus),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              '3. When do you usually check your money?',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'A gentle offline nudge at the moment cash slips through the cracks.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.mutedText,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: CheckInMoment.values.map((m) {
                return ChoiceChip(
                  showCheckmark: false,
                  label: Text(m.label),
                  selected: _checkInMoment == m,
                  onSelected: (_) => setState(() => _checkInMoment = m),
                );
              }).toList(),
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: _saving ? null : _finish,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Start My Streak'),
            ),
            ],
          ),
        ),
      ),
    );
  }
}
