import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/providers/app_providers.dart';

Future<bool> showDeleteWalletFlow({
  required BuildContext context,
  required WidgetRef ref,
  required Wallet wallet,
}) async {
  final ledger = ref.read(ledgerDaoProvider);
  final txCount = await ledger.getWalletTransactionCount(wallet.id);
  if (!context.mounted) return false;

  if (txCount == 0) {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Wallet?'),
        content: Text(
          '"${wallet.name}" has no transactions and will be permanently deleted.',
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
      await ledger.deleteEmptyWallet(wallet.id);
      return true;
    }
    return false;
  }

  final otherWallets = (ref.read(allWalletsProvider).value ?? const <Wallet>[])
      .where((w) => w.id != wallet.id && !w.isHidden)
      .toList();

  int? targetId = otherWallets.isNotEmpty ? otherWallets.first.id : null;

  final action = await showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text('Wallet "${wallet.name}" has $txCount transactions'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Choose how to handle its history:',
            ),
            const SizedBox(height: 12),
            if (otherWallets.isNotEmpty) ...[
              const Text(
                'Move transactions to:',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<int>(
                initialValue: targetId,
                items: otherWallets
                    .map(
                      (w) => DropdownMenuItem(value: w.id, child: Text(w.name)),
                    )
                    .toList(),
                onChanged: (val) => setState(() => targetId = val),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'cancel'),
            child: const Text('Cancel'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, 'hide'),
            child: const Text('Hide from Active List'),
          ),
          if (otherWallets.isNotEmpty && targetId != null)
            FilledButton(
              onPressed: () => Navigator.pop(ctx, 'reassign'),
              child: const Text('Move & Delete'),
            ),
        ],
      ),
    ),
  );

  if (action == 'hide') {
    await ledger.setWalletHidden(wallet.id, true);
    return true;
  } else if (action == 'reassign' && targetId != null) {
    await ledger.reassignAndDeleteWallet(
      sourceWalletId: wallet.id,
      targetWalletId: targetId!,
    );
    return true;
  }
  return false;
}
