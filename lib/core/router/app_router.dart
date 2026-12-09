import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/analytics/analytics_screen.dart';
import '../../features/budgets/budgets_screen.dart';
import '../../features/goals/goals_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/people/people_screen.dart';
import '../../features/people/person_detail_screen.dart';
import '../../features/recurring/recurring_screen.dart';
import '../../features/settings/backup_screen.dart';
import '../../features/settings/categories_screen.dart';
import '../../features/settings/hidden_wallets_screen.dart';
import '../../features/settings/lock_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/settings/tags_screen.dart';
import '../../features/transactions/quick_add_sheet.dart';
import '../../features/transactions/transactions_screen.dart';
import '../../features/transactions/trash_screen.dart';
import '../../features/wallets/wallet_detail_screen.dart';
import '../../features/wallets/wallets_screen.dart';
import '../l10n/app_strings.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';
import '../widgets/liquid_glass_surface.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final notifier = _RouterRefreshNotifier();
  ref.onDispose(notifier.dispose);

  ref.listen(settingsStreamProvider, (_, _) => notifier.refresh());
  ref.listen(isAppLockedProvider, (_, _) => notifier.refresh());

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/home',
    refreshListenable: notifier,
    redirect: (context, state) {
      final settingsAsync = ref.read(settingsStreamProvider);
      if (settingsAsync.isLoading) return null;

      final isLocked = ref.read(isAppLockedProvider);
      final settings = settingsAsync.value;
      final onboardingDone = settings?.onboardingDone ?? false;
      final loc = state.matchedLocation;

      if (isLocked && loc != '/lock') {
        return '/lock';
      }
      if (!isLocked && loc == '/lock') {
        return onboardingDone ? '/home' : '/onboarding';
      }
      if (!onboardingDone && loc != '/onboarding') {
        return '/onboarding';
      }
      if (onboardingDone && loc == '/onboarding') {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/lock',
        builder: (_, _) => const LockScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (_, _) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _MainShellScaffold(
            navigationShell: navigationShell,
            currentUri: state.uri,
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, state) => HomeScreen(
                  initialQuickAdd: state.uri.queryParameters['quickAdd'],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/transactions',
                builder: (_, _) => const TransactionsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/people',
                builder: (_, _) => const PeopleScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/wallets',
                builder: (_, _) => const WalletsScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (_, state) {
                      final id = int.parse(state.pathParameters['id']!);
                      return WalletDetailScreen(walletId: id);
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/people/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) {
          final id = int.parse(state.pathParameters['id']!);
          return PersonDetailScreen(personId: id);
        },
      ),
      GoRoute(
        path: '/analytics',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const AnalyticsScreen(),
      ),
      GoRoute(
        path: '/budgets',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const BudgetsScreen(),
      ),
      GoRoute(
        path: '/recurring',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const RecurringScreen(),
      ),
      GoRoute(
        path: '/goals',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const GoalsScreen(),
      ),
      GoRoute(
        path: '/settings',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/settings/categories',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const CategoriesScreen(),
      ),
      GoRoute(
        path: '/settings/tags',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const TagsScreen(),
      ),
      GoRoute(
        path: '/settings/hidden-wallets',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const HiddenWalletsScreen(),
      ),
      GoRoute(
        path: '/settings/backup',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const BackupScreen(),
      ),
      GoRoute(
        path: '/trash',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const TrashScreen(),
      ),
    ],
  );
});

class _MainShellScaffold extends ConsumerWidget {
  const _MainShellScaffold({
    required this.navigationShell,
    required this.currentUri,
  });

  final StatefulNavigationShell navigationShell;
  final Uri currentUri;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final str = ref.watch(appStringsProvider);
    final tabs = [
      (icon: LucideIcons.house, label: str.navHome),
      (icon: LucideIcons.receiptText, label: str.navTxns),
      (icon: LucideIcons.users, label: str.navPeople),
      (icon: LucideIcons.wallet, label: str.navWallets),
    ];
    final currentIndex = navigationShell.currentIndex;
    final colors = context.moneyColors;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final screenW = MediaQuery.sizeOf(context).width;
    final barWidth = (screenW - 14 - 10 - 62 - 14).clamp(220.0, 380.0);

    void openQuickAdd() {
      HapticFeedback.lightImpact();
      final segments = currentUri.pathSegments;
      final walletId = (segments.length == 2 && segments[0] == 'wallets')
          ? int.tryParse(segments[1])
          : null;
      final mode = currentIndex == 2
          ? QuickAddMode.people
          : QuickAddMode.expense;
      showQuickAddSheet(
        context,
        initialMode: mode,
        initialWalletId: walletId,
      );
    }

    return Scaffold(
      resizeToAvoidBottomInset: false,
      extendBody: true,
      body: Stack(
        children: [
          navigationShell,
          Positioned(
            left: 14,
            bottom: bottomPad + 12,
            width: barWidth,
            height: 62,
            child: _FloatingDockBar(
              tabs: tabs,
              currentIndex: currentIndex,
              isGlass: colors.isGlass,
              onSelect: (index) {
                if (index != currentIndex) HapticFeedback.lightImpact();
                navigationShell.goBranch(index);
              },
            ),
          ),
          Positioned(
            right: 14,
            bottom: bottomPad + 12,
            child: _DetachedQuickAddButton(
              isGlass: colors.isGlass,
              onTap: openQuickAdd,
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingDockBar extends StatelessWidget {
  const _FloatingDockBar({
    required this.tabs,
    required this.currentIndex,
    required this.isGlass,
    required this.onSelect,
  });

  final List<({IconData icon, String label})> tabs;
  final int currentIndex;
  final bool isGlass;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final colors = context.moneyColors;

    final innerContent = Padding(
      padding: const EdgeInsets.all(5),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slotWidth = constraints.maxWidth / tabs.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                left: currentIndex * slotWidth,
                top: 0,
                bottom: 0,
                width: slotWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: primary.withValues(
                      alpha: isGlass ? (isDark ? 0.28 : 0.18) : (isDark ? 0.22 : 0.14),
                    ),
                    borderRadius: BorderRadius.circular(26),
                    border: isGlass
                        ? Border.all(
                            color: primary.withValues(alpha: isDark ? 0.35 : 0.22),
                          )
                        : null,
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < tabs.length; i++)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onSelect(i),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              tabs[i].icon,
                              size: 20,
                              color: i == currentIndex ? primary : colors.mutedText,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              tabs[i].label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: i == currentIndex
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: i == currentIndex
                                    ? primary
                                    : colors.mutedText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );

    if (isGlass) {
      return RepaintBoundary(
        child: LiquidGlassSurface(
          borderRadius: 31,
          isDark: isDark,
          child: Material(
            type: MaterialType.transparency,
            borderRadius: BorderRadius.circular(31),
            clipBehavior: Clip.antiAlias,
            child: innerContent,
          ),
        ),
      );
    }

    final navBg = theme.navigationBarTheme.backgroundColor ?? colors.softSurface;
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: navBg,
          borderRadius: BorderRadius.circular(31),
          border: Border.all(color: colors.hairline),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? const Color(0x45000000)
                  : const Color(0x140F172A),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(31),
          clipBehavior: Clip.antiAlias,
          child: innerContent,
        ),
      ),
    );
  }
}

class _DetachedQuickAddButton extends StatefulWidget {
  const _DetachedQuickAddButton({
    required this.isGlass,
    required this.onTap,
  });

  final bool isGlass;
  final VoidCallback onTap;

  @override
  State<_DetachedQuickAddButton> createState() =>
      _DetachedQuickAddButtonState();
}

class _DetachedQuickAddButtonState extends State<_DetachedQuickAddButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: widget.isGlass
                  ? [
                      primary.withValues(alpha: 0.95),
                      primary.withValues(alpha: 0.72),
                    ]
                  : [primary, primary],
            ),
            border: Border.all(
              color: widget.isGlass
                  ? (isDark
                      ? const Color(0x66FFFFFF)
                      : const Color(0xCCFFFFFF))
                  : primary.withValues(alpha: 0.25),
              width: widget.isGlass ? 1.3 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: primary.withValues(alpha: isDark ? 0.42 : 0.34),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(
            LucideIcons.plus,
            size: 26,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
