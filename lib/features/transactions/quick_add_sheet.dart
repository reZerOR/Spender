import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/icon_catalog.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/daos/ledger_dao.dart';
import '../../../core/database/tables/enums.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money_formatter.dart';
import '../../../core/widgets/keyboard_spacer.dart';
import '../../../core/widgets/money_text.dart';
import '../engagement/v2_engagement_service.dart';
import '../engagement/v2_widgets.dart';

enum QuickAddMode { expense, income, transfer, people }

Future<bool?> showQuickAddSheet(
  BuildContext context, {
  QuickAddMode initialMode = QuickAddMode.expense,
  int? initialWalletId,
  int? initialPersonId,
  TxType? initialPeopleType,
  int? initialAmountMinor,
  String? initialNote,
  TxWithDetails? existingTx,
}) async {
  V2RewardInsight? rewardToShow;
  final result = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => QuickAddSheet(
      initialMode: initialMode,
      initialWalletId: initialWalletId,
      initialPersonId: initialPersonId,
      initialPeopleType: initialPeopleType,
      initialAmountMinor: initialAmountMinor,
      initialNote: initialNote,
      existingTx: existingTx,
      onV2Reward: (r) => rewardToShow = r,
    ),
  );
  if (result == true && rewardToShow != null && context.mounted) {
    showV2RewardBanner(
      context,
      rewardToShow!,
      onLogAnother: () => showQuickAddSheet(context, initialMode: initialMode),
    );
  }
  return result;
}

class QuickAddSheet extends ConsumerStatefulWidget {
  const QuickAddSheet({
    super.key,
    this.initialMode = QuickAddMode.expense,
    this.initialWalletId,
    this.initialPersonId,
    this.initialPeopleType,
    this.initialAmountMinor,
    this.initialNote,
    this.existingTx,
    this.onV2Reward,
  });

  final QuickAddMode initialMode;
  final int? initialWalletId;
  final int? initialPersonId;
  final TxType? initialPeopleType;
  final int? initialAmountMinor;
  final String? initialNote;
  final TxWithDetails? existingTx;
  final void Function(V2RewardInsight reward)? onV2Reward;

  @override
  ConsumerState<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends ConsumerState<QuickAddSheet> {
  late QuickAddMode _mode;
  late TxType _peopleType;
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  int? _walletId;
  int? _toWalletId;
  int? _categoryId;
  int? _personId;
  bool _skipWallet = false;
  DateTime _occurredAt = DateTime.now();
  DateTime? _dueDate;
  final Set<int> _selectedTagIds = {};
  bool _saving = false;

  bool get _isEditing => widget.existingTx != null;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsStreamProvider).value;
    final decimals = settings?.decimalDigits ?? 2;
    final existing = widget.existingTx;

    if (existing != null) {
      final tx = existing.transaction;
      final t = existing.txType;
      if (t == TxType.income) {
        _mode = QuickAddMode.income;
      } else if (t == TxType.transfer) {
        _mode = QuickAddMode.transfer;
      } else if (t.isPeopleType) {
        _mode = QuickAddMode.people;
      } else {
        _mode = QuickAddMode.expense;
      }
      _peopleType = t.isPeopleType ? t : TxType.lend;
      _amountCtrl.text = MoneyFormatter.toEditableString(
        tx.amount,
        decimalDigits: decimals,
      );
      _noteCtrl.text = tx.note ?? '';
      _walletId = tx.walletId;
      _toWalletId = tx.toWalletId;
      _categoryId = tx.categoryId;
      _personId = tx.personId;
      _skipWallet = tx.skipWallet;
      _occurredAt = tx.occurredAt;
      _dueDate = tx.dueDate;
      _selectedTagIds.addAll(existing.tags.map((e) => e.id));
    } else {
      _mode = widget.initialMode;
      _peopleType = widget.initialPeopleType ?? TxType.lend;
      _walletId = widget.initialWalletId;
      _personId = widget.initialPersonId;
      if (widget.initialNote != null && widget.initialNote!.isNotEmpty) {
        _noteCtrl.text = widget.initialNote!;
      }
      final snap = ref.read(v2HabitSnapshotProvider);
      _walletId ??= snap.lastWalletId;
      if (_mode == QuickAddMode.expense) {
        _categoryId ??= snap.lastExpenseCategoryId;
      } else if (_mode == QuickAddMode.income) {
        _categoryId ??= snap.lastIncomeCategoryId;
      }
      if (widget.initialAmountMinor != null && widget.initialAmountMinor! > 0) {
        _amountCtrl.text = MoneyFormatter.toEditableString(
          widget.initialAmountMinor!,
          decimalDigits: decimals,
        );
      }
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  TxType get _effectiveTxType {
    if (_isEditing && widget.existingTx!.txType == TxType.adjustment) {
      return TxType.adjustment;
    }
    switch (_mode) {
      case QuickAddMode.expense:
        return TxType.expense;
      case QuickAddMode.income:
        return TxType.income;
      case QuickAddMode.transfer:
        return TxType.transfer;
      case QuickAddMode.people:
        return _peopleType;
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      _occurredAt = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _occurredAt.hour,
        _occurredAt.minute,
      );
    });
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _createInlineCategory(CategoryKind kind) async {
    final ctrl = TextEditingController();
    final createdName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('New ${kind.label} Category'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Category name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (createdName != null && createdName.isNotEmpty) {
      final id = await ref.read(ledgerDaoProvider).createCategory(
            name: createdName,
            kind: kind,
            colorHex: kind == CategoryKind.expense ? 0xFFCC785C : 0xFF3E9454,
            iconName: 'other',
          );
      if (mounted) setState(() => _categoryId = id);
    }
  }

  Future<void> _createInlinePerson() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Person'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (saved == true && nameCtrl.text.trim().isNotEmpty) {
      final id = await ref.read(ledgerDaoProvider).createPerson(
            name: nameCtrl.text,
            phone: phoneCtrl.text,
          );
      if (mounted) setState(() => _personId = id);
    }
  }

  Future<void> _save(
    List<Wallet> wallets,
    List<Category> expenseCats,
    List<Category> incomeCats,
    List<Person> people,
  ) async {
    final settings = ref.read(settingsStreamProvider).value;
    final decimals = settings?.decimalDigits ?? 2;
    final amount = MoneyFormatter.parseToMinorUnits(
      _amountCtrl.text,
      decimalDigits: decimals,
    );

    if (amount == null || amount <= 0) {
      _showError('Enter a valid amount greater than 0.');
      return;
    }

    final type = _effectiveTxType;
    final resolvedWalletId =
        _walletId ?? (wallets.isNotEmpty ? wallets.first.id : null);

    int? resolvedToWalletId = _toWalletId;
    if (type == TxType.transfer && resolvedToWalletId == null) {
      final other = wallets.where((w) => w.id != resolvedWalletId).toList();
      if (other.isNotEmpty) resolvedToWalletId = other.first.id;
    }

    int? resolvedCategoryId = _categoryId;
    if (type == TxType.expense && resolvedCategoryId == null && expenseCats.isNotEmpty) {
      resolvedCategoryId = expenseCats.first.id;
    } else if (type == TxType.income && resolvedCategoryId == null && incomeCats.isNotEmpty) {
      resolvedCategoryId = incomeCats.first.id;
    }

    final input = TxInput(
      type: type,
      amount: amount,
      occurredAt: _occurredAt,
      walletId: resolvedWalletId,
      toWalletId: resolvedToWalletId,
      categoryId: resolvedCategoryId,
      personId: _personId,
      skipWallet: _skipWallet,
      adjustmentSign: _isEditing ? widget.existingTx!.transaction.adjustmentSign : null,
      dueDate: _dueDate,
      note: _noteCtrl.text,
      tagIds: _selectedTagIds.toList(),
    );

    setState(() => _saving = true);
    try {
      final ledger = ref.read(ledgerDaoProvider);
      if (_isEditing) {
        await ledger.updateTransaction(widget.existingTx!.transaction.id, input);
      } else {
        await ledger.createTransaction(input);
        if (widget.onV2Reward != null) {
          final snap = ref.read(v2HabitSnapshotProvider);
          final allTxs =
              ref.read(allTransactionsForHabitProvider).value ??
              const <TxWithDetails>[];
          widget.onV2Reward!(
            V2RewardGenerator.buildAfterSave(
              savedType: type,
              savedAmount: amount,
              settings: settings,
              snapshot: snap,
              allTxs: allTxs,
              people: people,
            ),
          );
        }
      }

      if ((type == TxType.lend || type == TxType.borrow) &&
          _dueDate != null &&
          _personId != null) {
        final person = people.where((p) => p.id == _personId).firstOrNull;
        if (person != null) {
          await NotificationService.instance.scheduleDueReminder(
            personId: person.id,
            personName: person.name,
            dueDate: _dueDate!,
            amountText: formatCurrencyRaw(amount, settings),
            isReceivable: type == TxType.lend,
          );
        }
      }

      if (mounted) Navigator.of(context).pop(true);
    } on ArgumentError catch (e) {
      _showError(e.message.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteExisting() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Transaction?'),
        content: const Text(
          'This will reverse its balance impact on the affected wallet and person ledger.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref
          .read(ledgerDaoProvider)
          .deleteTransaction(widget.existingTx!.transaction.id);
      if (mounted) Navigator.of(context).pop(true);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsStreamProvider).value;
    final symbol = settings?.currencySymbol ?? '৳';
    final decimals = settings?.decimalDigits ?? 2;
    final colors = context.moneyColors;

    final wallets = ref.watch(activeWalletsProvider).value ?? const <Wallet>[];
    final expCats =
        ref.watch(expenseCategoriesProvider).value ?? const <Category>[];
    final incCats =
        ref.watch(incomeCategoriesProvider).value ?? const <Category>[];
    final people = ref.watch(peopleStreamProvider).value ?? const <Person>[];
    final tags = ref.watch(tagsStreamProvider).value ?? const <Tag>[];

    final effectiveWalletId =
        _walletId ?? (wallets.isNotEmpty ? wallets.first.id : null);
    final selectedWallet =
        wallets.where((w) => w.id == effectiveWalletId).firstOrNull;

    final currentCats =
        _mode == QuickAddMode.income ? incCats : expCats;
    final effectiveCatId = currentCats.any((c) => c.id == _categoryId)
        ? _categoryId
        : (currentCats.isNotEmpty ? currentCats.first.id : null);

    final willDeductWallet = _mode == QuickAddMode.expense ||
        _mode == QuickAddMode.transfer ||
        (_mode == QuickAddMode.people &&
            ((_peopleType == TxType.lend && !_skipWallet) ||
                _peopleType == TxType.repayOut));

    final isAdjustmentEdit =
        _isEditing && widget.existingTx!.txType == TxType.adjustment;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.92;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: RepaintBoundary(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: colors.hairline,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _isEditing ? 'Edit Transaction' : 'Quick Add',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (_isEditing)
                        IconButton(
                          onPressed: _deleteExisting,
                          icon: Icon(LucideIcons.trash2, color: colors.expense),
                          tooltip: 'Delete Transaction',
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [

            // People Sub-mode & Person Picker
            if (_mode == QuickAddMode.people) ...[
              Text(
                'Action',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  TxType.lend,
                  TxType.borrow,
                  TxType.repayIn,
                  TxType.repayOut,
                ].map((pt) {
                  return ChoiceChip(
                    showCheckmark: false,
                    label: Text(pt.label),
                    selected: _peopleType == pt,
                    onSelected: (_) => setState(() {
                      _peopleType = pt;
                      if (pt == TxType.repayIn || pt == TxType.repayOut) {
                        _skipWallet = false;
                      }
                    }),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Person', style: Theme.of(context).textTheme.labelLarge),
                  TextButton.icon(
                    onPressed: _createInlinePerson,
                    icon: const Icon(LucideIcons.userPlus, size: 16),
                    label: const Text('New Person'),
                  ),
                ],
              ),
              if (people.isEmpty)
                OutlinedButton.icon(
                  onPressed: _createInlinePerson,
                  icon: const Icon(LucideIcons.plus),
                  label: const Text('Add your first person'),
                )
              else
                DropdownButtonFormField<int>(
                  initialValue: people.any((p) => p.id == _personId)
                      ? _personId
                      : null,
                  hint: const Text('Select person'),
                  items: people
                      .map(
                        (p) => DropdownMenuItem(
                          value: p.id,
                          child: Text(p.name),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _personId = v),
                ),
              if (_peopleType == TxType.lend || _peopleType == TxType.borrow) ...[
                const SizedBox(height: 8),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: _skipWallet,
                  onChanged: (v) => setState(() => _skipWallet = v),
                  title: const Text('Pre-existing debt (skip wallet)'),
                  subtitle: const Text(
                    'Turn on if this debt existed before using the app.',
                  ),
                ),
              ],
            ],

            // Wallet Selector
            if (!(_mode == QuickAddMode.people && _skipWallet)) ...[
              const SizedBox(height: 10),
              Text(
                _mode == QuickAddMode.transfer ? 'From Wallet' : 'Wallet',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              if (wallets.isEmpty)
                const Text('No active wallets found. Create a wallet first.')
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: wallets.map((w) {
                    final selected = w.id == effectiveWalletId;
                    return ChoiceChip(
                      showCheckmark: false,
                      avatar: Icon(
                        IconCatalog.byName(w.iconName),
                        size: 16,
                        color: Color(w.colorHex),
                      ),
                      label: Text(
                        '${w.name} (${formatCurrencyRaw(w.currentBalance, settings)})',
                      ),
                      selected: selected,
                      onSelected: (_) => setState(() => _walletId = w.id),
                    );
                  }).toList(),
                ),
            ],

            // Destination Wallet for Transfers
            if (_mode == QuickAddMode.transfer) ...[
              const SizedBox(height: 14),
              Text(
                'To Wallet',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Builder(
                builder: (context) {
                  final destOptions =
                      wallets.where((w) => w.id != effectiveWalletId).toList();
                  final effectiveToId = destOptions.any((w) => w.id == _toWalletId)
                      ? _toWalletId
                      : (destOptions.isNotEmpty ? destOptions.first.id : null);
                  if (destOptions.isEmpty) {
                    return const Text('Create a second wallet to transfer between wallets.');
                  }
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: destOptions.map((w) {
                      return ChoiceChip(
                        showCheckmark: false,
                        avatar: Icon(
                          IconCatalog.byName(w.iconName),
                          size: 16,
                          color: Color(w.colorHex),
                        ),
                        label: Text(w.name),
                        selected: w.id == effectiveToId,
                        onSelected: (_) => setState(() => _toWalletId = w.id),
                      );
                    }).toList(),
                  );
                },
              ),
            ],

            // Category Selector (Expense / Income)
            if (!isAdjustmentEdit &&
                (_mode == QuickAddMode.expense ||
                    _mode == QuickAddMode.income)) ...[
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Category',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  TextButton.icon(
                    onPressed: () => _createInlineCategory(
                      _mode == QuickAddMode.income
                          ? CategoryKind.income
                          : CategoryKind.expense,
                    ),
                    icon: const Icon(LucideIcons.plus, size: 16),
                    label: const Text('New Category'),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: currentCats.map((c) {
                  return ChoiceChip(
                    showCheckmark: false,
                    avatar: Icon(
                      IconCatalog.byName(c.iconName),
                      size: 16,
                      color: Color(c.colorHex),
                    ),
                    label: Text(c.name),
                    selected: c.id == effectiveCatId,
                    onSelected: (_) => setState(() => _categoryId = c.id),
                  );
                }).toList(),
              ),
            ],

            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  avatar: const Icon(LucideIcons.calendar, size: 16),
                  label: Text(DateFormat('dd MMM yyyy').format(_occurredAt)),
                  onPressed: _pickDate,
                ),
                if (_mode == QuickAddMode.people &&
                    (_peopleType == TxType.lend ||
                        _peopleType == TxType.borrow))
                  ActionChip(
                    avatar: const Icon(LucideIcons.calendarCheck, size: 16),
                    label: Text(
                      _dueDate == null
                          ? 'Set Due Date (optional)'
                          : 'Due: ${DateFormat('dd MMM').format(_dueDate!)}',
                    ),
                    onPressed: _pickDueDate,
                  ),
                if (_dueDate != null)
                  ActionChip(
                    label: const Text('Clear Due Date'),
                    onPressed: () => setState(() => _dueDate = null),
                  ),
              ],
            ),

            if (tags.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Tags', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: tags.map((t) {
                  final selected = _selectedTagIds.contains(t.id);
                  return FilterChip(
                    label: Text('#${t.name}'),
                    selected: selected,
                    onSelected: (v) {
                      setState(() {
                        if (v) {
                          _selectedTagIds.add(t.id);
                        } else {
                          _selectedTagIds.remove(t.id);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            ],

            const SizedBox(height: 12),
            TextField(
              controller: _noteCtrl,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                hintText: 'Lunch, rickshaw, monthly rent, etc.',
              ),
            ),
                  ],
                ),
              ),
            ),

            // Pinned Bottom Thumb-Zone Dock: Mode Tabs + Amount + Save
            Container(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
              decoration: BoxDecoration(
                color: colors.softSurface,
                border: Border(top: BorderSide(color: colors.hairline)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!isAdjustmentEdit) ...[
                    SegmentedButton<QuickAddMode>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: QuickAddMode.expense,
                          label: Text('Expense'),
                        ),
                        ButtonSegment(
                          value: QuickAddMode.income,
                          label: Text('Income'),
                        ),
                        ButtonSegment(
                          value: QuickAddMode.transfer,
                          label: Text('Transfer'),
                        ),
                        ButtonSegment(
                          value: QuickAddMode.people,
                          label: Text('People'),
                        ),
                      ],
                      selected: {_mode},
                      onSelectionChanged: (val) {
                        setState(() {
                          _mode = val.first;
                          _categoryId = null;
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (!_isEditing) ...[
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: ((settings?.currencyCode == 'USD' ||
                                    settings?.currencyCode == 'EUR' ||
                                    settings?.currencyCode == 'GBP')
                                ? const [10, 20, 50, 100]
                                : const [50, 100, 500, 1000])
                            .map((inc) {
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text('+$symbol$inc'),
                                  onPressed: () {
                                    final current =
                                        MoneyFormatter.parseToMinorUnits(
                                          _amountCtrl.text,
                                          decimalDigits: decimals,
                                        ) ??
                                        0;
                                    final factor = decimals == 0 ? 1 : 100;
                                    final next = current + (inc * factor);
                                    _amountCtrl.text =
                                        MoneyFormatter.toEditableString(
                                          next,
                                          decimalDigits: decimals,
                                        );
                                  },
                                ),
                              );
                            })
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _amountCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                          decoration: InputDecoration(
                            prefixText: '$symbol ',
                            labelText: 'Amount',
                            hintText: decimals == 0 ? '0' : '0.00',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton(
                        onPressed: _saving
                            ? null
                            : () => _save(wallets, expCats, incCats, people),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 22,
                            vertical: 16,
                          ),
                        ),
                        child: Text(_isEditing ? 'Update' : 'Save'),
                      ),
                    ],
                  ),
                  if (willDeductWallet && selectedWallet != null)
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _amountCtrl,
                      builder: (context, value, _) {
                        final parsed = MoneyFormatter.parseToMinorUnits(
                              value.text,
                              decimalDigits: decimals,
                            ) ??
                            0;
                        if (parsed <= 0 ||
                            (selectedWallet.currentBalance - parsed) >= 0) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: colors.warning.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Warning: "${selectedWallet.name}" will become ${formatCurrencyRaw(selectedWallet.currentBalance - parsed, settings)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: colors.warning,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  const KeyboardBottomSpacer(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
