import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bees_mobile/app_state.dart';
import 'package:bees_mobile/data.dart';
import 'package:bees_mobile/screens/records.dart';
import 'package:bees_mobile/screens/shell.dart';
import 'package:bees_mobile/theme.dart';

Future<void> _open(WidgetTester t, Widget page, {Brightness b = Brightness.light}) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(theme: buildTheme(b), home: page));
  await t.pump(const Duration(milliseconds: 500));
}

void main() {
  // Demo navbat taymerini test soatidan tashqarida yaratamiz.
  setUpAll(() => appState.lang);

  // Har bir ekran telefon o'lchamida xatosiz (overflow'siz) chiziladi.
  final pages = <String, Widget Function()>{
    'Asosiy': () => const Scaffold(body: HomeTab()),
    'Tahlillar': () => const LabsScreen(),
    'Tahlil natijasi': () => LabDetailScreen(labs[1]),
    'Retseptlar': () => const PrescriptionsScreen(),
    'Retsept': () => PrescriptionDetailScreen(prescriptions[0]),
    'Klinikalar': () => const ClinicsScreen(),
    'Klinika': () => ClinicDetailScreen(clinics[0]),
  };
  for (final e in pages.entries) {
    for (final b in Brightness.values) {
      testWidgets('${e.key} · ${b.name}', (t) async {
        await _open(t, e.value(), b: b);
        expect(t.takeException(), isNull);
      });
    }
  }

  testWidgets('Asosiy ekranda shifokorlar ko‘rinadi', (t) async {
    await _open(t, const Scaffold(body: HomeTab()));
    await t.scrollUntilVisible(find.text('Aziza Karimova'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Aziza Karimova'), findsOneWidget);
    expect(find.text('Shifokorlar'), findsOneWidget);
  });
}
