import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../database/app_database.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';
import '../utils/money_formatter.dart';

class MoneyText extends ConsumerWidget {
  const MoneyText(
    this.minorUnits, {
    super.key,
    this.style,
    this.showPlusSign = false,
    this.compact = false,
    this.color,
    this.maxLines = 1,
    this.ignorePrivacy = false,
  });

  final int minorUnits;
  final TextStyle? style;
  final bool showPlusSign;
  final bool compact;
  final Color? color;
  final int maxLines;
  final bool ignorePrivacy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsStreamProvider).value;
    final symbol = settings?.currencySymbol ?? '৳';
    final decimals = settings?.decimalDigits ?? 2;
    final isMasked = !ignorePrivacy && (settings?.privacyMode ?? false);

    final formatted = isMasked
        ? '$symbol •••••'
        : MoneyFormatter.format(
            minorUnits,
            symbol: symbol,
            decimalDigits: decimals,
            showPlusSign: showPlusSign,
            compact: compact,
            banglaDigits: settings?.banglaDigits ?? false,
          );

    return Text(
      formatted,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: (style ?? Theme.of(context).textTheme.bodyMedium)
          ?.merge(AppTheme.tabularNumeric)
          .copyWith(color: color),
    );
  }
}

class EmptyStateCard extends StatelessWidget {
  const EmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.moneyColors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: colors.mutedText),
            const SizedBox(height: 12),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: colors.mutedText),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

String formatCurrencyRaw(
  int minorUnits,
  AppSetting? settings, {
  bool showPlus = false,
  bool ignorePrivacy = false,
}) {
  final symbol = settings?.currencySymbol ?? '৳';
  if (!ignorePrivacy && (settings?.privacyMode ?? false)) {
    return '$symbol •••••';
  }
  return MoneyFormatter.format(
    minorUnits,
    symbol: symbol,
    decimalDigits: settings?.decimalDigits ?? 2,
    showPlusSign: showPlus,
    banglaDigits: settings?.banglaDigits ?? false,
  );
}

String formatLocalizedDigits(String text, AppSetting? settings) {
  if (settings?.banglaDigits ?? false) {
    return MoneyFormatter.toBanglaDigits(text);
  }
  return text;
}
