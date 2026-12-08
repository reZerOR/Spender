import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/icon_catalog.dart';
import '../../../core/database/daos/ledger_dao.dart';
import '../../../core/database/tables/enums.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/money_text.dart';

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
