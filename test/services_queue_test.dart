import 'package:qr_flutter/qr_flutter.dart';
import 'package:bees_mobile/screens/record_detail.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bees_mobile/app_state.dart';
import 'package:bees_mobile/data.dart';
import 'package:bees_mobile/queue_watch.dart';
import 'package:bees_mobile/screens/live_queue.dart';
import 'package:bees_mobile/screens/auth.dart';
import 'package:bees_mobile/screens/click_pay.dart';
import 'package:bees_mobile/screens/doctors.dart';
import 'package:bees_mobile/screens/help.dart';
import 'package:bees_mobile/screens/people.dart';
import 'package:bees_mobile/screens/reviews.dart';
import 'package:bees_mobile/screens/services.dart';
import 'package:bees_mobile/theme.dart';
import 'package:bees_mobile/widgets.dart';

Future<void> _open(WidgetTester t, Widget page) async {
  t.view.physicalSize = const Size(390 * 3, 844 * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(theme: buildTheme(Brightness.light), home: Scaffold(body: page)));
  await t.pump(const Duration(milliseconds: 500));
}

void main() {
  setUpAll(() => appState.lang);
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(queueWatch.clear);

  testWidgets('Xizmatlar: 7 ta bo‘lim, 5 tasi — tez kunda (fitnes bilaguzuk ham)', (t) async {
    await _open(t, const ServicesTab());
    for (final title in ['Tibbiy xizmatlar', 'Hamshiralar', 'Market', 'Dorilar', 'Fitnes bilaguzuk', 'Shifokor obunasi', "Bee's Plus"]) {
      expect(find.text(title), findsOneWidget, reason: title);
    }
    expect(find.text('Tez kunda'), findsNWidgets(5));
    await t.tap(find.text('Hamshiralar'));
    await t.pumpAndSettle();
    expect(find.text('Tez kunda'), findsWidgets);
    expect(find.textContaining('ukol'), findsOneWidget);
  });

  testWidgets('Shifokor reytingi: o‘rtacha baho, izohlar va fikr qoldirish tugmasi', (t) async {
    await _open(t, const SingleChildScrollView(child: DoctorReviewsSection(doctorId: 'd1', doctorName: 'Aziz Karimov', demoRating: 4.7)));
    expect(find.text('4.7'), findsOneWidget);
    expect(find.text('3 ta baho'), findsOneWidget);
    expect(find.textContaining('e’tiborli shifokor'), findsOneWidget);
    await t.pump();
    // Qabulda bo'lgan bemor: sahifaning o'zida 5 ta yulduz — bosilgan baho bilan oyna ochiladi.
    expect(find.text('Qabul qanday o‘tdi? Baho bering'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('4 yulduz'));
    await t.pumpAndSettle();
    expect(find.text('Juda yaxshi'), findsOneWidget);
    final sheetStars = find.descendant(of: find.byType(BottomSheet), matching: find.byIcon(CupertinoIcons.star_fill));
    expect(sheetStars, findsNWidgets(4));
    await t.tap(find.descendant(of: find.byType(BottomSheet), matching: find.byIcon(CupertinoIcons.star)).first);
    await t.pumpAndSettle();
    expect(find.text('A’lo'), findsOneWidget);
  });

  testWidgets('Retsept: haqiqiy QR, dori yorliqlari, soxta muddat yo‘q', (t) async {
    await _open(t, const PrescriptionScreen({
      'code': 'RX-A4394971',
      'diagnosis': 'ORK',
      'createdAt': '2026-08-18T09:00:00.000Z',
      'instructions': 'Ko‘p suyuqlik iching',
      'doctor': {'firstName': 'Zaxiriddin', 'lastName': 'Sultanov'},
      'medications': [{'name': 'Klamok', 'dosage': '375 mg', 'frequency': 'Kuniga 2 mahal', 'duration': '10 kun'}],
    }));
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('RX-A4394971'), findsOneWidget);
    for (final s in ['Doza', '375 mg', 'Qabul qilish', 'Kuniga 2 mahal', 'Davomiyligi', '10 kun', 'Nusxalash']) {
      expect(find.text(s), findsOneWidget);
    }
    expect(find.text('Muddati o‘tgan'), findsNothing);
    await t.tap(find.byType(QrImageView));
    await t.pumpAndSettle();
    expect(find.byType(QrImageView), findsNWidgets(2));
    expect(find.text('Dorixona xodimiga ko‘rsating'), findsOneWidget);
  });

  testWidgets('Bosh sahifa xizmatlar qatori: 4 ta asosiy xizmat', (t) async {
    await _open(t, const HomeServicesRow());
    for (final title in ['Tibbiy xizmatlar', 'Hamshiralar', 'Market', 'Dorilar']) {
      expect(find.text(title), findsOneWidget);
    }
    expect(find.text('Shifokor obunasi'), findsNothing);
  });

  testWidgets('Jonli navbat: faqat jonli shifokorlar, kuzatish tugmasi', (t) async {
    await _open(t, const LiveQueueScreen());
    final live = doctors.where((d) => d.live).toList();
    expect(live, isNotEmpty);
    expect(find.text(live.first.name.replaceFirst('Dr. ', '')), findsOneWidget);
    for (final d in doctors.where((d) => !d.live)) {
      expect(find.text(d.name.replaceFirst('Dr. ', '')), findsNothing);
    }
    await t.tap(find.byIcon(CupertinoIcons.bell).first);
    await t.pump();
    expect(queueWatch.isFollowing(live.first.id), isTrue);
    queueWatch.clear();
    await t.pumpWidget(const SizedBox()); // ekran taymerlari to'xtasin
    await t.pump(const Duration(seconds: 5)); // toast taymeri tugasin
  });

  test('Kuzatuvchi: yangi raqam chaqirilganda xabar beradi, eski raqamda — yo‘q', () async {
    final d = doctors.firstWhere((d) => d.live);
    final start = d.current;
    final got = <String>[];
    queueWatch.onNotify = (title, body) => got.add('$title|$body');
    await queueWatch.follow((await QueueWatcher.fetch(d.id))!, ticket: start + 2);

    await queueWatch.poll();
    expect(got, isEmpty);

    d.current = start + 1;
    await queueWatch.poll();
    expect(got.single, contains('№${start + 1}'));
    expect(got.single, contains('Keyingi navbat sizniki'));

    d.current = start + 2;
    await queueWatch.poll();
    expect(got.last, contains('Navbatingiz keldi'));

    // Raqam o'tib ketgach — faqat chaqiruv xabari, "navbatingiz keldi" takrorlanmaydi.
    d.current = start + 3;
    await queueWatch.poll();
    expect(got.last, isNot(contains('Navbatingiz keldi')));
    expect(queueWatch.ticketOf(d.id), isNull);

    // Ilova qayta ochilganda (oldingi raqam noma'lum) o'tib ketgan raqam ham tozalanadi.
    await queueWatch.setTicket(d.id, start + 1);
    await queueWatch.poll();
    expect(queueWatch.ticketOf(d.id), isNull);
    d.current = start;
  });

  testWidgets('Click karta oynasi: karta → SMS → to‘landi (demo)', (t) async {
    bool? paid;
    await _open(t, Builder(builder: (context) => Center(child: CupertinoButton(
      child: const Text('pay'),
      onPressed: () async => paid = await payWithClickCard(context, target: 'appointment', id: 'a1', amount: 250000, title: 'Aziz Karimov'),
    ))));
    await t.tap(find.text('pay'));
    await t.pumpAndSettle();
    expect(find.text('250 000 so‘m'), findsOneWidget);
    expect(find.text('Aziz Karimov'), findsOneWidget);

    final fields = find.byType(CupertinoTextField);
    await t.enterText(fields.at(0), '8600123412341234');
    await t.enterText(fields.at(1), '0528');
    await t.pump();
    expect(find.text('8600 1234 1234 1234'), findsOneWidget);
    expect(find.text('05/28'), findsWidgets);
    expect(find.text('UZCARD'), findsOneWidget);

    await t.tap(find.text('SMS kod olish'));
    await t.pumpAndSettle();
    expect(find.textContaining('yuborildi'), findsOneWidget);

    await t.enterText(find.byType(CupertinoTextField), '222222');
    await t.pump();
    await t.tap(find.textContaining('To‘lash'));
    await t.pumpAndSettle();
    expect(find.text('SMS kod noto‘g‘ri'), findsOneWidget);

    await t.enterText(find.byType(CupertinoTextField), '111111');
    await t.pump();
    await t.tap(find.textContaining('To‘lash'));
    await t.pumpAndSettle();
    expect(find.text('To‘lov qabul qilindi'), findsOneWidget);
    await t.tap(find.text('Tayyor'));
    await t.pumpAndSettle();
    expect(paid, isTrue);
  });

  testWidgets('Farzand sahifasi: ma’lumotlar, yosh, JSHSHIR yashirilgan', (t) async {
    final born = DateTime.now().subtract(const Duration(days: 365 * 6 + 30));
    final iso = '${born.year}-${born.month.toString().padLeft(2, '0')}-${born.day.toString().padLeft(2, '0')}';
    await _open(t, ChildScreen({'id': 'c1', 'firstName': 'Madina', 'lastName': 'Xaydarova', 'fatherName': 'Saydullo', 'birthDate': iso, 'pnfl': '12345678901234'}));
    await t.pumpAndSettle();
    expect(find.text('Madina Xaydarova'), findsOneWidget);
    expect(find.text('6 yosh'), findsOneWidget);
    expect(find.text('Saydullo'), findsOneWidget);
    expect(find.text('1234 •••• 1234'), findsOneWidget);
    expect(find.text('Hali qabul yo‘q'), findsOneWidget);
  });

  test('Sana yordamchilari', () {
    expect(dotsToIso('12.04.1995'), '1995-04-12');
    expect(dotsToIso('31.02.2000'), isNull);
    expect(isoToDots('1995-04-12T00:00:00.000Z'), '12.04.1995');
  });

  testWidgets('Yordam: savol ochiladi, murojaat yuboriladi (demo)', (t) async {
    await _open(t, const HelpScreen());
    await t.pumpAndSettle();
    await t.tap(find.text('Qanday to‘lash mumkin?'));
    await t.pumpAndSettle();
    expect(find.textContaining('Uzcard/Humo'), findsOneWidget);

    await t.tap(find.text('Murojaat yozish'));
    await t.pumpAndSettle();
    await t.tap(find.text('To‘lov').last);
    await t.enterText(find.byType(CupertinoTextField).last, 'Click to‘lovi o‘tmadi');
    await t.pump();
    await t.tap(find.text('Yuborish'));
    await t.pumpAndSettle();
    expect(find.text('Click to‘lovi o‘tmadi'), findsOneWidget);
    expect(find.textContaining('Javob shu yerda'), findsOneWidget);
  });

  testWidgets('Navbat olish oqimi (demo): vaqt → to‘lov → chipta', (t) async {
    appState.isPlus = false;
    final d = doctors.firstWhere((x) => !x.plus);
    await _open(t, DoctorScreen(d));
    await t.pumpAndSettle();
    await t.tap(find.text('Navbat olish'));
    await t.pumpAndSettle();
    expect(find.text('Qachon kelasiz?'), findsOneWidget);
    await t.tap(find.text('Ertaga'));
    await t.pumpAndSettle();
    await t.tap(find.text('11:00'));
    await t.pump();
    expect(find.textContaining('Ertaga, 11:00'), findsOneWidget);
    await t.tap(find.text('Davom etish'));
    await t.pumpAndSettle();
    expect(find.text('Qanday to‘laysiz?'), findsOneWidget);
    await t.tap(find.text('Navbatni tasdiqlash'));
    await t.pumpAndSettle();
    expect(find.text('Navbat olindi'), findsOneWidget);
    expect(find.textContaining('№'), findsWidgets);
    expect(t.takeException(), isNull);
  });

  test('Raqam maskasi: +9989******67', () {
    expect(maskPhone('+998901234567'), '+9989******67');
  });

  testWidgets('OTP: maskali raqam, xato kod silkinadi, to‘g‘ri kod yashil', (t) async {
    await _open(t, const OtpScreen(phone: '90 123 45 67', e164: '+998901234567', isNew: true));
    expect(find.text('+998 90 123 45 67'), findsOneWidget);
    expect(find.text('SMS orqali kelgan kodni kiriting'), findsOneWidget);
    expect(find.text('Kod yuborildi'), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is TextField && (w.autofillHints?.contains(AutofillHints.oneTimeCode) ?? false)), findsOneWidget);

    await t.enterText(find.byType(TextField), '000000');
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Kod noto‘g‘ri'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 400));
    expect((t.widget<TextField>(find.byType(TextField))).controller!.text, isEmpty);

    await t.enterText(find.byType(TextField), '123456');
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Kod tasdiqlandi'), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  testWidgets('OTP kompyuterda: raqam klaviaturasi ko‘rinadi, telefonda — yo‘q', (t) async {
    await _open(t, const OtpScreen(phone: '90 123 45 67', e164: '+998901234567', isNew: true));
    expect(find.byType(Keypad), findsNothing); // test muhiti — Android

    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await _open(t, const OtpScreen(phone: '90 123 45 67', e164: '+998901234567', isNew: true));
    expect(find.byType(Keypad), findsOneWidget);
    for (final k in ['0', '0', '0', '0', '0', '0']) {
      await t.tap(find.descendant(of: find.byType(Keypad), matching: find.text(k)));
    }
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Kod noto‘g‘ri'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 400));
    debugDefaultTargetPlatformOverride = null;
  });
}
