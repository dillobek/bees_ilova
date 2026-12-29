import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:bees_mobile/api.dart';

http.Response json(int status, Object body) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

void main() {
  test('addChild sends the parent session and child name', () async {
    final a = Api(client: MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, endsWith('/users/parent-1/children'));
      expect(request.headers['authorization'], 'Bearer test-token');
      expect(jsonDecode(request.body), {'firstName': 'Sinov', 'lastName': 'Bola'});
      return json(201, {'id': 'child-1'});
    }));
    await a.addChild('parent-1', 'test-token', firstName: 'Sinov', lastName: 'Bola');
  });

  test('doctor catalog reads the API list and preserves specialty IDs', () async {
    final a = Api(client: MockClient((req) async {
      expect(req.method, 'GET');
      expect(req.url.path, endsWith('/doctors'));
      return json(200, [
        {'id': 'doctor-1', 'specialtyId': 'cardiology'},
      ]);
    }));
    expect((await a.list('/doctors')).single['specialtyId'], 'cardiology');
  });

  test('visits send bearer credentials, slot, payment method and patient name', () async {
    final a = Api(client: MockClient((req) async {
      expect(req.url.path, endsWith('/appointments'));
      expect(req.headers['authorization'], 'Bearer test-token');
      expect(jsonDecode(req.body), {
        'doctorId': 'doctor-1',
        'date': '2026-12-16',
        'startTime': '09:00',
        'endTime': '09:30',
        'paymentMethod': 'BECOIN',
        'patientName': 'Saydullo Xaydarov',
      });
      return json(201, {'status': 'PENDING'});
    }));
    await a.bookVisit('test-token', 'doctor-1', '2026-12-16', {
      'startTime': '09:00',
      'endTime': '09:30',
    }, paymentMethod: 'BECOIN', patientName: 'Saydullo Xaydarov');
  });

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
        throwsA(isA<ApiException>()
            .having((e) => e.message, 'message', 'Internetga ulanib bo‘lmadi. Aloqani tekshirib, qaytadan urinib ko‘ring.')
            .having((e) => e.code, 'code', 'NETWORK')));
  });

  test('Server javob bermasa (502/503/504) — o‘sha internet xabari, texnik matn ko‘rinmaydi', () async {
    for (final status in [502, 503, 504]) {
      final a = Api(client: MockClient((_) async => json(status, {'message': "API'ga ulanib bo'lmadi (ECONNREFUSED)"})));
      expect(() => a.phoneStart('+998901234567', 'login'),
          throwsA(isA<ApiException>().having((e) => e.message, 'message', startsWith('Internetga ulanib bo‘lmadi'))));
    }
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
