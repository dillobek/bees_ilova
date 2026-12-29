import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:bees_mobile/api.dart';
import 'package:bees_mobile/app_state.dart';
import 'package:bees_mobile/screens/live_catalog.dart';
import 'package:bees_mobile/screens/shell.dart';
import 'package:bees_mobile/screens/doctors.dart';
import 'package:bees_mobile/screens/profile.dart';
import 'package:bees_mobile/screens/auth.dart';
import 'package:bees_mobile/screens/plus.dart';
import 'package:bees_mobile/data.dart';
import 'package:bees_mobile/theme.dart';

/// tool/mock_api/data.json — dev_server.js bilan bir xil namunaviy ma'lumot.
Map<String, dynamic> loadFixture() {
  String day(int offset) => DateTime.now().toUtc().add(Duration(hours: 5, days: offset)).toIso8601String().substring(0, 10);
  final raw = File('tool/mock_api/data.json')
      .readAsStringSync()
      .replaceAll('{{today}}', day(0))
      .replaceAll('{{tomorrow}}', day(1))
      .replaceAllMapped(RegExp(r'\{\{d-(\d+)\}\}'), (m) => '${day(-int.parse(m[1]!))}T09:00:00.000Z');
  return jsonDecode(raw) as Map<String, dynamic>;
}

final requests = <String>[];

MockClient fakeApi(Map<String, dynamic> db) {
  Map? byId(String list, Object? id) => (db[list] as List).cast<Map>().where((x) => x['id'] == id).firstOrNull;
  Map? spec(Object? id) => byId('specialties', id);
  Map doctor(Map d) => {...d, 'clinic': byId('clinics', d['clinicId']), 'specialty': spec(d['specialtyId'])};
  return MockClient((req) async {
    final p = req.url.path.replaceFirst(RegExp(r'^.*?/api'), '');
    requests.add('${req.method} $p');
    Object? body;
    if (p == '/doctors') {
      body = (db['doctors'] as List).cast<Map>().map(doctor).toList();
    } else if (RegExp(r'^/doctors/[^/]+/slots$').hasMatch(p)) {
      body = [
        for (var h = 9; h < 13; h++) {'startTime': '${h.toString().padLeft(2, '0')}:00', 'endTime': '${h.toString().padLeft(2, '0')}:30', 'available': h != 10},
      ];
    } else if (p.endsWith('/appointments') && req.method == 'GET') {
      body = (db['appointments'] as List).cast<Map>().map((a) => {...a, 'doctor': doctor(byId('doctors', a['doctorId'])!)}).toList();
    } else if (p.endsWith('/prescriptions')) {
      body = (db['prescriptions'] as List).cast<Map>().map((x) => {...x, 'doctor': doctor(byId('doctors', x['doctorId'])!), 'clinic': byId('clinics', x['clinicId'])}).toList();
    } else if (p.endsWith('/medical-documents')) {
      body = (db['documents'] as List).cast<Map>().map((x) => {...x, 'clinic': byId('clinics', x['clinicId'])}).toList();
    } else if (p.endsWith('/notifications')) {
      body = db['notifications'];
    } else if (p.endsWith('/bees-plus/status')) {
      body = db['plus'];
    } else if (p.endsWith('/becoin')) {
      body = db['wallet'];
    } else if (p.startsWith('/appointments/policy/')) {
      body = db['policy'];
    } else if (p == '/clinics/regions/public') {
      body = db['regions'];
    } else if (p.startsWith('/clinics/by-region/')) {
      body = (db['clinics'] as List).cast<Map>().where((c) => c['regionId'] == p.split('/').last).toList();
    } else if (p == '/appointments' && req.method == 'POST') {
      body = {'id': 'new', 'status': 'PENDING'};
      return http.Response(jsonEncode(body), 201);
    } else {
      return http.Response(jsonEncode({'message': 'Not found $p'}), 404);
    }
    return http.Response.bytes(utf8.encode(jsonEncode(body)), 200, headers: {'content-type': 'application/json'});
  });
}

Future<void> pumpScreen(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // Inter shrifti internetdan yuklanmasin: testda oddiy shrift.
  await tester.pumpWidget(MaterialApp(theme: ThemeData(brightness: Brightness.light, extensions: const [BC.light]), home: Scaffold(body: SafeArea(child: screen))));
  await settle(tester);
}

/// HTTP javoblari (MockClient oqimi) haqiqiy asinxron vaqtda o'qiladi — runAsync bilan kutamiz.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  late Map<String, dynamic> db;

  setUpAll(() => appState.lang);
  setUp(() {
    db = loadFixture();
    api = Api(client: fakeApi(db));
    requests.clear();
    appState.clearCaches();
    appState
      ..accessToken = 'test-token'
      ..userId = 'u-1'
      ..firstName = 'Saydullo'
      ..lastName = 'Xaydarov'
      ..phone = '901234567'
      ..lang = 'UZ';
  });

  testWidgets('Bosh sahifa: eski kartalar va API shifokorlari', (tester) async {
    await pumpScreen(tester, const HomeTab());
    expect(find.text('Saydullo'), findsOneWidget);
    expect(find.byType(PlusHero), findsWidgets);
    await tester.scrollUntilVisible(find.text('Aziz Karimov'), 220, scrollable: find.byType(Scrollable).first);
    expect(find.text('Aziz Karimov'), findsWidgets);
    expect(requests, contains('GET /doctors'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Plus: kirish ekranida chiqmaydi, sessiya ochilganda bir marta chiqadi', (tester) async {
    appState.promoShown = false;
    appState.isPlus = false;
    appState.tab = 0;
    await pumpScreen(tester, const WelcomeScreen());
    expect(find.text('Bee’s Plus shartlarini ko‘rish'), findsNothing);
    await pumpScreen(tester, const HomeShell());
    await settle(tester);
    expect(find.text('Bee’s Plus shartlarini ko‘rish'), findsOneWidget);
    await tester.tap(find.text('Keyinroq'));
    await settle(tester);
    appState.goTab(4);
    await settle(tester);
    expect(find.text('Bee’s Plus shartlarini ko‘rish'), findsNothing);
  });

  testWidgets('Shifokorlar: mutaxassislik bo‘yicha filtr', (tester) async {
    appState.doctorFilter = 'Hammasi';
    await pumpScreen(tester, ListenableBuilder(listenable: appState, builder: (_, __) => DoctorsTab()));
    expect(find.text('Dilnoza Aliyeva'), findsWidgets);
    await tester.tap(find.text('Kardiolog').first);
    await settle(tester);
    expect(find.text('Aziz Karimov'), findsWidgets);
    expect(find.text('Dilnoza Aliyeva'), findsNothing);
    appState.doctorFilter = 'Hammasi';
  });

  testWidgets('Shifokor kartasi: eski ekran va API bo‘sh vaqtlari', (tester) async {
    final d = (db['doctors'] as List).first as Map<String, dynamic>;
    await pumpScreen(tester, DoctorScreen(Doctor(
      id: d['id'].toString(), name: 'Aziz Karimov', initials: 'AK',
      spec: 'Kardiolog', rating: 0, years: 0, patients: 0, price: 0,
      color: kYellow, plus: false, apiData: d,
    )));
    expect(find.text('Aziz Karimov'), findsOneWidget);
    await tester.tap(find.text('Navbat olish'));
    await settle(tester);
    // Band vaqt ko'rinadi, lekin tanlab bo'lmaydi; bo'sh vaqt tanlanadi.
    await tester.tap(find.text('10:00'));
    await settle(tester);
    expect(find.textContaining('vaqtni tanlang'), findsOneWidget);
    await tester.tap(find.text('11:00'));
    await settle(tester);
    expect(find.textContaining('Bugun, 11:00'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Navbatlarim: API yozuvlari va holatlari', (tester) async {
    await pumpScreen(tester, const QueueTab());
    expect(requests, contains('GET /users/u-1/appointments'));
    expect(find.textContaining('Tasdiqlangan'), findsWidgets);
  });

  testWidgets('Profil: eski profil dizaynida hisob nomi', (tester) async {
    await pumpScreen(tester, const ProfileTab());
    expect(find.text('Saydullo Xaydarov'), findsOneWidget);
    expect(find.text('Sozlamalar'), findsWidgets);
  });

  for (final resource in ['prescriptions', 'medical-documents']) {
    testWidgets('$resource: jonli ma’lumotlar so‘raladi', (tester) async {
      await pumpScreen(tester, LivePatientList(title: resource, resource: resource));
      expect(requests, contains('GET /users/u-1/$resource'));
      expect(tester.takeException(), isNull);
    });
  }
}
