import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/icon_catalog.dart';
import '../../core/database/app_database.dart';
import '../../core/database/tables/enums.dart';
import '../../core/providers/app_providers.dart';
import '../../core/utils/money_formatter.dart';
import '../../core/widgets/keyboard_spacer.dart';

class WalletFormSheet extends ConsumerStatefulWidget {
  const WalletFormSheet({super.key, this.existing});

  final Wallet? existing;

  @override
  ConsumerState<WalletFormSheet> createState() => _WalletFormSheetState();
}

class _WalletFormSheetState extends ConsumerState<WalletFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _balanceCtrl;
  late final TextEditingController _noteCtrl;
  late WalletType _type;
  late int _colorHex;
  late String _iconName;
  bool _saving = false;

  static const _walletIcons = [
    'cash',
    'bank',
    'mobile',
    'card',
    'savings',
    'wallet',
    'vault',
  ];

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsStreamProvider).value;
    final decimals = settings?.decimalDigits ?? 2;
    final w = widget.existing;
    _nameCtrl = TextEditingController(text: w?.name ?? '');
    _balanceCtrl = TextEditingController(
      text: w != null
          ? MoneyFormatter.toEditableString(
              w.initialBalance,
              decimalDigits: decimals,
            )
          : '0',
    );
    _noteCtrl = TextEditingController(text: w?.note ?? '');
    _type = w != null ? WalletType.fromDb(w.type) : WalletType.cash;
    _colorHex = w?.colorHex ?? IconCatalog.colorPalette.first;
    _iconName = w?.iconName ?? _type.defaultIcon;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _balanceCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final settings = ref.read(settingsStreamProvider).value;
    final decimals = settings?.decimalDigits ?? 2;
    final initialBal = MoneyFormatter.parseToMinorUnits(
      _balanceCtrl.text,
      decimalDigits: decimals,
    );
    if (initialBal == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid opening balance.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final ledger = ref.read(ledgerDaoProvider);
      if (widget.existing == null) {
        await ledger.createWallet(
          name: _nameCtrl.text,
          type: _type,
          initialBalance: initialBal,
          colorHex: _colorHex,
          iconName: _iconName,
          note: _noteCtrl.text,
        );
      } else {
        await ledger.updateWallet(
          id: widget.existing!.id,
          name: _nameCtrl.text,
          type: _type,
          initialBalance: initialBal,
          colorHex: _colorHex,
          iconName: _iconName,
          note: _noteCtrl.text,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsStreamProvider).value;
    final symbol = settings?.currencySymbol ?? '৳';
    final isEdit = widget.existing != null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isEdit ? 'Edit Wallet' : 'Add New Wallet',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Wallet Name',
                  hintText: 'e.g. Hand Cash, DBBL Bank, bKash',
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 14),
              Text('Wallet Type', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: WalletType.values.map((t) {
                  final selected = _type == t;
                  final primary = Theme.of(context).colorScheme.primary;
                  final colors = Theme.of(context).colorScheme;
                  return Material(
                    color: selected
                        ? primary.withValues(alpha: 0.14)
                        : colors.surfaceContainerHighest.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        setState(() {
                          _type = t;
                          if (!isEdit) _iconName = t.defaultIcon;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected ? primary : colors.outline,
                            width: 1.3,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              IconCatalog.byName(t.defaultIcon),
                              size: 16,
                              color: selected ? primary : colors.onSurfaceVariant,
                            ),
                            const SizedBox(width: 7),
                            Text(
                              t.label,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: selected ? primary : colors.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _balanceCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                decoration: InputDecoration(
                  labelText: isEdit ? 'Opening Balance' : 'Current Balance',
                  prefixText: '$symbol ',
                  helperText: isEdit
                      ? 'Changing opening balance shifts current balance by the same difference.'
                      : null,
                ),
              ),
              const SizedBox(height: 14),
              Text('Icon', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                children: _walletIcons.map((name) {
                  final selected = _iconName == name;
                  return InkWell(
                    onTap: () => setState(() => _iconName = name),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: selected
                            ? Color(_colorHex).withValues(alpha: 0.2)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected
                              ? Color(_colorHex)
                              : Theme.of(context).colorScheme.outline,
                        ),
                      ),
                      child: Icon(
                        IconCatalog.byName(name),
                        color: selected ? Color(_colorHex) : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Text('Color', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: IconCatalog.colorPalette.map((hex) {
                  final selected = _colorHex == hex;
                  return InkWell(
                    onTap: () => setState(() => _colorHex = hex),
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Color(hex),
                        shape: BoxShape.circle,
                        border: selected
                            ? Border.all(
                                color: Theme.of(context).colorScheme.onSurface,
                                width: 2.5,
                              )
                            : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  hintText: 'e.g. Account ending 4021',
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(isEdit ? 'Save Changes' : 'Create Wallet'),
              ),
              const KeyboardBottomSpacer(),
            ],
          ),
        ),
      ),
    );
  }
}
