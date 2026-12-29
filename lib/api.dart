import 'dart:convert';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb, kReleaseMode;
import 'package:http/http.dart' as http;
import 'app_state.dart';

/// Mobil release ilovasi standart holatda https://api.bees.uz/api ga ulanadi.
///   flutter build web --dart-define=API_URL=/api              (app.bees.uz: nginx API'ga uzatadi)
///   flutter run -d chrome --dart-define=API_URL=https://.../api --dart-define=API_KEY=...
/// API_URL bo'sh bo'lsa — ilova demo rejimda (namunaviy ma'lumotlar, soxta SMS kod).
const apiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: kReleaseMode && !kIsWeb ? 'https://api.bees.uz/api' : '',
);
const apiKey = String.fromEnvironment('API_KEY');
bool get apiEnabled => apiUrl.isNotEmpty;

class ApiException implements Exception {
  ApiException(this.status, this.message, {this.code});
  final int status;
  final String message;
  final String? code; // masalan PHONE_EXISTS, PHONE_NOT_REGISTERED
  @override
  String toString() => message;
}

/// Internet yo'q, so'rov vaqti tugadi yoki serverga yetib bo'lmadi (502/503/504) — foydalanuvchiga bitta tushunarli xabar.
String get networkErrorMessage => switch (appState.lang) {
      'RU' => 'Не удалось подключиться к интернету. Проверьте соединение и попробуйте снова.',
      'EN' => 'Couldn’t connect to the internet. Check your connection and try again.',
      _ => 'Internetga ulanib bo‘lmadi. Aloqani tekshirib, qaytadan urinib ko‘ring.',
    };

class PhoneChallenge {
  PhoneChallenge(this.challengeId, this.resendIn);
  final String challengeId;
  final int resendIn;
}

/// phone/verify natijasi: yoki tayyor token (raqam bazada bor), yoki ro'yxatdan o'tish tokeni.
class PhoneVerifyResult {
  PhoneVerifyResult({this.accessToken, this.registrationToken, this.user = const {}});
  final String? accessToken;
  final String? registrationToken;
  final Map<String, dynamic> user;
  bool get needsProfile => accessToken == null;
}

class Api {
  Api({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  Future<dynamic> _request(String method, String path, {Map<String, dynamic>? body, String? token}) async {
    final http.Response res;
    try {
      final request = http.Request(method, Uri.base.resolve('$apiUrl$path'));
      if (apiKey.isNotEmpty) request.headers['X-API-Key'] = apiKey;
      if (token != null) request.headers['Authorization'] = 'Bearer $token';
      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      res = await _client.send(request).then(http.Response.fromStream).timeout(const Duration(seconds: 20));
    } catch (e) {
      debugPrint('API $path: $e');
      throw ApiException(0, networkErrorMessage, code: 'NETWORK');
    }
    dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    if (res.statusCode >= 200 && res.statusCode < 300) return decoded;
    // Token bilan so'rov 401 qaytarsa — sessiya tugagan: ilova kirish oynasiga qaytadi.
    if (res.statusCode == 401 && token != null) onUnauthorized?.call();
    if (const {502, 503, 504}.contains(res.statusCode)) throw ApiException(res.statusCode, networkErrorMessage, code: 'NETWORK');
    final data = decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    final msg = data['message'];
    throw ApiException(
      res.statusCode,
      msg is List ? msg.join(', ') : (msg?.toString() ?? 'Xatolik yuz berdi (${res.statusCode})'),
      code: data['code']?.toString(),
    );
  }

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body, {String? token}) async =>
      await _request('POST', path, body: body, token: token) as Map<String, dynamic>;

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body, {String? token}) => _post(path, body, token: token);

  Future<List<Map<String, dynamic>>> list(String path, {String? token}) async =>
      (await _request('GET', path, token: token) as List).cast<Map<String, dynamic>>();

  /// GET — javob obyekt (Map) bo'lganda.
  Future<Map<String, dynamic>> getMap(String path, {String? token}) async =>
      (await _request('GET', path, token: token) as Map).cast<String, dynamic>();

  Future<dynamic> put(String path, {String? token, Map<String, dynamic>? body}) => _request('PUT', path, token: token, body: body);

  Future<dynamic> patch(String path, {String? token, Map<String, dynamic>? body}) => _request('PATCH', path, token: token, body: body);

  Future<dynamic> delete(String path, {String? token}) => _request('DELETE', path, token: token);

  /// Sessiya tugaganda chaqiriladi (main.dart o'rnatadi).
  void Function()? onUnauthorized;

  /// API qaytargan nisbiy rasm/fayl manzilini (/api/media/...) to'liq manzilga aylantiradi.
  /// Fayl serverda bormi: true/false, internet yo'q bo'lsa null.
  static Future<bool?> fileExists(String url) async {
    try {
      final r = await http.head(Uri.parse(url)).timeout(const Duration(seconds: 12));
      if (r.statusCode >= 502) return null;
      return r.statusCode < 400;
    } catch (_) {
      return null;
    }
  }

  static String? mediaUrl(Object? path) {
    final p = path?.toString() ?? '';
    if (p.isEmpty) return null;
    if (p.startsWith('http://') || p.startsWith('https://')) return p;
    final base = Uri.base.resolve(apiUrl.isEmpty ? '/' : apiUrl);
    return base.resolve(p).toString();
  }

  /// Navbat olish. [paymentMethod]: PAY_AT_CLINIC, CLICK yoki BECOIN. Server bemor ism-familiyasini talab qiladi.
  Future<Map<String, dynamic>> bookVisit(String token, String doctorId, String date, Map<String, dynamic> slot,
          {String paymentMethod = 'PAY_AT_CLINIC', required String patientName}) =>
      _post('/appointments', {
        'doctorId': doctorId, 'date': date,
        'startTime': slot['startTime'], 'endTime': slot['endTime'],
        'paymentMethod': paymentMethod,
        'patientName': patientName,
      }, token: token);

  Future<void> addChild(String userId, String token, {required String firstName, required String lastName}) async {
    await _post('/users/${Uri.encodeComponent(userId)}/children',
      {'firstName': firstName, 'lastName': lastName}, token: token);
  }

  /// SMS kod yuborish. mode: 'login' | 'register'.
  /// register + raqam bor → ApiException(code: PHONE_EXISTS); login + raqam yo'q → PHONE_NOT_REGISTERED.
  Future<PhoneChallenge> phoneStart(String phone, String mode) async {
    final d = await _post('/users/auth/phone/start', {'phone': phone, 'mode': mode});
    return PhoneChallenge(d['challengeId'] as String, (d['resendIn'] as num?)?.toInt() ?? 60);
  }

  Future<PhoneVerifyResult> phoneVerify(String challengeId, String code) async {
    final d = await _post('/users/auth/phone/verify', {'challengeId': challengeId, 'code': code});
    if (d['needsProfile'] == true) return PhoneVerifyResult(registrationToken: d['registrationToken'] as String);
    return PhoneVerifyResult(accessToken: d['accessToken'] as String, user: d);
  }

  Future<PhoneVerifyResult> phoneRegister({
    required String registrationToken,
    required String firstName,
    String? lastName,
    String? birthDate, // yyyy-mm-dd
    String? gender, // MALE | FEMALE
    String? language, // UZ | RU
  }) async {
    final d = await _post('/users/auth/phone/register', {
      'registrationToken': registrationToken,
      'firstName': firstName,
      if (lastName != null && lastName.isNotEmpty) 'lastName': lastName,
      if (birthDate != null) 'birthDate': birthDate,
      if (gender != null) 'gender': gender,
      if (language != null) 'language': language,
    });
    return PhoneVerifyResult(accessToken: d['accessToken'] as String, user: d);
  }
}

/// Testlarda soxta klient bilan almashtiriladi.
Api api = Api();

/// "21.04.1995" → "1995-04-21"; noto'g'ri bo'lsa null.
String? parseBirthDate(String input) {
  final m = RegExp(r'^\s*(\d{1,2})[./-](\d{1,2})[./-](\d{4})\s*$').firstMatch(input);
  if (m == null) return null;
  final d = int.parse(m[1]!), mo = int.parse(m[2]!), y = int.parse(m[3]!);
  final dt = DateTime.tryParse('${y.toString().padLeft(4, '0')}-${mo.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}');
  if (dt == null || dt.day != d || dt.month != mo || y < 1900 || dt.isAfter(DateTime.now())) return null;
  return '${dt.year.toString().padLeft(4, '0')}-${mo.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
}
