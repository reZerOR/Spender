import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/icon_catalog.dart';
import '../../../core/database/daos/ledger_dao.dart';
import '../../../core/database/tables/enums.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/money_text.dart';
import '../quick_add_sheet.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.item,
    this.onTap,
  });

  final TxWithDetails item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.moneyColors;
    final tx = item.transaction;
    final type = item.txType;

    late final IconData icon;
    late final Color badgeColor;
    late final String title;
    late final String subtitle;
    late final Color amountColor;
    late final int signedDisplay;

    switch (type) {
      case TxType.expense:
        icon = IconCatalog.byName(item.category?.iconName ?? 'other');
        badgeColor = Color(item.category?.colorHex ?? 0xFFC64545);
        title = item.category?.name ?? 'Expense';
        subtitle = item.wallet?.name ?? 'Wallet';
        amountColor = colors.expense;
        signedDisplay = -tx.amount;
        break;
      case TxType.income:
        icon = IconCatalog.byName(item.category?.iconName ?? 'salary');
        badgeColor = Color(item.category?.colorHex ?? 0xFF3E9454);
        title = item.category?.name ?? 'Income';
        subtitle = item.wallet?.name ?? 'Wallet';
        amountColor = colors.income;
        signedDisplay = tx.amount;
        break;
      case TxType.transfer:
        icon = LucideIcons.arrowLeftRight;
        badgeColor = colors.transfer;
        title = 'Transfer';
        subtitle =
            '${item.wallet?.name ?? '?'} → ${item.toWallet?.name ?? '?'}';
        amountColor = colors.transfer;
        signedDisplay = tx.amount;
        break;
      case TxType.lend:
        icon = LucideIcons.arrowUp;
        badgeColor = colors.income;
        title = 'Gave to ${item.person?.name ?? 'Person'}';
        subtitle = tx.skipWallet
            ? 'Pre-existing debt (no wallet)'
            : 'From ${item.wallet?.name ?? 'Wallet'}';
        amountColor = colors.income;
        signedDisplay = tx.amount;
        break;
      case TxType.borrow:
        icon = LucideIcons.arrowDown;
        badgeColor = colors.expense;
        title = 'Took from ${item.person?.name ?? 'Person'}';
        subtitle = tx.skipWallet
            ? 'Pre-existing debt (no wallet)'
            : 'To ${item.wallet?.name ?? 'Wallet'}';
        amountColor = colors.expense;
        signedDisplay = tx.amount;
        break;
      case TxType.repayIn:
        icon = LucideIcons.cornerDownLeft;
        badgeColor = colors.income;
        title = '${item.person?.name ?? 'Person'} paid back';
        subtitle = 'Into ${item.wallet?.name ?? 'Wallet'}';
        amountColor = colors.income;
        signedDisplay = tx.amount;
        break;
      case TxType.repayOut:
        icon = LucideIcons.cornerUpRight;
        badgeColor = colors.expense;
        title = 'Paid back ${item.person?.name ?? 'Person'}';
        subtitle = 'From ${item.wallet?.name ?? 'Wallet'}';
        amountColor = colors.expense;
        signedDisplay = -tx.amount;
        break;
      case TxType.adjustment:
        icon = LucideIcons.slidersHorizontal;
        badgeColor = colors.warning;
        title = 'Balance Adjustment';
        subtitle = item.wallet?.name ?? 'Wallet';
        final sign = tx.adjustmentSign ?? 1;
        amountColor = sign >= 0 ? colors.income : colors.expense;
        signedDisplay = tx.amount * sign;
        break;
    }

    final timeStr = DateFormat('hh:mm a').format(tx.occurredAt);
    final noteSnippet = (tx.note != null && tx.note!.isNotEmpty)
        ? ' • ${tx.note}'
        : '';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: badgeColor.withValues(alpha: 0.14),
              child: Icon(icon, color: badgeColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '$subtitle • $timeStr$noteSnippet',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colors.mutedText,
                          ),
                        ),
                      ),
                      if (tx.receiptPath != null &&
                          tx.receiptPath!.isNotEmpty) ...[
                        const SizedBox(width: 4),
                        Icon(
                          LucideIcons.paperclip,
                          size: 13,
                          color: colors.mutedText,
                        ),
                      ],
                    ],
                  ),
                  if (item.tags.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 4,
                      children: item.tags
                          .map(
                            (t) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: Color(t.colorHex).withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '#${t.name}',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Color(t.colorHex),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            MoneyText(
              signedDisplay,
              showPlusSign: type == TxType.income ||
                  type == TxType.repayIn ||
                  type == TxType.adjustment,
              color: amountColor,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Interactive transaction row supporting swipe-left to move to Trash (with
/// undo) and swipe-right to quickly duplicate/repeat an entry.
class SwipeableTransactionTile extends ConsumerStatefulWidget {
  const SwipeableTransactionTile({
    super.key,
    required this.item,
    this.onTap,
    this.keyPrefix = 'tx',
  });

  final TxWithDetails item;
  final VoidCallback? onTap;
  final String keyPrefix;

  @override
  ConsumerState<SwipeableTransactionTile> createState() =>
      _SwipeableTransactionTileState();
}

class _SwipeableTransactionTileState
    extends ConsumerState<SwipeableTransactionTile> {
  // Tracks the ID dismissed locally so the Dismissible leaves the tree
  // synchronously in onDismissed before the async DB delete stream emits.
  int? _dismissedTxId;

  @override
  void didUpdateWidget(covariant SwipeableTransactionTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.transaction.id != widget.item.transaction.id) {
      _dismissedTxId = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final txId = widget.item.transaction.id;
    if (_dismissedTxId == txId) {
      return const SizedBox.shrink();
    }

    final colors = context.moneyColors;
    final str = ref.watch(appStringsProvider);
    final canDuplicate = widget.item.txType != TxType.adjustment;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return ClipRect(
      child: Dismissible(
        key: ValueKey('swipe_${widget.keyPrefix}_$txId'),
        direction: canDuplicate
            ? DismissDirection.horizontal
            : DismissDirection.endToStart,
        dismissThresholds: const {
          DismissDirection.endToStart: 0.35,
          DismissDirection.startToEnd: 0.28,
        },
        movementDuration: Duration(milliseconds: reduceMotion ? 60 : 220),
        resizeDuration: Duration(milliseconds: reduceMotion ? 60 : 220),
        onUpdate: (details) {
          if (details.reached && !details.previousReached) {
            HapticFeedback.selectionClick();
          }
        },
        background: canDuplicate
            ? _SwipeActionBackground(
                alignment: Alignment.centerLeft,
                color: colors.transfer,
                icon: LucideIcons.copy,
                label: str.repeatEntry,
              )
            : const SizedBox.shrink(),
        secondaryBackground: _SwipeActionBackground(
          alignment: Alignment.centerRight,
          color: colors.expense,
          icon: LucideIcons.trash2,
          label: str.moveToTrashShort,
        ),
        confirmDismiss: (direction) async {
          if (direction == DismissDirection.startToEnd) {
            HapticFeedback.lightImpact();
            Future<void>.microtask(() {
              if (context.mounted) {
                showQuickAddSheet(context, duplicateFrom: widget.item);
              }
            });
            return false;
          }
          HapticFeedback.mediumImpact();
          return true;
        },
        onDismissed: (direction) {
          if (direction != DismissDirection.endToStart) return;
          final messenger = ScaffoldMessenger.maybeOf(context);
          final ledger = ref.read(ledgerDaoProvider);
          setState(() => _dismissedTxId = txId);
          final pendingDelete = ledger.deleteTransaction(txId);
          pendingDelete.catchError((_) {
            if (mounted && _dismissedTxId == txId) {
              setState(() => _dismissedTxId = null);
            }
          });
          showMovedToTrashSnackBar(
            messenger,
            ledger: ledger,
            str: str,
            txId: txId,
            pendingDelete: pendingDelete,
          );
        },
        child: TransactionTile(
          item: widget.item,
          onTap:
              widget.onTap ??
              () => showQuickAddSheet(context, existingTx: widget.item),
        ),
      ),
    );
  }
}

class _SwipeActionBackground extends StatelessWidget {
  const _SwipeActionBackground({
    required this.alignment,
    required this.color,
    required this.icon,
    required this.label,
  });

  final Alignment alignment;
  final Color color;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final isLeft = alignment == Alignment.centerLeft;
    return Container(
      color: color.withValues(alpha: 0.16),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      alignment: alignment,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isLeft) ...[
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ] else ...[
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            const SizedBox(width: 8),
            Icon(icon, color: color, size: 18),
          ],
        ],
      ),
    );
  }
}
