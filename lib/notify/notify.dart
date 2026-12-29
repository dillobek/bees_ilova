// Tizim bildirishnomasi: web'da brauzer Notification API, boshqa platformalarda hozircha yo'q
// (mobil ilova uchun fonda ishlaydigan push — FCM — alohida ulanadi).
export 'notify_stub.dart' if (dart.library.js_interop) 'notify_web.dart';
