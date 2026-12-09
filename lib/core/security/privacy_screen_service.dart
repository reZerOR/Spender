import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class PrivacyScreenService {
  PrivacyScreenService._();

  static const _channel = MethodChannel('com.expencetrack.expense_track/privacy');

  /// Enables or clears Android FLAG_SECURE so screenshots and recent-apps
  /// snapshots are blocked while App Lock is enabled.
  static Future<void> setSecureScreen(bool enabled) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<void>('setSecureScreen', {'enabled': enabled});
    } catch (_) {
      // Safe no-op in headless widget tests or unsupported platforms.
    }
  }
}
