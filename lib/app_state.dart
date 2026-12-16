import 'dart:async';
import 'package:flutter/material.dart';
import 'data.dart';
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
  bool promoShown = false;
  bool notifyNear = true;
  bool notifyPlus = true;
  int tab = 0;
  String doctorFilter = 'Hammasi';
  Ticket? ticket = Ticket(doctors[0], 14, 'Bugun, 15:10');
  final members = <Member>[
    Member('S', 'Siz', 'Sardor Rahimov', kYellow),
    Member('A', 'Ali', '6 yosh', const Color(0xFFFFD94D)),
    Member('Z', 'Zahro', '3 yosh', const Color(0xFFE8DCB0)),
  ];

  /// API'dan olingan JWT (Bearer). Hozircha faqat xotirada — ilova yopilsa qayta kiriladi.
  String? accessToken;

  /// API javobidagi foydalanuvchi ma'lumotlari bilan kirish.
  void signIn(String token, Map<String, dynamic> user) => set(() {
        accessToken = token;
        final f = user['firstName']?.toString() ?? '';
        if (f.isNotEmpty) firstName = f;
        lastName = user['lastName']?.toString() ?? '';
        final p = (user['phone']?.toString() ?? '').replaceAll(RegExp(r'\D'), '');
        if (p.length >= 9) phone = p.substring(p.length - 9);
        members.first = Member(firstName.isEmpty ? 'S' : firstName[0].toUpperCase(), 'Siz', '$firstName $lastName'.trim(), kYellow);
      });

  void signOut() => set(() {
        accessToken = null;
        tab = 0;
        promoShown = false;
      });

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
