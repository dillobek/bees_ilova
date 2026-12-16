import 'dart:convert';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;

/// API manzili build paytida beriladi:
///   flutter build web --dart-define=API_URL=/api              (app.bees.uz: nginx API'ga uzatadi)
///   flutter run -d chrome --dart-define=API_URL=https://.../api --dart-define=API_KEY=...
/// API_URL bo'sh bo'lsa — ilova demo rejimda (namunaviy ma'lumotlar, soxta SMS kod).
const apiUrl = String.fromEnvironment('API_URL');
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

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body) async {
    final http.Response res;
    try {
      res = await _client
          .post(
            Uri.base.resolve('$apiUrl$path'),
            headers: {
              'Content-Type': 'application/json',
              if (apiKey.isNotEmpty) 'X-API-Key': apiKey,
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      debugPrint('API $path: $e');
      throw ApiException(0, 'Internet aloqasini tekshiring');
    }
    Map<String, dynamic> data = {};
    try {
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      if (decoded is Map<String, dynamic>) data = decoded;
    } catch (_) {}
    if (res.statusCode >= 200 && res.statusCode < 300) return data;
    final msg = data['message'];
    throw ApiException(
      res.statusCode,
      msg is List ? msg.join(', ') : (msg?.toString() ?? 'Xatolik yuz berdi (${res.statusCode})'),
      code: data['code']?.toString(),
    );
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

final api = Api();

/// "21.04.1995" → "1995-04-21"; noto'g'ri bo'lsa null.
String? parseBirthDate(String input) {
  final m = RegExp(r'^\s*(\d{1,2})[./-](\d{1,2})[./-](\d{4})\s*$').firstMatch(input);
  if (m == null) return null;
  final d = int.parse(m[1]!), mo = int.parse(m[2]!), y = int.parse(m[3]!);
  final dt = DateTime.tryParse('${y.toString().padLeft(4, '0')}-${mo.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}');
  if (dt == null || dt.day != d || dt.month != mo || y < 1900 || dt.isAfter(DateTime.now())) return null;
  return '${dt.year.toString().padLeft(4, '0')}-${mo.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
}
