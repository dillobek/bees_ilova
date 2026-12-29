import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';
import 'app_state.dart';
import 'data.dart';
import 'notify/notify.dart';

/// Bitta shifokorning bugungi jonli navbati — API `GET /queue/doctors/:id` javobi bilan bir xil shakl.
class LiveQueue {
  LiveQueue(this.json);
  final Map<String, dynamic> json;

  Map<String, dynamic> get doctor => (json['doctor'] as Map?)?.cast<String, dynamic>() ?? const {};
  String get doctorId => doctor['id'].toString();
  String get name => [doctor['firstName'], doctor['lastName']].whereType<String>().where((s) => s.isNotEmpty).join(' ');
  String? get room => doctor['room']?.toString();
  int get current => (json['current'] as num?)?.toInt() ?? 0;
  int get waiting => (json['waiting'] as num?)?.toInt() ?? 0;
  int? get next => (json['next'] as num?)?.toInt();
  bool get active => json['active'] == true;
}

/// Kuzatilayotgan shifokorlar navbatini tekshirib turadi va har yangi raqam chaqirilganda xabar beradi:
/// ilova ichida banner + (web'da, ruxsat bo'lsa) brauzer bildirishnomasi.
/// Mobil ilova yopiq bo'lganda xabar uchun server push (FCM) kerak — bu alohida bosqich.
class QueueWatcher extends ChangeNotifier {
  static const _key = 'bees.queueFollow';
  static const interval = Duration(seconds: 12);

  /// doctorId → {name, room, ticket}
  final Map<String, Map<String, dynamic>> follows = {};
  final Map<String, LiveQueue> latest = {};
  final Map<String, int> _lastCurrent = {};
  Timer? _timer;

  /// Ilova ichidagi banner (main.dart o'rnatadi).
  void Function(String title, String body)? onNotify;

  bool isFollowing(String id) => follows.containsKey(id);
  int? ticketOf(String id) => (follows[id]?['ticket'] as num?)?.toInt();

  Future<void> restore() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      if (raw == null) return;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      // Kuzatuv faqat bugun uchun: kecha yozilganlar tozalanadi.
      if (data['day'] != _today()) return;
      (data['follows'] as Map).forEach((k, v) => follows[k.toString()] = Map<String, dynamic>.from(v as Map));
      _ensureTimer();
      unawaited(poll());
    } catch (_) {}
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    if (follows.isEmpty) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(_key, jsonEncode({'day': _today(), 'follows': follows}));
    }
  }

  Future<void> follow(LiveQueue q, {int? ticket}) async {
    follows[q.doctorId] = {'name': q.name, 'room': q.room, 'ticket': ticket};
    latest[q.doctorId] = q;
    _lastCurrent[q.doctorId] = q.current;
    notifyListeners();
    unawaited(requestSystemNotifications());
    _ensureTimer();
    await _save();
  }

  Future<void> setTicket(String id, int? ticket) async {
    if (!follows.containsKey(id)) return;
    follows[id]!['ticket'] = ticket;
    notifyListeners();
    await _save();
  }

  Future<void> unfollow(String id) async {
    follows.remove(id);
    _lastCurrent.remove(id);
    notifyListeners();
    _ensureTimer();
    await _save();
  }

  void clear() {
    follows.clear();
    latest.clear();
    _lastCurrent.clear();
    _ensureTimer();
    unawaited(_save());
    notifyListeners();
  }

  void _ensureTimer() {
    if (follows.isEmpty) {
      _timer?.cancel();
      _timer = null;
    } else {
      _timer ??= Timer.periodic(interval, (_) => poll());
    }
  }

  /// Kuzatilayotgan har bir shifokor holatini yangilaydi; raqam oshgan bo'lsa xabar beradi.
  Future<void> poll() async {
    for (final id in follows.keys.toList()) {
      final q = await fetch(id);
      if (q == null || !follows.containsKey(id)) continue;
      latest[id] = q;
      final prev = _lastCurrent[id];
      if (prev != null && q.current > prev) _announce(id, q);
      _lastCurrent[id] = q.current;
      // Ilova yopiq turganda raqam o'tib ketgan bo'lsa ham tozalaymiz.
      final ticket = ticketOf(id);
      if (ticket != null && ticket < q.current) unawaited(setTicket(id, null));
    }
    notifyListeners();
  }

  void _announce(String id, LiveQueue q) {
    var ticket = ticketOf(id);
    // Raqam o'tib ketgan bo'lsa, endi u haqida eslatmaymiz (faqat chaqiruvlar haqida).
    if (ticket != null && ticket < q.current) {
      ticket = null;
      unawaited(setTicket(id, null));
    }
    final room = q.room ?? follows[id]?['room']?.toString();
    final title = appState.tr('Navbat №${q.current} chaqirildi', 'Вызван номер №${q.current}', 'Number ${q.current} called');
    final lines = [
      [q.name.isNotEmpty ? q.name : follows[id]?['name']?.toString() ?? '', if (room != null && room.isNotEmpty) appState.tr('Xona $room', 'Кабинет $room', 'Room $room')].where((s) => s.isNotEmpty).join(' · '),
      if (ticket != null) _ticketLine(ticket - q.current),
    ];
    final body = lines.where((s) => s.isNotEmpty).join('\n');
    onNotify?.call(title, body);
    showSystemNotification(title, body, tag: 'queue-$id');
  }

  static String _ticketLine(int left) => left <= 0
      ? appState.tr('Navbatingiz keldi — xonaga kiring!', 'Ваша очередь — проходите!', 'Your turn — please go in!')
      : left == 1
          ? appState.tr('Keyingi navbat sizniki', 'Следующий — вы', 'You are next')
          : appState.tr('Sizdan oldin $left ta navbat', 'Перед вами $left', '$left ahead of you');

  static String _today() => DateTime.now().toUtc().add(const Duration(hours: 5)).toIso8601String().substring(0, 10);

  // ─── Ma'lumot manbai: API yoki demo ────────────────

  static Future<LiveQueue?> fetch(String id) async {
    if (!apiEnabled) {
      final d = doctors.where((d) => d.id == id).firstOrNull;
      return d == null ? null : _demo(d);
    }
    try {
      return LiveQueue(await api.getMap('/queue/doctors/${Uri.encodeComponent(id)}'));
    } catch (_) {
      return null;
    }
  }

  /// Jonli navbati ulangan shifokorlar (faollari birinchi).
  static Future<List<LiveQueue>> liveList() async {
    if (!apiEnabled) return [for (final d in doctors.where((d) => d.live)) _demo(d)];
    return (await api.list('/queue/live')).map(LiveQueue.new).toList();
  }

  static LiveQueue _demo(Doctor d) => LiveQueue({
        'doctor': {
          'id': d.id,
          'firstName': d.name.replaceFirst('Dr. ', ''),
          'lastName': '',
          'room': '12',
          'specialty': {'nameUz': d.spec, 'nameRu': d.spec},
        },
        'active': d.live,
        'current': d.current,
        'next': d.current + 1,
        'waiting': d.waiting,
      });
}

final queueWatch = QueueWatcher();
