import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:bees_mobile/api.dart';

http.Response json(int status, Object body) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

void main() {
  test('phoneStart: telefon va rejim yuboriladi, challengeId qaytadi', () async {
    late Map<String, dynamic> sent;
    late String path;
    final a = Api(client: MockClient((req) async {
      path = req.url.path;
      sent = jsonDecode(req.body) as Map<String, dynamic>;
      return json(201, {'challengeId': 'c-1', 'expiresIn': 300, 'resendIn': 60, 'mode': 'register'});
    }));
    final ch = await a.phoneStart('+998901234567', 'register');
    expect(path, endsWith('/users/auth/phone/start'));
    expect(sent, {'phone': '+998901234567', 'mode': 'register'});
    expect(ch.challengeId, 'c-1');
    expect(ch.resendIn, 60);
  });

  test('phoneStart: 409 PHONE_EXISTS — kod va xabar', () async {
    final a = Api(client: MockClient((_) async => json(409, {
          'statusCode': 409,
          'code': 'PHONE_EXISTS',
          'redirect': 'login',
          'message': 'Bu raqam allaqachon ro‘yxatdan o‘tgan. Iltimos, tizimga kiring',
        })));
    final e = await a.phoneStart('+998901234567', 'register').then<Object?>((_) => null, onError: (Object e) => e);
    expect(e, isA<ApiException>());
    expect((e! as ApiException).code, 'PHONE_EXISTS');
    expect(e.toString(), contains('ro‘yxatdan o‘tgan'));
  });

  test('phoneStart: validatsiya xatolari ro‘yxati birlashtiriladi', () async {
    final a = Api(client: MockClient((_) async => json(400, {'statusCode': 400, 'message': ['a', 'b']})));
    expect(() => a.phoneStart('x', 'login'), throwsA(isA<ApiException>().having((e) => e.message, 'message', 'a, b')));
  });

  test('phoneStart: tarmoq xatosi tushunarli xabarga aylanadi', () async {
    final a = Api(client: MockClient((_) async => throw http.ClientException('offline')));
    expect(() => a.phoneStart('+998901234567', 'login'),
        throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Internet aloqasini tekshiring')));
  });

  test('phoneVerify: mavjud raqam — token', () async {
    final a = Api(client: MockClient((_) async => json(201, {'needsProfile': false, 'accessToken': 'jwt', 'firstName': 'Ali'})));
    final r = await a.phoneVerify('c-1', '123456');
    expect(r.needsProfile, isFalse);
    expect(r.accessToken, 'jwt');
    expect(r.user['firstName'], 'Ali');
  });

  test('phoneVerify: yangi raqam — registrationToken', () async {
    final a = Api(client: MockClient((_) async => json(201, {'needsProfile': true, 'registrationToken': 'reg-1', 'phone': '+998901234567'})));
    final r = await a.phoneVerify('c-1', '123456');
    expect(r.needsProfile, isTrue);
    expect(r.registrationToken, 'reg-1');
  });

  test('parseBirthDate', () {
    expect(parseBirthDate('21.04.1995'), '1995-04-21');
    expect(parseBirthDate('1.2.2001'), '2001-02-01');
    expect(parseBirthDate('31.02.2001'), isNull);
    expect(parseBirthDate('abc'), isNull);
  });
}
