import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

class HomeWidgetSyncService {
  HomeWidgetSyncService._();

  static const _androidProviderName = 'SpendarQuickWidgetProvider';

  static Future<void> updateSummary({
    required String todaySpend,
    required String subtitle,
  }) async {
    if (kIsWeb) return;
    try {
      await HomeWidget.saveWidgetData<String>('today_spend', todaySpend);
      await HomeWidget.saveWidgetData<String>('safe_today', subtitle);
      await HomeWidget.updateWidget(androidName: _androidProviderName);
    } catch (_) {
      // Widget updates are strictly best-effort and must never fail headless tests.
    }
  }

  static Future<Uri?> getInitialLaunchUri() async {
    if (kIsWeb) return null;
    try {
      return await HomeWidget.initiallyLaunchedFromHomeWidget();
    } catch (_) {
      return null;
    }
  }

  static Stream<Uri?> get widgetClicks {
    if (kIsWeb) return const Stream<Uri?>.empty();
    return HomeWidget.widgetClicked;
  }
}
