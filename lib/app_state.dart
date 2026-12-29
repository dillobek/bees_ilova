import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';
import 'data.dart';
import 'queue_watch.dart';
import 'theme.dart';

class Ticket {
  Ticket(this.doctor, this.number, this.time) : startAhead = number - doctor.current;
  final Doctor doctor;
  final int number;
  final String time;
  final int startAhead; // navbat olingan paytda oldindagilar soni
  int get ahead => number - doctor.current;
  double get progress => startAhead <= 0 ? 1 : (1 - ahead / (startAhead + 1)).clamp(0.0, 1.0);
}

/// Ilova holati (demo). Jonli navbat har 20 soniyada bir qadam oldinga siljiydi.
class AppState extends ChangeNotifier {
  AppState() {
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => _tick());
  }

  late final Timer _timer;
  ThemeMode themeMode = ThemeMode.light;
  String lang = 'UZ';
  String phone = '';
  String firstName = 'Sardor';
  String lastName = 'Rahimov';
  bool isPlus = false;
  /// Faol obunadagi a'zolar soni (serverdan). null — hali ma'lum emas.
  int? plusPersons;
  /// Bee's Plus narxi: serverdan keladi (GET /bees-plus/pricing), kelmaguncha standart qiymat.
  int plusPrice = 350000;
  /// Serverdagi faol Bee's Plus paketi (ariza shu paketga yuboriladi).
  String? plusPlanId;
  /// Sotuvdagi muddatlar: (oy, bir kishi uchun butun muddat narxi). plus.bees.uz panelida belgilanadi.
  List<(int, int)> plusTiers = const [(1, 350000), (3, 990000), (6, 1890000), (12, 3500000)];
  bool promoShown = false;
  bool notifyNear = true;
  bool notifyPlus = true;
  int tab = 0;
  int visitRevision = 0;
  String doctorFilter = 'Hammasi';
  Ticket? ticket = Ticket(doctors[0], 14, 'Bugun, 15:10');
  final members = <Member>[
    Member('S', 'Siz', 'Sardor Rahimov', kYellow),
    Member('A', 'Ali', '6 yosh', const Color(0xFFFFD94D)),
    Member('Z', 'Zahro', '3 yosh', const Color(0xFFE8DCB0)),
  ];

  /// API'dan olingan JWT (Bearer). Hozircha faqat xotirada — ilova yopilsa qayta kiriladi.
  String? accessToken;
  String? userId;
  Future<List<Map<String, dynamic>>>? _doctorCatalog;

  String tr(String uz, String ru, String en) => switch (lang) {
    'RU' => ru,
    'EN' => en,
    _ => uz,
  };

  /// Keshni tozalash (masalan, testlar orasida).
  void clearCaches() => _doctorCatalog = null;

  Future<List<Map<String, dynamic>>> doctorCatalog({bool refresh = false}) =>
      refresh ? (_doctorCatalog = api.list('/doctors')) : (_doctorCatalog ??= api.list('/doctors'));

  /// API javobidagi foydalanuvchi ma'lumotlari bilan kirish.
  void signIn(String token, Map<String, dynamic> user) => set(() {
        accessToken = token;
        userId = user['id']?.toString();
        ticket = null;
        if (members.length > 1) members.removeRange(1, members.length);
        final f = user['firstName']?.toString() ?? '';
        if (f.isNotEmpty) firstName = f;
        lastName = user['lastName']?.toString() ?? '';
        final p = (user['phone']?.toString() ?? '').replaceAll(RegExp(r'\D'), '');
        if (p.length >= 9) phone = p.substring(p.length - 9);
        members.first = Member(firstName.isEmpty ? 'S' : firstName[0].toUpperCase(), 'Siz', '$firstName $lastName'.trim(), kYellow);
        saveSession();
      });

  void signOut() {
    queueWatch.clear();
    set(() {
      accessToken = null;
      userId = null;
      tab = 0;
      promoShown = false;
      isPlus = false;
      _doctorCatalog = null;
    });
    SharedPreferences.getInstance().then((p) => p.remove(_sessionKey)).ignore();
  }

  static const _sessionKey = 'bees.session';

  /// Kirgandan keyin sessiya saqlanadi — sahifa yangilansa yoki ilova qayta ochilsa qayta kirish shart emas.
  Future<void> saveSession() async {
    if (accessToken == null) return;
    final p = await SharedPreferences.getInstance();
    await p.setString(_sessionKey, jsonEncode({
      'token': accessToken,
      'id': userId,
      'firstName': firstName,
      'lastName': lastName,
      'phone': phone,
      'lang': lang,
      'dark': themeMode == ThemeMode.dark,
    }));
  }

  /// Ilova ochilganda saqlangan sessiyani tiklaydi. Sessiya bo'lsa true.
  Future<bool> restoreSession() async {
    if (!apiEnabled) return false;
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_sessionKey);
      if (raw == null) return false;
      final m = jsonDecode(raw) as Map<String, dynamic>;
      if (m['token'] == null || m['id'] == null) return false;
      accessToken = m['token'] as String;
      userId = m['id'] as String;
      firstName = (m['firstName'] ?? '') as String;
      lastName = (m['lastName'] ?? '') as String;
      phone = (m['phone'] ?? '') as String;
      lang = (m['lang'] ?? lang) as String;
      if (m['dark'] == true) themeMode = ThemeMode.dark;
      ticket = null;
      // Demo oila a'zolari o'rniga — faqat foydalanuvchining o'zi (signIn bilan bir xil).
      if (members.length > 1) members.removeRange(1, members.length);
      members.first = Member(firstName.isEmpty ? 'S' : firstName[0].toUpperCase(), 'Siz', '$firstName $lastName'.trim(), kYellow);
      return true;
    } catch (_) {
      return false;
    }
  }

  int get plusCount => members.where((m) => m.selected).length;
  int get plusTotal => plusCount * plusPrice;

  void _tick() {
    for (final d in doctors) {
      if (!d.live) continue;
      final t = ticket;
      // Sizning navbatingizga yetganda shifokor to'xtab turadi (demo).
      if (t != null && t.doctor == d && d.current >= t.number) continue;
      if (d.waiting > 0) {
        d.current++;
        d.waiting--;
      } else {
        d.waiting = 3; // yangi bemorlar keladi
      }
    }
    notifyListeners();
  }

  /// Plus narxini serverdan yangilaydi; internet bo'lmasa oldingi qiymat qoladi.
  Future<void> loadPlusPrice() async {
    if (!apiEnabled) return;
    try {
      final r = await api.getMap('/bees-plus/pricing');
      final p = (r['pricePerPerson'] as num?)?.toInt();
      final id = r['available'] == false ? null : r['planId']?.toString();
      final tiers = <(int, int)>[
        for (final t in (r['tiers'] as List? ?? const []))
          if (t is Map && (t['months'] as num?) != null && (t['price'] as num?) != null) ((t['months'] as num).toInt(), (t['price'] as num).toInt()),
      ];
      // Eski server javobida muddatlar yo'q — faqat oylik narx.
      final nextTiers = tiers.isNotEmpty ? tiers : (p != null && p > 0 ? [(1, p)] : plusTiers);
      set(() {
        if (p != null && p > 0) plusPrice = p;
        plusPlanId = id;
        plusTiers = nextTiers;
      });
    } catch (_) {}
  }

  /// Foydalanuvchining Bee's Plus obunasi faolmi (server: /users/:id/bees-plus/status).
  Future<void> loadPlusStatus() async {
    final uid = userId, token = accessToken;
    if (!apiEnabled || uid == null || token == null) return;
    try {
      final r = await api.getMap('/users/${Uri.encodeComponent(uid)}/bees-plus/status', token: token);
      final active = r['active'] == true;
      final persons = ((r['purchase'] as Map?)?['numberOfPersons'] as num?)?.toInt();
      set(() {
        isPlus = active;
        plusPersons = active ? persons : null;
      });
    } catch (_) {}
  }

  void set(void Function() fn) {
    fn();
    notifyListeners();
  }

  void goTab(int i, {String? filter}) => set(() {
        tab = i;
        if (filter != null) doctorFilter = filter;
      });

  Ticket book(Doctor d, String time) {
    final t = Ticket(d, d.current + d.waiting + 1, time);
    set(() {
      d.waiting++;
      ticket = t;
    });
    return t;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }
}

final appState = AppState();
