import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../api.dart';
import '../app_state.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'booking.dart';
import 'reviews.dart' show openReviewSheet;
import 'click_pay.dart';
import 'record_detail.dart';
import 'records.dart' show push;

String tr(String uz, String ru, String en) => appState.tr(uz, ru, en);

String _localized(Object? value) {
  if (value is! Map) return '';
  final uz = value['nameUz']?.toString() ?? '';
  final ru = value['nameRu']?.toString() ?? '';
  return appState.lang == 'RU' && ru.isNotEmpty
      ? ru
      : uz.isNotEmpty
          ? uz
          : ru;
}

// ─── Sana yordamchilari (Toshkent vaqti) ────────────

DateTime _tashkentNow() => DateTime.now().toUtc().add(const Duration(hours: 5));
String _dayKey(DateTime d) => d.toIso8601String().substring(0, 10);

const _monthsUz = ['yanvar', 'fevral', 'mart', 'aprel', 'may', 'iyun', 'iyul', 'avgust', 'sentabr', 'oktabr', 'noyabr', 'dekabr'];
const _monthsRu = ['января', 'февраля', 'марта', 'апреля', 'мая', 'июня', 'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря'];
const _monthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String _weekdayShort(DateTime d) => (switch (appState.lang) {
      'RU' => const ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'],
      'EN' => const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
      _ => const ['Du', 'Se', 'Ch', 'Pa', 'Ju', 'Sh', 'Ya'],
    })[d.weekday - 1];

/// "Bugun", "Ertaga" yoki "18-dekabr" / "18 декабря" / "Dec 18".
String fmtDay(Object? iso, {bool relative = true}) {
  final key = iso?.toString().split('T').first ?? '';
  final d = DateTime.tryParse(key);
  if (d == null) return key;
  final today = _dayKey(_tashkentNow());
  if (relative && key == today) return tr('Bugun', 'Сегодня', 'Today');
  if (relative && key == _dayKey(DateTime.parse(today).add(const Duration(days: 1)))) return tr('Ertaga', 'Завтра', 'Tomorrow');
  final day = switch (appState.lang) {
    'RU' => '${d.day} ${_monthsRu[d.month - 1]}',
    'EN' => '${_monthsEn[d.month - 1]} ${d.day}',
    _ => '${d.day}-${_monthsUz[d.month - 1]}',
  };
  // Boshqa yil bo'lsa yil ham yoziladi (masalan, o'tgan yilgi retsept).
  return d.year == int.parse(today.substring(0, 4)) ? day : '$day ${d.year}';
}

String _som(num v) => "${money(v.toInt())} ${tr('so‘m', 'сум', 'UZS')}";

String _initials(String name) => name.split(' ').where((s) => s.isNotEmpty).take(2).map((s) => s.characters.first).join().toUpperCase();

// ─── Holat belgisi ──────────────────────────────────

String visitStatus(Object? status) => switch (status) {
      'PENDING' => tr('Tasdiqlash kutilmoqda', 'Ожидает подтверждения', 'Awaiting approval'),
      'ACCEPTED' => tr('Tasdiqlangan', 'Подтверждена', 'Confirmed'),
      'COMPLETED' => tr('Yakunlangan', 'Завершена', 'Completed'),
      'CANCELLED' => tr('Bekor qilingan', 'Отменена', 'Cancelled'),
      'NO_SHOW' => tr('Qabulga kelmagan', 'Неявка', 'No show'),
      'PAYMENT_PENDING' => tr('To‘lov kutilmoqda', 'Ожидает оплаты', 'Awaiting payment'),
      _ => '',
    };

class StatusPill extends StatelessWidget {
  const StatusPill(this.status);
  final Object? status;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final (fg, bg) = switch (status) {
      'ACCEPTED' || 'COMPLETED' => (c.ok, c.okBg),
      'PENDING' || 'PAYMENT_PENDING' => (c.warn, c.warnBg),
      'CANCELLED' || 'NO_SHOW' => (c.danger, c.danger.withValues(alpha: .1)),
      _ => (c.muted, c.fill),
    };
    // Kartadagi qisqa yorliq (to'liq matn visitStatus'da).
    final label = switch (status) {
      'PENDING' => tr('Kutilmoqda', 'Ожидает', 'Pending'),
      'PAYMENT_PENDING' => tr('To‘lov kutilmoqda', 'Ждёт оплаты', 'Unpaid'),
      _ => visitStatus(status),
    };
    if (label.isEmpty) return const SizedBox();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(100)),
      child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: fg)),
    );
  }
}

// ─── Bemor ro'yxatlari: navbatlar, retseptlar, hujjatlar ──

class LivePatientList extends StatefulWidget {
  const LivePatientList({super.key, required this.title, required this.resource, this.page = false});
  final String title;
  final String resource;
  final bool page;

  @override
  State<LivePatientList> createState() => _LivePatientListState();
}

class _LivePatientListState extends State<LivePatientList> {
  late Future<List<Map<String, dynamic>>> records = _load();
  int section = 0;

  bool get isVisits => widget.resource == 'appointments';

  bool _active(Map<String, dynamic> item) {
    final day = item['date'].toString().split('T').first;
    return day.compareTo(_dayKey(_tashkentNow())) >= 0 && ['PENDING', 'ACCEPTED', 'PAYMENT_PENDING'].contains(item['status']);
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final id = appState.userId;
    final token = appState.accessToken;
    if (id == null || token == null) return [];
    return api.list('/users/${Uri.encodeComponent(id)}/${widget.resource}', token: token);
  }

  Future<void> _reload() async {
    setState(() { records = _load(); });
    try {
      await records;
    } catch (_) {}
  }

  Future<void> _cancel(Map<String, dynamic> item) async {
    // Oldindan to'langan (Click/BeCoin) summa kartaga emas, BeCoin hamyonga qaytadi.
    final paid = item['paymentStatus'] == 'PAID' && item['paidAmount'] is num && (item['paidAmount'] as num) > 0;
    final refund = paid ? _som(item['paidAmount'] as num) : '';
    final ok = await iosConfirm(
      context,
      title: tr('Navbatni bekor qilasizmi?', 'Отменить запись?', 'Cancel appointment?'),
      message: '${_name(item['doctor'] as Map<String, dynamic>? ?? {})}\n${fmtDay(item['date'])} · ${item['startTime'] ?? ''}'
          '${paid ? '\n\n${tr('$refund BeCoin hamyoningizga qaytadi.', '$refund вернётся на кошелёк BeCoin.', '$refund will be returned to your BeCoin wallet.')}' : ''}',
      confirm: tr('Bekor qilish', 'Отменить', 'Cancel visit'),
      cancel: tr('Yo‘q', 'Нет', 'Keep'),
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await api.put('/users/${Uri.encodeComponent(appState.userId!)}/appointments/${Uri.encodeComponent(item['id'].toString())}/cancel', token: appState.accessToken);
      if (!mounted) return;
      toast(context, paid
          ? tr('Bekor qilindi · $refund BeCoin’ga qaytdi', 'Отменено · $refund вернулись на BeCoin', 'Cancelled · $refund returned to BeCoin')
          : tr('Navbat bekor qilindi', 'Запись отменена', 'Appointment cancelled'));
      // Profil ko'rsatkichlari ham yangilansin (ro'yxat ham shu kalit bilan qayta yuklanadi).
      appState.set(() => appState.visitRevision++);
      _reload();
    } catch (e) {
      if (mounted) toast(context, e.toString());
    }
  }

  Future<void> _payClick(Map<String, dynamic> item) async {
    if (await payVisitWithClick(context, item)) {
      appState.set(() => appState.visitRevision++);
      _reload();
    }
  }

  /// Faol navbat — qora karta; o'tgan — ixcham oq qator.
  Widget _visitCard(Map<String, dynamic> item) {
    final c = context.c;
    final doctor = item['doctor'] is Map<String, dynamic> ? item['doctor'] as Map<String, dynamic> : <String, dynamic>{};
    final name = _name(doctor);
    final clinic = _localized(doctor['clinic']);
    final spec = _localized(doctor['specialty']);
    final room = doctor['room']?.toString() ?? '';
    final status = item['status'];
    if (!_active(item)) {
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(20)),
        child: Row(children: [
          Avatar(_initials(name), size: 46, radius: 15, photo: doctorPhoto(doctor['photo'])),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, letterSpacing: -.3)),
              Text([fmtDay(item['date'], relative: false), if (item['startTime'] != null) item['startTime'].toString(), if (spec.isNotEmpty) spec].join(' · '),
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: c.muted)),
            ]),
          ),
          const SizedBox(width: 8),
          if (status == 'COMPLETED' && (item['doctorId'] ?? doctor['id']) != null)
            // Yakunlangan qabul — bir bosishda baholash.
            Tap(
              radius: 12,
              color: const Color(0xFFFFF6D6),
              onTap: () => openReviewSheet(context, doctorId: (item['doctorId'] ?? doctor['id']).toString(), doctorName: name),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(CupertinoIcons.star_fill, size: 14, color: Color(0xFFFF9F0A)),
                  const SizedBox(width: 4),
                  Text(tr('Baholash', 'Оценить', 'Rate'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF8A6400))),
                ]),
              ),
            )
          else
            StatusPill(status),
        ]),
      );
    }
    final accepted = status == 'ACCEPTED';
    final unpaid = status == 'PAYMENT_PENDING';
    final when = '${fmtDay(item['date']).toUpperCase()} · ${item['startTime'] ?? ''}';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: kInk, borderRadius: BorderRadius.circular(26)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(width: 7, height: 7, decoration: BoxDecoration(shape: BoxShape.circle, color: accepted ? kLiveGreen : kYellow)),
                const SizedBox(width: 6),
                Flexible(child: Text(when, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: .3, color: accepted ? kLiveGreen : kYellow))),
              ]),
              const SizedBox(height: 4),
              Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white)),
              Text([spec, clinic].where((s) => s.isNotEmpty).join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: Color(0xFFA8A8A0))),
            ]),
          ),
          if (room.isNotEmpty) ...[
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(tr('Xona', 'Кабинет', 'Room'), style: const TextStyle(fontSize: 12, color: Color(0xFFA8A8A0))),
              Text(room, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -1, height: 1.1, color: kYellow)),
            ]),
          ],
        ]),
        const SizedBox(height: 12),
        Text(
          switch (status) {
            'ACCEPTED' => tr('Tasdiqlangan · o‘z vaqtida keling', 'Подтверждена · приходите вовремя', 'Confirmed · please arrive on time'),
            'PAYMENT_PENDING' => tr('To‘lov kutilmoqda · 20 daqiqa ichida to‘lang', 'Ожидает оплаты · оплатите за 20 минут', 'Awaiting payment · pay within 20 minutes'),
            _ => tr('Tasdiqlash kutilmoqda · shifokor tasdiqlagach kuchga kiradi', 'Ожидает подтверждения врача', 'Awaiting the doctor’s approval'),
          },
          style: const TextStyle(fontSize: 12.5, color: Color(0xFFD9D7CF)),
        ),
        const SizedBox(height: 14),
        Row(children: [
          if (unpaid) ...[
            Expanded(
              child: SizedBox(
                height: 42,
                child: Tap(
                  radius: 13,
                  color: kYellow,
                  onTap: () => _payClick(item),
                  child: Center(child: Text(tr('Click orqali to‘lash', 'Оплатить через Click', 'Pay with Click'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kInk))),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            flex: unpaid ? 0 : 1,
            child: SizedBox(
              height: 42,
              child: Tap(
                radius: 13,
                color: const Color(0xFF262626),
                onTap: () => _cancel(item),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Center(child: Text(tr('Bekor qilish', 'Отменить', 'Cancel'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white))),
                ),
              ),
            ),
          ),
        ]),
      ]),
    );
  }

  /// Retsept yoki hujjat qatori.
  Widget _recordRow(Map<String, dynamic> item) {
    final prescription = widget.resource == 'prescriptions';
    final doctor = item['doctor'] is Map<String, dynamic> ? item['doctor'] as Map<String, dynamic> : null;
    final title = prescription
        ? (item['diagnosis'] ?? item['code'] ?? tr('Retsept', 'Рецепт', 'Prescription')).toString()
        : (item['title'] ?? item['description'] ?? _localized(item['clinic'])).toString();
    final meds = item['medications'] is List ? (item['medications'] as List).length : 0;
    final sub = [
      if (doctor != null) _name(doctor) else if (_localized(item['clinic']).isNotEmpty) _localized(item['clinic']),
      if (item['date'] != null || item['createdAt'] != null) fmtDay(item['date'] ?? item['createdAt'], relative: false),
      if (prescription && meds > 0) '$meds ${tr('ta dori', 'препар.', 'meds')}',
    ].join(' · ');
    return MenuRow(
      prescription ? CupertinoIcons.capsule_fill : CupertinoIcons.doc_text_fill,
      title,
      tile: prescription ? const Color(0xFF34C759) : const Color(0xFF007AFF),
      onTap: () => push(context, prescription ? PrescriptionScreen(item) : DocumentScreen(item)),
      value: null,
    ).withSubtitle(context, sub);
  }

  @override
  Widget build(BuildContext context) {
    final content = FutureBuilder<List<Map<String, dynamic>>>(
      future: records,
      builder: (context, snapshot) {
        final all = snapshot.data ?? const <Map<String, dynamic>>[];
        final items = all.where((item) => !isVisits || _active(item) == (section == 0)).toList();
        if (isVisits) {
          // Faol — eng yaqini birinchi, tarix — eng yangisi birinchi.
          String when(Map<String, dynamic> v) => '${v['date'].toString().split('T').first} ${v['startTime'] ?? ''}';
          items.sort((a, b) => section == 0 ? when(a).compareTo(when(b)) : when(b).compareTo(when(a)));
        }
        final Widget body;
        if (snapshot.connectionState != ConnectionState.done) {
          body = const IosLoader();
        } else if (snapshot.hasError) {
          final expired = snapshot.error is ApiException && (snapshot.error as ApiException).status == 401;
          body = EmptyState(
            icon: CupertinoIcons.wifi_exclamationmark,
            title: expired
                ? tr('Sessiya tugagan. Qayta kiring.', 'Сессия истекла. Войдите снова.', 'Session expired. Sign in again.')
                : tr('Ma’lumot yuklanmadi', 'Не удалось загрузить', 'Could not load'),
            action: tr('Qayta urinish', 'Повторить', 'Try again'),
            onAction: _reload,
          );
        } else if (items.isEmpty && !isVisits) {
          body = Column(children: [
            EmptyState(
              icon: widget.resource == 'prescriptions' ? CupertinoIcons.capsule : CupertinoIcons.lab_flask,
              title: widget.resource == 'prescriptions'
                  ? tr('Hali retsept yo‘q', 'Рецептов пока нет', 'No prescriptions yet')
                  : tr('Hali tahlil natijasi yo‘q', 'Результатов пока нет', 'No results yet'),
            ),
            const SizedBox(height: 8),
            SamplePreviewCard(prescription: widget.resource == 'prescriptions'),
          ]);
        } else if (items.isEmpty) {
          body = EmptyState(
            icon: isVisits ? CupertinoIcons.tickets : CupertinoIcons.doc_text,
            title: isVisits && section == 0
                ? tr('Faol navbat yo‘q', 'Активных записей нет', 'No upcoming visits')
                : tr('Hozircha ma’lumot yo‘q', 'Данных пока нет', 'Nothing here yet'),
            action: isVisits && section == 0 ? tr('Shifokor tanlash', 'Выбрать врача', 'Find a doctor') : null,
            onAction: () => appState.goTab(1),
          );
        } else if (isVisits) {
          body = Column(children: [for (final item in items) _visitCard(item)]);
        } else {
          body = Section(children: [for (final item in items) _recordRow(item)]);
        }
        return RefreshIndicator.adaptive(
          onRefresh: _reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            padding: EdgeInsets.fromLTRB(20, widget.page ? 0 : 6, 20, widget.page ? 32 : 120),
            children: [
              if (widget.page) TopBar(title: widget.title) else PageTitle(widget.title),
              const SizedBox(height: 14),
              if (isVisits) ...[
                Seg(items: [tr('Faol', 'Активные', 'Active'), tr('Tarix', 'История', 'History')], value: section, onChanged: (value) => setState(() => section = value)),
                const SizedBox(height: 16),
              ],
              body,
            ],
          ),
        );
      },
    );
    return widget.page ? Scaffold(body: SafeArea(child: content)) : content;
  }
}

extension on MenuRow {
  /// MenuRow'ga ikkinchi qator (izoh) qo'shadi.
  Widget withSubtitle(BuildContext context, String sub) {
    final c = context.c;
    return Tap(
      radius: 0,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          Container(width: 30, height: 30, decoration: BoxDecoration(color: tile, borderRadius: BorderRadius.circular(7)), child: Icon(icon, size: 17, color: Colors.white)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, letterSpacing: -.3)),
              if (sub.isNotEmpty) Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, color: c.muted)),
            ]),
          ),
          const SizedBox(width: 6),
          Icon(CupertinoIcons.chevron_forward, size: 17, color: c.faint),
        ]),
      ),
    );
  }
}

String _name(Map<String, dynamic> doctor) => [doctor['firstName'], doctor['lastName']].whereType<String>().join(' ');

// ─── Shifokorlar katalogi (API yoki demo) ───────────

class DoctorCatalogBuilder extends StatefulWidget {
  const DoctorCatalogBuilder({super.key, required this.builder});
  final Widget Function(BuildContext, AsyncSnapshot<List<Doctor>>, VoidCallback) builder;

  @override
  State<DoctorCatalogBuilder> createState() => _DoctorCatalogBuilderState();
}

class _DoctorCatalogBuilderState extends State<DoctorCatalogBuilder> {
  late Future<List<Map<String, dynamic>>> catalog = appState.doctorCatalog();

  @override
  Widget build(BuildContext context) {
    void reload() => setState(() => catalog = appState.doctorCatalog(refresh: true));
    if (!apiEnabled) return widget.builder(context, AsyncSnapshot.withData(ConnectionState.done, doctors), reload);
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: catalog,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return widget.builder(context, AsyncSnapshot.withError(snapshot.connectionState, snapshot.error!), reload);
        }
        final list = snapshot.data;
        return widget.builder(
            context,
            list == null
                ? const AsyncSnapshot.waiting()
                : AsyncSnapshot.withData(snapshot.connectionState, [
                    for (var index = 0; index < list.length; index++) doctorFromApi(list[index], index),
                  ]),
            reload);
      },
    );
  }
}

Doctor doctorFromApi(Map<String, dynamic> data, int index) {
  final name = _name(data);
  final ratings = (data['reviews'] as List? ?? []).whereType<Map>().map((review) => review['rating']).whereType<num>().toList();
  const colors = [kYellow, Color(0xFFE8DCB0), Color(0xFFFFD94D), Color(0xFFE6E2D6)];
  return Doctor(
    id: data['id'].toString(),
    name: name,
    initials: _initials(name),
    spec: _localized(data['specialty']),
    rating: ratings.isEmpty ? 0 : ratings.reduce((a, b) => a + b) / ratings.length,
    years: (data['experienceYears'] as num?)?.toInt() ?? 0,
    patients: 0,
    price: (data['price'] as num?)?.toInt() ?? 0,
    color: colors[index % colors.length],
    plus: false,
    apiData: data,
  );
}

String doctorSpecialtyKey(Doctor doctor) => doctor.apiData?['specialtyId']?.toString() ?? doctor.spec;

String doctorSubtitle(Doctor doctor) => [
      if (doctor.spec.isNotEmpty) doctor.spec,
      if (doctor.rating > 0) '★ ${doctor.rating.toStringAsFixed(1)}',
    ].join(' · ');

String doctorClinic(Doctor doctor) => _localized(doctor.apiData?['clinic']);

String? doctorPhoto(Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  final uri = Uri.tryParse(value.trim());
  if (uri == null) return null;
  if (uri.scheme == 'https' && uri.host.isNotEmpty) return uri.toString();
  if (uri.hasAuthority || uri.hasScheme || !uri.path.startsWith('/api/media/doctor/')) return null;
  return Uri.base.resolve(apiUrl).resolveUri(uri).toString();
}

// ─── Navbat olish ───────────────────────────────────


/// Navbatni ilova ichida Click karta orqali to'lash. Summa serverda hisoblanadi; bu yerdagisi faqat ko'rsatish uchun.
Future<bool> payVisitWithClick(BuildContext context, Map<String, dynamic> visit, {int fallbackAmount = 0}) {
  final p = visit['finalPrice'] ?? visit['basePrice'];
  final doctor = visit['doctor'] is Map<String, dynamic> ? visit['doctor'] as Map<String, dynamic> : <String, dynamic>{};
  final name = _name(doctor);
  return payWithClickCard(
    context,
    target: 'appointment',
    id: visit['id'].toString(),
    amount: p is num && p > 0 ? p.toInt() : fallbackAmount,
    title: name.isEmpty ? tr('Qabul uchun to‘lov', 'Оплата приёма', 'Visit payment') : name,
  );
}

/// To'lov imkoniyatlari: "klinikada to'lash" ochiqmi, Click ulanganmi, BeCoin balansi.
class PayInfo {
  const PayInfo({this.canPayAtClinic = true, this.clickEnabled = false, this.balance = 0});
  final bool canPayAtClinic, clickEnabled;
  final int balance;

  static Future<PayInfo> load() async {
    final id = appState.userId, token = appState.accessToken;
    if (id == null || token == null) return const PayInfo();
    final uid = Uri.encodeComponent(id);
    final results = await Future.wait([
      api.getMap('/appointments/policy/$uid', token: token).catchError((_) => <String, dynamic>{}),
      api.getMap('/users/$uid/becoin', token: token).catchError((_) => <String, dynamic>{}),
    ]);
    return PayInfo(
      canPayAtClinic: results[0]['canPayAtClinic'] != false,
      // Faqat ilova ichida karta bilan to'lov (Click Merchant API) ulangan bo'lsa.
      clickEnabled: results[0]['clickCardEnabled'] == true,
      balance: (results[1]['balance'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Navbat olish oqimini ochadi (vaqt → to'lov → chipta).
void openVisitSlots(BuildContext context, Map<String, dynamic> doctor) =>
    Navigator.of(context, rootNavigator: true).push(CupertinoPageRoute(builder: (_) => BookTimeScreen(doctorFromApi(doctor, 0))));

// ─── Boshqa ekranlar uchun ochiq yordamchilar ───────

String locName(Object? value) => _localized(value);
String apiName(Map<String, dynamic> doctor) => _name(doctor);
String apiInitials(String name) => _initials(name);
String som(num v) => _som(v);
String weekdayShort(DateTime d) => _weekdayShort(d);

/// Toshkent bo'yicha bugungi (plus=1 — ertangi) sana: YYYY-MM-DD.
String tashkentDay([int plus = 0]) => _dayKey(DateTime.parse(_dayKey(_tashkentNow())).add(Duration(days: plus)));

