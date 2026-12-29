import 'dart:js_interop';
import 'dart:js_interop_unsafe';

@JS('Notification')
extension type _Notification._(JSObject _) implements JSObject {
  external factory _Notification(String title, _Options options);
  external static String get permission;
  external static JSPromise<JSString> requestPermission();
}

extension type _Options._(JSObject _) implements JSObject {
  external factory _Options({String body, String tag, bool renotify, String icon});
}

bool get _supported => globalContext.has('Notification');

/// Brauzerdan bildirishnoma ruxsatini so'raydi (foydalanuvchi bosganda chaqirilishi kerak).
Future<bool> requestSystemNotifications() async {
  if (!_supported) return false;
  try {
    if (_Notification.permission == 'granted') return true;
    if (_Notification.permission == 'denied') return false;
    final result = await _Notification.requestPermission().toDart;
    return result.toDart == 'granted';
  } catch (_) {
    return false;
  }
}

/// Brauzer bildirishnomasi (ruxsat berilgan bo'lsa). Bir xil [tag] eskisini almashtiradi.
void showSystemNotification(String title, String body, {String? tag}) {
  if (!_supported) return;
  try {
    if (_Notification.permission != 'granted') return;
    _Notification(title, _Options(body: body, tag: tag ?? 'bees-queue', renotify: true, icon: 'icons/Icon-192.png'));
  } catch (_) {}
}
