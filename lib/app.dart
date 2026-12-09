import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/providers/app_providers.dart';
import 'core/router/app_router.dart';
import 'core/security/privacy_screen_service.dart';
import 'core/services/home_widget_sync_service.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/liquid_glass_surface.dart';

class ExpenseTrackApp extends ConsumerStatefulWidget {
  const ExpenseTrackApp({super.key});

  @override
  ConsumerState<ExpenseTrackApp> createState() => _ExpenseTrackAppState();
}

class _ExpenseTrackAppState extends ConsumerState<ExpenseTrackApp>
    with WidgetsBindingObserver {
  bool _checkedInitialLock = false;
  bool? _lastSecureScreen;
  StreamSubscription<Uri?>? _widgetClickSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initWidgetLinks();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(ref.read(ledgerDaoProvider).purgeExpiredTrash());
      }
    });
  }

  Future<void> _initWidgetLinks() async {
    final initial = await HomeWidgetSyncService.getInitialLaunchUri();
    if (initial != null && mounted) {
      _handleWidgetUri(initial);
    }
    _widgetClickSub = HomeWidgetSyncService.widgetClicks.listen((uri) {
      if (uri != null && mounted) {
        _handleWidgetUri(uri);
      }
    });
  }

  void _handleWidgetUri(Uri uri) {
    if (uri.host == 'quickadd') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(appRouterProvider).go('/home?quickAdd=expense');
      });
    }
  }

  @override
  void dispose() {
    _widgetClickSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      final settings = ref.read(settingsStreamProvider).value;
      if (settings?.appLockEnabled == true) {
        ref.read(isAppLockedProvider.notifier).setLocked(true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(settingsStreamProvider);
    final settings = settingsAsync.value;
    final preset = AppThemePreset.fromDb(settings?.themeMode);

    if (!_checkedInitialLock && settings != null) {
      _checkedInitialLock = true;
      if (settings.appLockEnabled) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ref.read(isAppLockedProvider.notifier).setLocked(true);
        });
      }
    }

    final shouldSecure = settings?.appLockEnabled ?? false;
    if (_lastSecureScreen != shouldSecure) {
      _lastSecureScreen = shouldSecure;
      unawaited(PrivacyScreenService.setSecureScreen(shouldSecure));
    }

    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Spendar',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightFor(preset),
      darkTheme: AppTheme.darkFor(preset),
      themeMode: AppTheme.resolveThemeMode(preset),
      routerConfig: router,
      builder: (context, child) {
        final theme = Theme.of(context);
        final money = theme.extension<SemanticMoneyColors>();
        if (money != null &&
            money.isGlass &&
            money.ambientGradient != null &&
            money.ambientGradient!.length >= 2) {
          return LiquidGlassBackdrop(
            gradientColors: money.ambientGradient!,
            isDark: theme.brightness == Brightness.dark,
            child: child ?? const SizedBox.shrink(),
          );
        }
        return child ?? const SizedBox.shrink();
      },
    );
  }
}
