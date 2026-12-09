import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/tables/enums.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/option_picker_sheet.dart';
import '../transactions/quick_add_sheet.dart';

enum PeopleFilter { all, toGet, toGive, settled }

enum PeopleSort { highest, dueDate, name }

class PeopleScreen extends ConsumerStatefulWidget {
  const PeopleScreen({super.key});

  @override
  ConsumerState<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends ConsumerState<PeopleScreen> {
  PeopleFilter _filter = PeopleFilter.all;
  PeopleSort _sort = PeopleSort.highest;
  String _search = '';

  Future<void> _showAddPersonDialog() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    Future<void> pickFromContacts(StateSetter setModalState) async {
      try {
        final status = await FlutterContacts.permissions.request(
          PermissionType.read,
        );
        if (status != PermissionStatus.granted &&
            status != PermissionStatus.limited) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Contacts permission denied.')),
            );
          }
          return;
        }
        final contacts = await FlutterContacts.getAll(
          properties: {ContactProperty.phone, ContactProperty.name},
        );
        if (!mounted) return;
        final picked = await showDialog<Contact>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Pick Contact'),
            content: SizedBox(
              width: double.maxFinite,
              height: 360,
              child: contacts.isEmpty
                  ? const Center(child: Text('No contacts found.'))
                  : ListView.builder(
                      itemCount: contacts.length,
                      itemBuilder: (_, i) {
                        final c = contacts[i];
                        final phone = c.phones.isNotEmpty
                            ? c.phones.first.number
                            : '';
                        return ListTile(
                          title: Text(c.displayName ?? 'Unnamed'),
                          subtitle: phone.isNotEmpty ? Text(phone) : null,
                          onTap: () => Navigator.pop(ctx, c),
                        );
                      },
                    ),
            ),
          ),
        );
        if (picked != null) {
          setModalState(() {
            nameCtrl.text = picked.displayName ?? '';
            if (picked.phones.isNotEmpty) {
              phoneCtrl.text = picked.phones.first.number;
            }
          });
        }
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Unable to read contacts.')),
          );
        }
      }
    }

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Add Person'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => pickFromContacts(setModalState),
                  icon: const Icon(LucideIcons.bookUser, size: 18),
                  label: const Text('Pick from Contacts'),
                ),
              ),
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
                decoration: const InputDecoration(
                  labelText: 'Phone (optional)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(labelText: 'Note (optional)'),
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
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && nameCtrl.text.trim().isNotEmpty) {
      await ref.read(ledgerDaoProvider).createPerson(
            name: nameCtrl.text,
            phone: phoneCtrl.text,
            note: noteCtrl.text,
          );
    }
  }

  String? _dueBadge(Person p) {
    final due = p.nextDueDate;
    if (due == null || p.netBalance == 0) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(due.year, due.month, due.day);
    final diff = d.difference(today).inDays;
    if (diff < 0) return 'Overdue ${-diff}d';
    if (diff == 0) return 'Due today';
    if (diff <= 7) return 'Due in ${diff}d';
    return 'Due ${DateFormat('dd MMM').format(d)}';
  }

  bool _isOverdue(Person p) {
    final due = p.nextDueDate;
    if (due == null || p.netBalance == 0) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(due.year, due.month, due.day);
    return d.isBefore(today);
  }

  @override
  Widget build(BuildContext context) {
    final peopleAsync = ref.watch(peopleStreamProvider);
    final str = ref.watch(appStringsProvider);
    final colors = context.moneyColors;

    return Scaffold(
      appBar: AppBar(
        title: Text(str.people),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.arrowUpDown),
            tooltip: 'Sort People',
            onPressed: () async {
              final selection = await showAppOptionPickerSheet<PeopleSort>(
                context,
                title: 'Sort People By',
                selectedValue: _sort,
                options: const [
                  AppPickerOption(
                    value: PeopleSort.highest,
                    label: 'Highest Balance',
                    icon: LucideIcons.arrowDownWideNarrow,
                  ),
                  AppPickerOption(
                    value: PeopleSort.dueDate,
                    label: 'Earliest Due Date',
                    icon: LucideIcons.calendar,
                  ),
                  AppPickerOption(
                    value: PeopleSort.name,
                    label: 'Name (A-Z)',
                    icon: LucideIcons.arrowDownAZ,
                  ),
                ],
              );
              if (selection != null) {
                setState(() => _sort = selection.value);
              }
            },
          ),
          IconButton(
            onPressed: _showAddPersonDialog,
            icon: const Icon(LucideIcons.userPlus),
            tooltip: 'Add Person',
          ),
          IconButton(
            onPressed: () => context.push('/settings'),
            icon: const Icon(LucideIcons.settings),
            tooltip: 'Settings',
          ),
        ],
      ),
      body: peopleAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (allPeople) {
          var totalToGet = 0;
          var totalToGive = 0;
          for (final p in allPeople) {
            if (p.netBalance > 0) totalToGet += p.netBalance;
            if (p.netBalance < 0) totalToGive += p.netBalance.abs();
          }

          var filtered = allPeople.where((p) {
            if (_search.isNotEmpty &&
                !p.name.toLowerCase().contains(_search.toLowerCase())) {
              return false;
            }
            switch (_filter) {
              case PeopleFilter.all:
                return true;
              case PeopleFilter.toGet:
                return p.netBalance > 0;
              case PeopleFilter.toGive:
                return p.netBalance < 0;
              case PeopleFilter.settled:
                return p.netBalance == 0;
            }
          }).toList();

          filtered.sort((a, b) {
            switch (_sort) {
              case PeopleSort.highest:
                return b.netBalance.abs().compareTo(a.netBalance.abs());
              case PeopleSort.dueDate:
                final ad = a.nextDueDate ?? DateTime(2999);
                final bd = b.nextDueDate ?? DateTime(2999);
                return ad.compareTo(bd);
              case PeopleSort.name:
                return a.name.toLowerCase().compareTo(b.name.toLowerCase());
            }
          });

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Card(
                      color: colors.cardSurface,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "YOU'LL GET",
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: colors.mutedText,
                                    letterSpacing: 1.0,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            MoneyText(
                              totalToGet,
                              color: colors.income,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Card(
                      color: colors.cardSurface,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'YOU OWE',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: colors.mutedText,
                                    letterSpacing: 1.0,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            MoneyText(
                              totalToGive,
                              color: colors.expense,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                onChanged: (v) => setState(() => _search = v.trim()),
                decoration: const InputDecoration(
                  hintText: 'Search person...',
                  prefixIcon: Icon(LucideIcons.search, size: 18),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _filterChip('All', PeopleFilter.all),
                    const SizedBox(width: 8),
                    _filterChip("You'll Get", PeopleFilter.toGet),
                    const SizedBox(width: 8),
                    _filterChip('You Owe', PeopleFilter.toGive),
                    const SizedBox(width: 8),
                    _filterChip('Settled', PeopleFilter.settled),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (filtered.isEmpty)
                EmptyStateCard(
                  icon: LucideIcons.users,
                  title: allPeople.isEmpty
                      ? 'No people added yet'
                      : 'No people in this filter',
                  subtitle:
                      'Track money you gave to someone or took from someone — linked directly to your wallets.',
                  action: FilledButton.icon(
                    onPressed: _showAddPersonDialog,
                    icon: const Icon(LucideIcons.userPlus),
                    label: const Text('Add Person'),
                  ),
                )
              else
                ...filtered.map((p) {
                  final dueLabel = _dueBadge(p);
                  final overdue = _isOverdue(p);
                  final statusText = p.netBalance > 0
                      ? "You'll get"
                      : (p.netBalance < 0 ? 'You owe' : 'Settled');
                  final statusColor = p.netBalance > 0
                      ? colors.income
                      : (p.netBalance < 0 ? colors.expense : colors.mutedText);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => context.push('/people/${p.id}'),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor:
                                    statusColor.withValues(alpha: 0.14),
                                child: Text(
                                  p.name.isNotEmpty
                                      ? p.name[0].toUpperCase()
                                      : '?',
                                  style: TextStyle(
                                    color: statusColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    if (dueLabel != null) ...[
                                      const SizedBox(height: 3),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: (overdue
                                                  ? colors.warning
                                                  : colors.mutedText)
                                              .withValues(alpha: 0.15),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          dueLabel,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: overdue
                                                ? colors.warning
                                                : colors.mutedText,
                                          ),
                                        ),
                                      ),
                                    ] else if (p.phone != null &&
                                        p.phone!.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        p.phone!,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(color: colors.mutedText),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    statusText,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: statusColor,
                                    ),
                                  ),
                                  if (p.netBalance != 0)
                                    MoneyText(
                                      p.netBalance.abs(),
                                      color: statusColor,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    )
                                  else
                                    IconButton(
                                      icon: const Icon(
                                        LucideIcons.circlePlus,
                                        size: 20,
                                      ),
                                      onPressed: () => showQuickAddSheet(
                                        context,
                                        initialMode: QuickAddMode.people,
                                        initialPersonId: p.id,
                                        initialPeopleType: TxType.lend,
                                      ),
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

  Widget _filterChip(String label, PeopleFilter value) {
    return ChoiceChip(
      showCheckmark: false,
      label: Text(label),
      selected: _filter == value,
      onSelected: (_) => setState(() => _filter = value),
    );
  }
}
