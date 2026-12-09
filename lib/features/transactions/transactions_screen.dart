import 'dart:async';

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
import '../../core/services/csv_export_service.dart';
import '../../core/services/pdf_statement_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/liquid_glass_surface.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/option_picker_sheet.dart';
import '../../core/widgets/slide_date_range_sheet.dart';
import 'quick_add_sheet.dart';
import 'trash_screen.dart';
import 'widgets/transaction_tile.dart';

class _TxFilterNotifier extends Notifier<TxFilter> {
  @override
  TxFilter build() => const TxFilter();

  void update(TxFilter Function(TxFilter current) fn) {
    state = fn(state);
  }

  void clear() => state = const TxFilter();
}

final txFilterProvider = NotifierProvider<_TxFilterNotifier, TxFilter>(
  _TxFilterNotifier.new,
);

final filteredTransactionsProvider =
    StreamProvider<List<TxWithDetails>>((ref) {
  final filter = ref.watch(txFilterProvider);
  return ref.watch(ledgerDaoProvider).watchTransactions(filter);
});

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  final _searchCtrl = TextEditingController();
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 200), () {
      if (!mounted) return;
      ref
          .read(txFilterProvider.notifier)
          .update((f) => f.copyWith(searchQuery: value));
    });
  }

  Future<void> _pickDateRange(TxFilter filter) async {
    final result = await showSlideDateRangeSheet(
      context,
      initialStart: filter.startDate,
      initialEnd: filter.endDate,
    );
    if (result == null) return;
    if (result.cleared) {
      ref.read(txFilterProvider.notifier).update(
            (f) => f.copyWith(startDate: () => null, endDate: () => null),
          );
      return;
    }
    if (result.start != null && result.end != null) {
      ref.read(txFilterProvider.notifier).update(
            (f) => f.copyWith(
              startDate: () => result.start,
              endDate: () => result.end,
            ),
          );
    }
  }

  IconData _txTypeIcon(TxType t) {
    switch (t) {
      case TxType.expense:
        return LucideIcons.arrowUpRight;
      case TxType.income:
        return LucideIcons.arrowDownLeft;
      case TxType.transfer:
        return LucideIcons.arrowLeftRight;
      case TxType.lend:
        return LucideIcons.arrowUp;
      case TxType.borrow:
        return LucideIcons.arrowDown;
      case TxType.repayIn:
        return LucideIcons.cornerDownLeft;
      case TxType.repayOut:
        return LucideIcons.cornerUpRight;
      case TxType.adjustment:
        return LucideIcons.slidersHorizontal;
    }
  }

  Future<void> _pickTypeFilter(TxFilter filter, SemanticMoneyColors colors) async {
    final selection = await showAppOptionPickerSheet<TxType?>(
      context,
      title: 'Filter by Type',
      selectedValue: filter.type,
      options: [
        const AppPickerOption<TxType?>(
          value: null,
          label: 'All Types',
          icon: LucideIcons.layers,
        ),
        ...TxType.values.map(
          (t) => AppPickerOption<TxType?>(
            value: t,
            label: t.label,
            icon: _txTypeIcon(t),
            accentColor: t == TxType.income || t == TxType.repayIn
                ? colors.income
                : (t == TxType.expense || t == TxType.repayOut
                    ? colors.expense
                    : (t == TxType.transfer ? colors.transfer : colors.warning)),
          ),
        ),
      ],
    );
    if (selection == null) return;
    ref.read(txFilterProvider.notifier).update(
          (f) => f.copyWith(type: () => selection.value),
        );
  }

  Future<void> _pickWalletFilter(TxFilter filter, List<Wallet> wallets) async {
    final selection = await showAppOptionPickerSheet<int?>(
      context,
      title: 'Filter by Wallet',
      selectedValue: filter.walletId,
      searchHint: 'Search wallets...',
      options: [
        const AppPickerOption<int?>(
          value: null,
          label: 'All Wallets',
          icon: LucideIcons.wallet,
        ),
        ...wallets.map(
          (w) => AppPickerOption<int?>(
            value: w.id,
            label: w.name,
            icon: IconCatalog.byName(w.iconName),
            accentColor: Color(w.colorHex),
          ),
        ),
      ],
    );
    if (selection == null) return;
    ref.read(txFilterProvider.notifier).update(
          (f) => f.copyWith(walletId: () => selection.value),
        );
  }

  Future<void> _pickCategoryFilter(
    TxFilter filter,
    List<Category> categories,
  ) async {
    final selection = await showAppOptionPickerSheet<int?>(
      context,
      title: 'Filter by Category',
      selectedValue: filter.categoryId,
      searchHint: 'Search categories...',
      options: [
        const AppPickerOption<int?>(
          value: null,
          label: 'All Categories',
          icon: LucideIcons.layoutGrid,
        ),
        ...categories.map(
          (c) => AppPickerOption<int?>(
            value: c.id,
            label: c.name,
            icon: IconCatalog.byName(c.iconName),
            accentColor: Color(c.colorHex),
          ),
        ),
      ],
    );
    if (selection == null) return;
    ref.read(txFilterProvider.notifier).update(
          (f) => f.copyWith(categoryId: () => selection.value),
        );
  }

  Future<void> _pickPersonFilter(TxFilter filter, List<Person> people) async {
    final selection = await showAppOptionPickerSheet<int?>(
      context,
      title: 'Filter by Person',
      selectedValue: filter.personId,
      searchHint: 'Search people...',
      options: [
        const AppPickerOption<int?>(
          value: null,
          label: 'All People',
          icon: LucideIcons.users,
        ),
        ...people.map(
          (p) => AppPickerOption<int?>(
            value: p.id,
            label: p.name,
            icon: LucideIcons.user,
          ),
        ),
      ],
    );
    if (selection == null) return;
    ref.read(txFilterProvider.notifier).update(
          (f) => f.copyWith(personId: () => selection.value),
        );
  }

  String _dayHeader(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(dt.year, dt.month, dt.day);
    if (d == today) return 'Today';
    if (d == today.subtract(const Duration(days: 1))) return 'Yesterday';
    return DateFormat('EEE, dd MMM yyyy').format(d);
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(txFilterProvider);
    final txsAsync = ref.watch(filteredTransactionsProvider);
    final wallets = ref.watch(allWalletsProvider).value ?? const <Wallet>[];
    final categories =
        ref.watch(allCategoriesProvider).value ?? const <Category>[];
    final people = ref.watch(peopleStreamProvider).value ?? const <Person>[];
    final settings = ref.watch(settingsStreamProvider).value;
    final str = ref.watch(appStringsProvider);
    final trashedCount =
        ref.watch(trashedTransactionsProvider).value?.length ?? 0;
    final colors = context.moneyColors;

    final hasFilters = filter.type != null ||
        filter.walletId != null ||
        filter.categoryId != null ||
        filter.personId != null ||
        filter.startDate != null ||
        filter.searchQuery.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(str.transactions),
        actions: [
          IconButton(
            tooltip: str.trash,
            onPressed: () => context.push('/trash'),
            icon: Badge(
              isLabelVisible: trashedCount > 0,
              label: Text('$trashedCount'),
              child: const Icon(LucideIcons.trash2),
            ),
          ),
          IconButton(
            tooltip: str.isBn ? 'এক্সপোর্ট (CSV / PDF)' : 'Export CSV / PDF',
            icon: const Icon(LucideIcons.download),
            onPressed: () async {
              final items = txsAsync.value ?? const <TxWithDetails>[];
              final pick = await showAppOptionPickerSheet<String>(
                context,
                title: str.isBn ? 'এক্সপোর্ট ফরম্যাট' : 'Export Transactions',
                selectedValue: '',
                options: [
                  AppPickerOption(
                    value: 'csv',
                    label: str.exportCsv,
                    icon: LucideIcons.fileSpreadsheet,
                  ),
                  AppPickerOption(
                    value: 'pdf',
                    label: str.exportPdf,
                    icon: LucideIcons.fileText,
                  ),
                ],
              );
              if (!context.mounted || pick == null) return;
              if (items.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      str.isBn
                          ? 'এক্সপোর্ট করার মতো কোনো লেনদেন নেই।'
                          : 'No transactions to export.',
                    ),
                  ),
                );
                return;
              }
              if (pick.value == 'csv') {
                await CsvExportService.exportAndShare(
                  items: items,
                  currencyCode: settings?.currencyCode ?? 'BDT',
                  decimalDigits: settings?.decimalDigits ?? 2,
                );
              } else if (pick.value == 'pdf') {
                final anchor = filter.startDate ?? DateTime.now();
                final start = DateTime(anchor.year, anchor.month, 1);
                final end = DateTime(anchor.year, anchor.month + 1, 0, 23, 59, 59);
                final analytics = await ref
                    .read(analyticsDaoProvider)
                    .watchPeriodAnalytics(
                      start: start,
                      end: end,
                      groupByMonth: false,
                    )
                    .first;
                final insights = await ref
                    .read(analyticsDaoProvider)
                    .watchMonthlyInsights(start)
                    .first;
                await PdfStatementService.exportMonthlyStatement(
                  periodStart: start,
                  currencyCode: settings?.currencyCode ?? 'BDT',
                  decimalDigits: settings?.decimalDigits ?? 2,
                  analytics: analytics,
                  transactions: items,
                  insights: insights,
                );
              }
            },
          ),
          IconButton(
            onPressed: () => context.push('/settings'),
            icon: const Icon(LucideIcons.settings),
            tooltip: str.settings,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search notes, categories, people, #tags...',
                prefixIcon: const Icon(LucideIcons.search, size: 18),
                suffixIcon: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _searchCtrl,
                  builder: (_, val, _) => val.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(LucideIcons.x, size: 18),
                          onPressed: () {
                            _searchDebounce?.cancel();
                            _searchCtrl.clear();
                            ref
                                .read(txFilterProvider.notifier)
                                .update((f) => f.copyWith(searchQuery: ''));
                          },
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                if (hasFilters)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _FilterPillButton(
                      icon: LucideIcons.x,
                      label: 'Clear',
                      selected: false,
                      showChevron: false,
                      onTap: () {
                        _searchCtrl.clear();
                        ref.read(txFilterProvider.notifier).clear();
                      },
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _FilterPillButton(
                    icon: LucideIcons.calendarRange,
                    label: filter.startDate != null
                        ? '${DateFormat('dd MMM').format(filter.startDate!)} - ${DateFormat('dd MMM').format(filter.endDate!)}'
                        : 'Date Range',
                    selected: filter.startDate != null,
                    onTap: () => _pickDateRange(filter),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _FilterPillButton(
                    label: filter.type?.label ?? 'Type: All',
                    selected: filter.type != null,
                    onTap: () => _pickTypeFilter(filter, colors),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _FilterPillButton(
                    label: filter.walletId == null
                        ? 'Wallet: All'
                        : wallets
                                .where((w) => w.id == filter.walletId)
                                .firstOrNull
                                ?.name ??
                            'Wallet',
                    selected: filter.walletId != null,
                    onTap: () => _pickWalletFilter(filter, wallets),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _FilterPillButton(
                    label: filter.categoryId == null
                        ? 'Category: All'
                        : categories
                                .where((c) => c.id == filter.categoryId)
                                .firstOrNull
                                ?.name ??
                            'Category',
                    selected: filter.categoryId != null,
                    onTap: () => _pickCategoryFilter(filter, categories),
                  ),
                ),
                _FilterPillButton(
                  label: filter.personId == null
                      ? 'Person: All'
                      : people
                              .where((p) => p.id == filter.personId)
                              .firstOrNull
                              ?.name ??
                          'Person',
                  selected: filter.personId != null,
                  onTap: () => _pickPersonFilter(filter, people),
                ),
              ],
            ),
          ),
          Expanded(
            child: txsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (items) {
                if (items.isEmpty) {
                  final searchTerm = _searchCtrl.text.trim();
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: EmptyStateCard(
                        icon: LucideIcons.receiptText,
                        title: 'No matching transactions',
                        subtitle: hasFilters
                            ? 'Try adjusting or clearing your filters.'
                            : 'Tap the + button below to record your first expense, income, or loan.',
                        action: Wrap(
                          spacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            if (hasFilters)
                              OutlinedButton(
                                onPressed: () {
                                  _searchCtrl.clear();
                                  ref
                                      .read(txFilterProvider.notifier)
                                      .clear();
                                },
                                child: const Text('Clear Filters'),
                              ),
                            FilledButton(
                              onPressed: () => showQuickAddSheet(
                                context,
                                initialNote: searchTerm.isNotEmpty
                                    ? searchTerm
                                    : null,
                              ),
                              child: Text(
                                searchTerm.isNotEmpty
                                    ? 'Log "$searchTerm"'
                                    : 'Log Entry Now',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                // Group by calendar day
                final grouped = <String, List<TxWithDetails>>{};
                var totalIncome = 0;
                var totalExpense = 0;
                for (final item in items) {
                  final key = _dayHeader(item.transaction.occurredAt);
                  grouped.putIfAbsent(key, () => []).add(item);
                  if (item.txType == TxType.income) {
                    totalIncome += item.transaction.amount;
                  } else if (item.txType == TxType.expense) {
                    totalExpense += item.transaction.amount;
                  }
                }

                final dayEntries = grouped.entries.toList();

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                  itemCount: dayEntries.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: LiquidGlassCard(
                          fallbackColor: colors.softSurface,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${items.length} entries',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: colors.mutedText),
                              ),
                              Row(
                                children: [
                                  Text(
                                    'In ',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: colors.mutedText),
                                  ),
                                  MoneyText(
                                    totalIncome,
                                    color: colors.income,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    'Out ',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: colors.mutedText),
                                  ),
                                  MoneyText(
                                    totalExpense,
                                    color: colors.expense,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final entry = dayEntries[index - 1];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 4, bottom: 6),
                            child: Text(
                              entry.key,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(
                                    color: colors.mutedText,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                          LiquidGlassCard(
                            child: Column(
                              children: [
                                for (var i = 0; i < entry.value.length; i++) ...[
                                  SwipeableTransactionTile(
                                    item: entry.value[i],
                                    keyPrefix: 'txns',
                                  ),
                                  if (i < entry.value.length - 1)
                                    const Divider(height: 1),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPillButton extends StatelessWidget {
  const _FilterPillButton({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.showChevron = true,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.moneyColors;
    final primary = theme.colorScheme.primary;
    final fg = selected ? primary : theme.colorScheme.onSurface;

    return Center(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected
                ? primary.withValues(alpha: 0.14)
                : colors.softSurface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? primary : colors.hairline,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: fg),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: fg,
                ),
              ),
              if (showChevron) ...[
                const SizedBox(width: 4),
                Icon(
                  LucideIcons.chevronDown,
                  size: 14,
                  color: selected ? primary : colors.mutedText,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
