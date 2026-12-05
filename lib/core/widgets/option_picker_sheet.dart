import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'liquid_glass_surface.dart';

class AppPickerOption<T> {
  const AppPickerOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
    this.accentColor,
  });

  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;
  final Color? accentColor;
}

class AppPickerSelection<T> {
  const AppPickerSelection(this.value);
  final T value;
}

/// Clean bottom-sheet option picker replacing cramped default PopupMenus.
Future<AppPickerSelection<T>?> showAppOptionPickerSheet<T>(
  BuildContext context, {
  required String title,
  required List<AppPickerOption<T>> options,
  required T selectedValue,
  String searchHint = 'Search...',
}) {
  return showModalBottomSheet<AppPickerSelection<T>>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AppOptionPickerSheet<T>(
      title: title,
      options: options,
      selectedValue: selectedValue,
      searchHint: searchHint,
    ),
  );
}

class _AppOptionPickerSheet<T> extends StatefulWidget {
  const _AppOptionPickerSheet({
    required this.title,
    required this.options,
    required this.selectedValue,
    required this.searchHint,
  });

  final String title;
  final List<AppPickerOption<T>> options;
  final T selectedValue;
  final String searchHint;

  @override
  State<_AppOptionPickerSheet<T>> createState() =>
      _AppOptionPickerSheetState<T>();
}

class _AppOptionPickerSheetState<T> extends State<_AppOptionPickerSheet<T>> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.moneyColors;
    final primary = theme.colorScheme.primary;
    final isDark = theme.brightness == Brightness.dark;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final showSearch = widget.options.length >= 7;

    final filtered = _query.trim().isEmpty
        ? widget.options
        : widget.options
            .where(
              (o) => o.label.toLowerCase().contains(_query.trim().toLowerCase()),
            )
            .toList();

    final maxHeight = MediaQuery.sizeOf(context).height * 0.65;

    final content = ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 10, 16, bottomPad + 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.mutedText.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(LucideIcons.x, size: 18),
                ),
              ],
            ),
            if (showSearch) ...[
              const SizedBox(height: 8),
              TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: widget.searchHint,
                  prefixIcon: const Icon(LucideIcons.search, size: 18),
                  isDense: true,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const SizedBox(height: 6),
                itemBuilder: (context, index) {
                  final opt = filtered[index];
                  final isSelected = opt.value == widget.selectedValue;
                  final badgeColor = opt.accentColor ?? primary;

                  return InkWell(
                    onTap: () => Navigator.of(
                      context,
                    ).pop(AppPickerSelection<T>(opt.value)),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? primary.withValues(alpha: 0.13)
                            : theme.colorScheme.surfaceContainerHighest
                                .withValues(alpha: isDark ? 0.35 : 0.45),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? primary.withValues(alpha: 0.65)
                              : colors.hairline.withValues(alpha: 0.7),
                        ),
                      ),
                      child: Row(
                        children: [
                          if (opt.icon != null) ...[
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: badgeColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                opt.icon,
                                size: 17,
                                color: badgeColor,
                              ),
                            ),
                            const SizedBox(width: 12),
                          ] else if (opt.accentColor != null) ...[
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: opt.accentColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  opt.label,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                  ),
                                ),
                                if (opt.subtitle != null)
                                  Text(
                                    opt.subtitle!,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colors.mutedText,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (isSelected)
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: primary,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                LucideIcons.check,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    if (colors.isGlass) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        child: LiquidGlassSurface(
          borderRadius: 24,
          isDark: isDark,
          child: Material(
            type: MaterialType.transparency,
            borderRadius: BorderRadius.circular(24),
            clipBehavior: Clip.antiAlias,
            child: content,
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: theme.bottomSheetTheme.backgroundColor ?? colors.cardSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: colors.hairline)),
      ),
      child: content,
    );
  }
}
