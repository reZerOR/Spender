import 'package:material_ui/material_ui.dart';

enum AppThemePreset {
  system(
    'system',
    'System Default',
    'Follows device light or dark mode',
    Color(0xFFCC785C),
    Color(0xFFFAF9F5),
  ),
  light(
    'light',
    'Warm Cream',
    'Editorial cream canvas with terracotta accent',
    Color(0xFFCC785C),
    Color(0xFFFAF9F5),
  ),
  dark(
    'dark',
    'Warm Charcoal',
    'Calm warm dark charcoal surfaces',
    Color(0xFFCC785C),
    Color(0xFF181715),
  ),
  glassDark(
    'glass_dark',
    'Liquid Glass (Dark)',
    'Refractive frosted glass over luminous dark orbs',
    Color(0xFF66E0CE),
    Color(0xFF0E1726),
  ),
  glassLight(
    'glass_light',
    'Liquid Glass (Light)',
    'Luminous milk-glass refraction over pastel mist',
    Color(0xFF2B8A84),
    Color(0xFFE3EEF8),
  ),
  midnightOled(
    'midnight_oled',
    'Midnight OLED',
    'Pure black AMOLED surfaces for battery savings',
    Color(0xFFE07A5F),
    Color(0xFF000000),
  ),
  forestEmerald(
    'forest_emerald',
    'Forest Emerald',
    'Deep spruce green canvas with mint highlights',
    Color(0xFF5DB872),
    Color(0xFF0D1B14),
  );

  const AppThemePreset(
    this.dbKey,
    this.label,
    this.description,
    this.accentPreview,
    this.bgPreview,
  );

  final String dbKey;
  final String label;
  final String description;
  final Color accentPreview;
  final Color bgPreview;

  static AppThemePreset fromDb(String? key) => AppThemePreset.values.firstWhere(
    (e) => e.dbKey == key,
    orElse: () => AppThemePreset.system,
  );
}

/// Claude warm-editorial design tokens from DESIGN.md + custom theme presets.
class AppColors {
  const AppColors._();

  // Brand & Primary
  static const primary = Color(0xFFCC785C);
  static const primaryActive = Color(0xFFA9583E);
  static const primaryDisabled = Color(0xFFE6DFD8);
  static const onPrimary = Color(0xFFFFFFFF);

  // Light Surfaces & Ink
  static const canvas = Color(0xFFFAF9F5);
  static const surfaceSoft = Color(0xFFF5F0E8);
  static const surfaceCard = Color(0xFFEFE9DE);
  static const surfaceCreamStrong = Color(0xFFE8E0D2);
  static const hairline = Color(0xFFE6DFD8);
  static const hairlineSoft = Color(0xFFEBE6DF);

  static const ink = Color(0xFF141413);
  static const bodyStrong = Color(0xFF252523);
  static const body = Color(0xFF3D3D3A);
  static const muted = Color(0xFF6C6A64);
  static const mutedSoft = Color(0xFF8E8B82);

  // Dark Surfaces & Ink
  static const surfaceDark = Color(0xFF181715);
  static const surfaceDarkSoft = Color(0xFF1F1E1B);
  static const surfaceDarkElevated = Color(0xFF252320);
  static const hairlineDark = Color(0xFF33302B);
  static const onDark = Color(0xFFFAF9F5);
  static const onDarkSoft = Color(0xFFA09D96);

  // Semantic Financial Colors
  static const income = Color(0xFF3E9454);
  static const incomeDark = Color(0xFF5DB872);
  static const expense = Color(0xFFC64545);
  static const expenseDark = Color(0xFFE36B6B);
  static const transfer = Color(0xFF3C8D7D);
  static const transferDark = Color(0xFF5DB8A6);
  static const warning = Color(0xFFD4A017);
  static const accentAmber = Color(0xFFE8A55A);
}

class SemanticMoneyColors extends ThemeExtension<SemanticMoneyColors> {
  const SemanticMoneyColors({
    required this.income,
    required this.expense,
    required this.transfer,
    required this.warning,
    required this.cardSurface,
    required this.softSurface,
    required this.hairline,
    required this.mutedText,
    this.isGlass = false,
    this.ambientGradient,
  });

  final Color income;
  final Color expense;
  final Color transfer;
  final Color warning;
  final Color cardSurface;
  final Color softSurface;
  final Color hairline;
  final Color mutedText;
  final bool isGlass;
  final List<Color>? ambientGradient;

  static const light = SemanticMoneyColors(
    income: AppColors.income,
    expense: AppColors.expense,
    transfer: AppColors.transfer,
    warning: AppColors.warning,
    cardSurface: AppColors.surfaceCard,
    softSurface: AppColors.surfaceSoft,
    hairline: AppColors.hairline,
    mutedText: AppColors.muted,
  );

  static const dark = SemanticMoneyColors(
    income: AppColors.incomeDark,
    expense: AppColors.expenseDark,
    transfer: AppColors.transferDark,
    warning: AppColors.accentAmber,
    cardSurface: AppColors.surfaceDarkElevated,
    softSurface: AppColors.surfaceDarkSoft,
    hairline: AppColors.hairlineDark,
    mutedText: AppColors.onDarkSoft,
  );

  static const glassDark = SemanticMoneyColors(
    income: Color(0xFF63E689),
    expense: Color(0xFFFF7E7E),
    transfer: Color(0xFF6BE5D3),
    warning: Color(0xFFF5BE6B),
    cardSurface: Color(0x52253349),
    softSurface: Color(0x471B2638),
    hairline: Color(0x47FFFFFF),
    mutedText: Color(0xFFC4D0E3),
    isGlass: true,
    ambientGradient: [
      Color(0xFF070D17),
      Color(0xFF0F1D2E),
      Color(0xFF181629),
    ],
  );

  static const glassLight = SemanticMoneyColors(
    income: Color(0xFF1E8E4F),
    expense: Color(0xFFCC3B3B),
    transfer: Color(0xFF1D7E78),
    warning: Color(0xFFC4820A),
    cardSurface: Color(0x78FFFFFF),
    softSurface: Color(0x66FFFFFF),
    hairline: Color(0xD9FFFFFF),
    mutedText: Color(0xFF475569),
    isGlass: true,
    ambientGradient: [
      Color(0xFFD6E6F7),
      Color(0xFFF3ECE7),
      Color(0xFFD5EDE8),
    ],
  );

  static const midnightOled = SemanticMoneyColors(
    income: AppColors.incomeDark,
    expense: AppColors.expenseDark,
    transfer: AppColors.transferDark,
    warning: AppColors.accentAmber,
    cardSurface: Color(0xFF111111),
    softSurface: Color(0xFF0B0B0B),
    hairline: Color(0xFF242424),
    mutedText: Color(0xFF9A9A9A),
  );

  static const forestEmerald = SemanticMoneyColors(
    income: Color(0xFF63D47D),
    expense: Color(0xFFEB7373),
    transfer: Color(0xFF5CC8B5),
    warning: AppColors.accentAmber,
    cardSurface: Color(0xFF172C21),
    softSurface: Color(0xFF12241B),
    hairline: Color(0xFF243F31),
    mutedText: Color(0xFF9AB8A6),
  );

  @override
  SemanticMoneyColors copyWith({
    Color? income,
    Color? expense,
    Color? transfer,
    Color? warning,
    Color? cardSurface,
    Color? softSurface,
    Color? hairline,
    Color? mutedText,
    bool? isGlass,
    List<Color>? ambientGradient,
  }) {
    return SemanticMoneyColors(
      income: income ?? this.income,
      expense: expense ?? this.expense,
      transfer: transfer ?? this.transfer,
      warning: warning ?? this.warning,
      cardSurface: cardSurface ?? this.cardSurface,
      softSurface: softSurface ?? this.softSurface,
      hairline: hairline ?? this.hairline,
      mutedText: mutedText ?? this.mutedText,
      isGlass: isGlass ?? this.isGlass,
      ambientGradient: ambientGradient ?? this.ambientGradient,
    );
  }

  @override
  SemanticMoneyColors lerp(
    covariant ThemeExtension<SemanticMoneyColors>? other,
    double t,
  ) {
    if (other is! SemanticMoneyColors) return this;
    return SemanticMoneyColors(
      income: Color.lerp(income, other.income, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      transfer: Color.lerp(transfer, other.transfer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      cardSurface: Color.lerp(cardSurface, other.cardSurface, t)!,
      softSurface: Color.lerp(softSurface, other.softSurface, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      mutedText: Color.lerp(mutedText, other.mutedText, t)!,
      isGlass: t < 0.5 ? isGlass : other.isGlass,
      ambientGradient: t < 0.5 ? ambientGradient : other.ambientGradient,
    );
  }
}

extension SemanticColorsContext on BuildContext {
  SemanticMoneyColors get moneyColors =>
      Theme.of(this).extension<SemanticMoneyColors>() ??
      SemanticMoneyColors.light;
}

class AppTheme {
  const AppTheme._();

  static TextStyle get tabularNumeric =>
      const TextStyle(fontFeatures: [FontFeature.tabularFigures()]);

  static ThemeMode resolveThemeMode(AppThemePreset preset) {
    switch (preset) {
      case AppThemePreset.system:
        return ThemeMode.system;
      case AppThemePreset.light:
      case AppThemePreset.glassLight:
        return ThemeMode.light;
      case AppThemePreset.dark:
      case AppThemePreset.glassDark:
      case AppThemePreset.midnightOled:
      case AppThemePreset.forestEmerald:
        return ThemeMode.dark;
    }
  }

  static ThemeData lightFor(AppThemePreset preset) {
    if (preset == AppThemePreset.glassLight) return _glassLight();
    return light();
  }

  static ThemeData darkFor(AppThemePreset preset) {
    switch (preset) {
      case AppThemePreset.glassDark:
        return _glassDark();
      case AppThemePreset.midnightOled:
        return _midnightOled();
      case AppThemePreset.forestEmerald:
        return _forestEmerald();
      default:
        return dark();
    }
  }

  static ThemeData light() => _buildTheme(
        brightness: Brightness.light,
        primary: AppColors.primary,
        secondary: AppColors.transfer,
        scaffoldBg: AppColors.canvas,
        surface: AppColors.canvas,
        onSurface: AppColors.ink,
        cardBg: AppColors.surfaceSoft,
        elevatedBg: AppColors.surfaceCard,
        outline: AppColors.hairline,
        muted: AppColors.muted,
        sheetBg: AppColors.canvas,
        navBg: AppColors.surfaceSoft,
        semantic: SemanticMoneyColors.light,
      );

  static ThemeData dark() => _buildTheme(
        brightness: Brightness.dark,
        primary: AppColors.primary,
        secondary: AppColors.transferDark,
        scaffoldBg: AppColors.surfaceDark,
        surface: AppColors.surfaceDark,
        onSurface: AppColors.onDark,
        cardBg: AppColors.surfaceDarkSoft,
        elevatedBg: AppColors.surfaceDarkElevated,
        outline: AppColors.hairlineDark,
        muted: AppColors.onDarkSoft,
        sheetBg: AppColors.surfaceDarkSoft,
        navBg: AppColors.surfaceDarkSoft,
        semantic: SemanticMoneyColors.dark,
      );

  static ThemeData _glassDark() => _buildTheme(
        brightness: Brightness.dark,
        primary: const Color(0xFF6BE5D3),
        secondary: AppColors.primary,
        scaffoldBg: Colors.transparent,
        surface: const Color(0xFF101927),
        onSurface: const Color(0xFFF5F8FC),
        cardBg: const Color(0x471E2A3D),
        elevatedBg: const Color(0x6627374F),
        outline: const Color(0x45FFFFFF),
        muted: const Color(0xFFC4D0E3),
        sheetBg: const Color(0xB8141E2C),
        navBg: const Color(0x7A121C2B),
        semantic: SemanticMoneyColors.glassDark,
      );

  static ThemeData _glassLight() => _buildTheme(
        brightness: Brightness.light,
        primary: const Color(0xFF23827C),
        secondary: AppColors.primary,
        scaffoldBg: Colors.transparent,
        surface: const Color(0xFFF1F6FC),
        onSurface: const Color(0xFF111C29),
        cardBg: const Color(0x7AFFFFFF),
        elevatedBg: const Color(0xA6FFFFFF),
        outline: Color(0xE6FFFFFF),
        muted: const Color(0xFF475569),
        sheetBg: const Color(0xCCFFFFFF),
        navBg: const Color(0x9EFFFFFF),
        semantic: SemanticMoneyColors.glassLight,
      );

  static ThemeData _midnightOled() => _buildTheme(
        brightness: Brightness.dark,
        primary: const Color(0xFFE07A5F),
        secondary: AppColors.transferDark,
        scaffoldBg: const Color(0xFF000000),
        surface: const Color(0xFF000000),
        onSurface: const Color(0xFFFAF9F5),
        cardBg: const Color(0xFF0B0B0B),
        elevatedBg: const Color(0xFF141414),
        outline: const Color(0xFF242424),
        muted: const Color(0xFF9A9A9A),
        sheetBg: const Color(0xFF0D0D0D),
        navBg: const Color(0xFF080808),
        semantic: SemanticMoneyColors.midnightOled,
      );

  static ThemeData _forestEmerald() => _buildTheme(
        brightness: Brightness.dark,
        primary: const Color(0xFF5DB872),
        secondary: const Color(0xFF5CC8B5),
        scaffoldBg: const Color(0xFF0D1B14),
        surface: const Color(0xFF0D1B14),
        onSurface: const Color(0xFFF2F7F4),
        cardBg: const Color(0xFF13251C),
        elevatedBg: const Color(0xFF1A3125),
        outline: const Color(0xFF274435),
        muted: const Color(0xFF9AB8A6),
        sheetBg: const Color(0xFF12231A),
        navBg: const Color(0xFF102018),
        semantic: SemanticMoneyColors.forestEmerald,
      );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color primary,
    required Color secondary,
    required Color scaffoldBg,
    required Color surface,
    required Color onSurface,
    required Color cardBg,
    required Color elevatedBg,
    required Color outline,
    required Color muted,
    required Color sheetBg,
    required Color navBg,
    required SemanticMoneyColors semantic,
  }) {
    final isLight = brightness == Brightness.light;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: AppColors.onPrimary,
      primaryContainer: elevatedBg,
      onPrimaryContainer: onSurface,
      secondary: secondary,
      onSecondary: isLight ? AppColors.onPrimary : surface,
      secondaryContainer: elevatedBg,
      onSecondaryContainer: onSurface,
      tertiary: AppColors.accentAmber,
      onTertiary: AppColors.ink,
      error: semantic.expense,
      onError: isLight ? AppColors.onPrimary : surface,
      surface: surface,
      onSurface: onSurface,
      surfaceContainerHighest: elevatedBg,
      surfaceContainerLow: cardBg,
      onSurfaceVariant: muted,
      outline: outline,
      outlineVariant: outline,
    );

    const noSplashStyle = ButtonStyle(
      splashFactory: NoSplash.splashFactory,
      overlayColor: WidgetStatePropertyAll(Colors.transparent),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      focusColor: Colors.transparent,
      extensions: [semantic],
      appBarTheme: AppBarTheme(
        backgroundColor: semantic.isGlass ? Colors.transparent : scaffoldBg,
        foregroundColor: onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: outline),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: elevatedBg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: AppColors.onPrimary,
          overlayColor: Colors.transparent,
          splashFactory: NoSplash.splashFactory,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: onSurface,
          overlayColor: Colors.transparent,
          splashFactory: NoSplash.splashFactory,
          side: BorderSide(color: outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      textButtonTheme: const TextButtonThemeData(style: noSplashStyle),
      elevatedButtonTheme: const ElevatedButtonThemeData(style: noSplashStyle),
      iconButtonTheme: const IconButtonThemeData(style: noSplashStyle),
      menuButtonTheme: const MenuButtonThemeData(style: noSplashStyle),
      chipTheme: ChipThemeData(
        backgroundColor: elevatedBg,
        selectedColor: primary.withValues(alpha: isLight ? 0.16 : 0.25),
        side: BorderSide(color: outline),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
      ),
      dividerTheme: DividerThemeData(color: outline, thickness: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        dismissDirection: DismissDirection.horizontal,
        backgroundColor: elevatedBg,
        contentTextStyle: TextStyle(
          color: onSurface,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: primary,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: outline),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: navBg,
        indicatorColor: primary.withValues(alpha: isLight ? 0.18 : 0.24),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: sheetBg,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: sheetBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: outline),
        ),
      ),
    );
  }
}
