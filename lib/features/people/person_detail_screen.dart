import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/database/app_database.dart';
import '../../core/database/daos/ledger_dao.dart';
import '../../core/database/tables/enums.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/money_formatter.dart';
import '../../core/widgets/money_text.dart';
import '../transactions/quick_add_sheet.dart';
import '../transactions/widgets/transaction_tile.dart';

final _personProvider = StreamProvider.family<Person?, int>((ref, id) {
  return ref.watch(ledgerDaoProvider).watchPersonById(id);
});

final _personTxsProvider =
    StreamProvider.family<List<TxWithDetails>, int>((ref, personId) {
  return ref
      .watch(ledgerDaoProvider)
      .watchTransactions(TxFilter(personId: personId));
});

class PersonDetailScreen extends ConsumerWidget {
  const PersonDetailScreen({super.key, required this.personId});

  final int personId;

  Future<void> _editPerson(
    BuildContext context,
    WidgetRef ref,
    Person person,
  ) async {
    final nameCtrl = TextEditingController(text: person.name);
    final phoneCtrl = TextEditingController(text: person.phone ?? '');
    final noteCtrl = TextEditingController(text: person.note ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Person'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone (optional)'),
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
    );
    if (saved == true && nameCtrl.text.trim().isNotEmpty) {
      await ref.read(ledgerDaoProvider).updatePerson(
            id: person.id,
            name: nameCtrl.text,
            phone: phoneCtrl.text,
            note: noteCtrl.text,
          );
    }
  }

  Future<void> _deletePerson(
    BuildContext context,
    WidgetRef ref,
    Person person,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${person.name}?'),
        content: const Text(
          'This will delete this person and reverse all their linked wallet transactions.',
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
      await ref.read(ledgerDaoProvider).deletePersonWithHistory(person.id);
      if (context.mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final personAsync = ref.watch(_personProvider(personId));
    final txsAsync = ref.watch(_personTxsProvider(personId));
    final colors = context.moneyColors;

    return personAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (person) {
        if (person == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Person')),
            body: const Center(child: Text('Person not found.')),
          );
        }

        final isReceivable = person.netBalance > 0;
        final isPayable = person.netBalance < 0;
        final statusColor = isReceivable
            ? colors.income
            : (isPayable ? colors.expense : colors.mutedText);
        final statusTitle = isReceivable
            ? "You'll get from ${person.name}"
            : (isPayable ? 'You owe ${person.name}' : 'All settled');

        return Scaffold(
          appBar: AppBar(
            title: Text(person.name),
            actions: [
              IconButton(
                onPressed: () => _editPerson(context, ref, person),
                icon: const Icon(LucideIcons.pencil),
              ),
              IconButton(
                onPressed: () => _deletePerson(context, ref, person),
                icon: Icon(LucideIcons.trash2, color: colors.expense),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [
              Card(
                color: colors.cardSurface,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        statusTitle,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: colors.mutedText),
                      ),
                      const SizedBox(height: 6),
                      MoneyText(
                        person.netBalance.abs(),
                        color: statusColor,
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      if (person.nextDueDate != null &&
                          person.netBalance != 0) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Due date: ${DateFormat('dd MMM yyyy').format(person.nextDueDate!)}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: colors.warning,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (person.netBalance != 0)
                            FilledButton.icon(
                              onPressed: () => showQuickAddSheet(
                                context,
                                initialMode: QuickAddMode.people,
                                initialPersonId: person.id,
                                initialPeopleType: isReceivable
                                    ? TxType.repayIn
                                    : TxType.repayOut,
                                initialAmountMinor: person.netBalance.abs(),
                              ),
                              icon: const Icon(LucideIcons.circleCheck, size: 18),
                              label: Text(
                                isReceivable ? 'Got Paid Back' : 'Pay Back',
                              ),
                            ),
                          if (isReceivable)
                            FilledButton.tonalIcon(
                              onPressed: () {
                                final settings =
                                    ref.read(settingsStreamProvider).value;
                                final amtText = MoneyFormatter.format(
                                  person.netBalance,
                                  symbol: settings?.currencySymbol ?? '৳',
                                  decimalDigits: settings?.decimalDigits ?? 2,
                                );
                                final duePart = person.nextDueDate != null
                                    ? ' (due ${DateFormat('dd MMM yyyy').format(person.nextDueDate!)})'
                                    : '';
                                SharePlus.instance.share(
                                  ShareParams(
                                    text:
                                        'Hi ${person.name}, quick reminder about the $amtText balance$duePart recorded in Spendar. Let me know when works for you!',
                                  ),
                                );
                              },
                              icon: const Icon(LucideIcons.send, size: 17),
                              label: const Text('Send Reminder'),
                            ),
                          FilledButton.tonalIcon(
                            onPressed: () => showQuickAddSheet(
                              context,
                              initialMode: QuickAddMode.people,
                              initialPersonId: person.id,
                              initialPeopleType: TxType.lend,
                            ),
                            icon: const Icon(LucideIcons.arrowUp, size: 18),
                            label: const Text('Give (Lend)'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => showQuickAddSheet(
                              context,
                              initialMode: QuickAddMode.people,
                              initialPersonId: person.id,
                              initialPeopleType: TxType.borrow,
                            ),
                            icon: const Icon(LucideIcons.arrowDown, size: 18),
                            label: const Text('Take (Borrow)'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Ledger History',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              txsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text('Error: $e'),
                data: (items) {
                  if (items.isEmpty) {
                    return EmptyStateCard(
                      icon: LucideIcons.history,
                      title: 'No entries yet',
                      subtitle:
                          'Record when you give money to or take money from this person.',
                      action: FilledButton.icon(
                        onPressed: () => showQuickAddSheet(
                          context,
                          initialMode: QuickAddMode.people,
                          initialPersonId: person.id,
                          initialPeopleType: TxType.lend,
                        ),
                        icon: const Icon(LucideIcons.plus, size: 16),
                        label: const Text('Log First Entry'),
                      ),
                    );
                  }
                  return Card(
                    child: Column(
                      children: [
                        for (var i = 0; i < items.length; i++) ...[
                          TransactionTile(
                            item: items[i],
                            onTap: () => showQuickAddSheet(
                              context,
                              existingTx: items[i],
                            ),
                          ),
                          if (i < items.length - 1) const Divider(height: 1),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
