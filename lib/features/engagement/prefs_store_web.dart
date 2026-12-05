import 'dart:js_interop';

@JS('localStorage.getItem')
external JSString? _getItem(JSString key);

@JS('localStorage.setItem')
external void _setItem(JSString key, JSString value);

const _storageKey = 'expense_track_v2_engagement_prefs';

Future<String?> readCheckInPrefsJson() async {
  return _getItem(_storageKey.toJS)?.toDart;
}

Future<void> writeCheckInPrefsJson(String content) async {
  _setItem(_storageKey.toJS, content.toJS);
}
