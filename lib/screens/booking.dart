import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../api.dart';
import '../app_state.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'click_pay.dart';
import 'live_catalog.dart';
import 'records.dart' show QrPainter;
import 'shell.dart' show openVisits;

// ─── Navbat olish oqimi (dizayn: "Variant 2"): vaqt → to'lov → chipta ───
// API rejimida server bilan, demo rejimda appState.book() bilan ishlaydi.

const _paper = Color(0xFFF4F3EF);
const _ink2 = Color(0xFF262626);
const _grey = Color(0xFF6B6B66);
const _heroGrey = Color(0xFFA8A8A0);

int visitPrice(Doctor d) {
  final p = d.apiData?['firstVisitPrice'] ?? d.apiData?['price'];
  return p is num ? p.toInt() : d.price;
}

String _cleanName(Doctor d) => d.name.replaceFirst('Dr. ', '');

String _room(Doctor d) => d.apiData?['room']?.toString() ?? '';

String _clinic(Doctor d) => d.apiData == null ? 'Bees Clinic' : locName(d.apiData!['clinic']);

String _address(Doctor d) {
  final c = d.apiData?['clinic'];
  return c is Map ? (c['address']?.toString() ?? '') : '';
}

/// Orqaga tugmasi + 3 bosqichli chiziq.
class _StepBar extends StatelessWidget {
  const _StepBar(this.step);
  final int step;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Row(children: [
      SizedBox(
        width: 40,
        height: 40,
        child: Tap(
          radius: 13,
          color: c.surf,
          onTap: () => Navigator.of(context).maybePop(),
          child: Icon(CupertinoIcons.chevron_back, size: 19, color: c.text, semanticLabel: tr('Orqaga', 'Назад', 'Back')),
        ),
      ),
      const SizedBox(width: 12),
      for (var i = 1; i <= 3; i++) ...[
        if (i > 1) const SizedBox(width: 5),
        Expanded(child: Container(height: 5, decoration: BoxDecoration(color: i <= step ? c.text : c.line, borderRadius: BorderRadius.circular(3)))),
      ],
      const SizedBox(width: 12),
      Text('$step/3', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.muted)),
    ]);
  }
}

/// Pastki oq panel: izoh + asosiy tugma.
Widget _bottomPanel(BuildContext context, {required Widget hint, required Widget button}) {
  final c = context.c;
  return Container(
    decoration: BoxDecoration(
      color: c.surf,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      boxShadow: const [BoxShadow(color: Color(0x10141414), blurRadius: 24, offset: Offset(0, -6))],
    ),
    padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.paddingOf(context).bottom + 18),
    child: Column(mainAxisSize: MainAxisSize.min, children: [hint, const SizedBox(height: 10), button]),
  );
}

Widget _bigButton(String label, {required bool dark, VoidCallback? onTap, bool loading = false}) => SizedBox(
      height: 54,
      width: double.infinity,
      child: Opacity(
        opacity: onTap == null && !loading ? .45 : 1,
        child: Tap(
          radius: 18,
          color: dark ? kInk : kYellow,
          onTap: loading ? null : onTap,
          child: Center(
            child: loading
                ? CupertinoActivityIndicator(color: dark ? Colors.white : kInk)
                : Text(label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: dark ? Colors.white : kInk)),
          ),
        ),
      ),
    );

// ─── 1. Vaqt tanlash ────────────────────────────────

class BookTimeScreen extends StatefulWidget {
  const BookTimeScreen(this.d, {super.key});
  final Doctor d;

  @override
  State<BookTimeScreen> createState() => _BookTimeScreenState();
}

class _BookTimeScreenState extends State<BookTimeScreen> {
  int day = 0;
  Map<String, dynamic>? slot;
  bool live = false;
  late final List<Future<List<Map<String, dynamic>>>> days = [_load(0), _load(1)];

  bool get demo => widget.d.apiData == null;

  Future<List<Map<String, dynamic>>> _load(int i) async {
    if (demo) {
      const today = ['15:20', '15:40', '16:10', '16:30', '16:50', '17:10', '17:40', '18:00'];
      const tomorrow = ['09:00', '09:30', '10:00', '10:30', '11:00', '11:30', '14:00', '14:30'];
      final busy = i == 0 ? const {'15:20', '15:40', '17:10'} : const {'10:00'};
      return [for (final t in i == 0 ? today : tomorrow) {'startTime': t, 'available': !busy.contains(t)}];
    }
    final id = Uri.encodeComponent(widget.d.id);
    return api.list('/doctors/$id/slots?date=${tashkentDay(i)}');
  }

  String _dayLabel(int i) => i == 0 ? tr('Bugun', 'Сегодня', 'Today') : tr('Ertaga', 'Завтра', 'Tomorrow');

  String get summary {
    if (live) return '${_dayLabel(day)}, ${tr('jonli navbat', 'живая очередь', 'live queue')}';
    if (slot != null) return '${_dayLabel(day)}, ${slot!['startTime']}';
    return tr('vaqtni tanlang', 'выберите время', 'choose a time');
  }

  void _next() => Navigator.of(context).push(CupertinoPageRoute(
        builder: (_) => BookPayScreen(widget.d, day: tashkentDay(day), dayLabel: _dayLabel(day), slot: live ? null : slot),
      ));

  Widget _dayCard(BC c, int i) {
    final on = i == day;
    final date = DateTime.parse(tashkentDay(i));
    return Expanded(
      child: Tap(
        radius: 20,
        color: on ? kInk : c.surf,
        onTap: () => setState(() {
          day = i;
          slot = null;
          live = false;
        }),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${fmtDay(tashkentDay(i), relative: false)}, ${weekdayShort(date)}',
                style: TextStyle(fontSize: 13, color: on ? Colors.white70 : c.muted)),
            const SizedBox(height: 2),
            Text(_dayLabel(i), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: on ? Colors.white : c.text)),
            const SizedBox(height: 2),
            FutureBuilder<List<Map<String, dynamic>>>(
              future: days[i],
              builder: (_, snap) {
                final free = snap.data?.where((s) => s['available'] == true).length;
                return Text(
                  free == null ? '…' : free == 0 ? tr('Bo‘sh vaqt yo‘q', 'Нет мест', 'Fully booked') : tr('$free ta bo‘sh vaqt', 'Свободно: $free', '$free free'),
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: on ? kYellow : const Color(0xFF8A6400)),
                );
              },
            ),
          ]),
        ),
      ),
    );
  }

  Widget _liveOption(BC c) {
    final d = widget.d;
    return Tap(
      radius: 20,
      color: c.surf,
      onTap: () => setState(() {
        live = true;
        slot = null;
      }),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: live ? kLiveGreen : Colors.transparent, width: 2)),
        child: Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: c.okBg, borderRadius: BorderRadius.circular(14)),
            child: Icon(Icons.sensors_rounded, color: c.ok, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('Jonli navbat', 'Живая очередь', 'Live queue'), style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
              Text(tr('Sizga №${d.current + d.waiting + 1} beriladi · ~${(d.waiting + 1) * 5} daqiqa', 'Ваш номер №${d.current + d.waiting + 1}', 'You get #${d.current + d.waiting + 1}'),
                  style: TextStyle(fontSize: 13, color: c.muted)),
            ]),
          ),
          _radio(c, live, kLiveGreen),
        ]),
      ),
    );
  }

  Widget _slots(BC c) => FutureBuilder<List<Map<String, dynamic>>>(
        key: ValueKey(day),
        future: days[day],
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(20), child: IosLoader());
          if (snap.hasError) {
            return EmptyState(icon: CupertinoIcons.wifi_exclamationmark, title: tr('Vaqtlar yuklanmadi', 'Не удалось загрузить время', 'Could not load times'));
          }
          final list = snap.data!;
          if (list.isEmpty) {
            return EmptyState(icon: CupertinoIcons.calendar_badge_minus, title: tr('Bu kunda qabul yo‘q', 'В этот день нет приёма', 'No visits this day'));
          }
          return LayoutBuilder(builder: (context, box) {
            final w = (box.maxWidth - 3 * 8) / 4;
            return Wrap(spacing: 8, runSpacing: 8, children: [
              for (final s in list)
                Builder(builder: (context) {
                  final free = s['available'] == true;
                  final on = !live && slot?['startTime'] == s['startTime'];
                  return SizedBox(
                    width: w,
                    height: 46,
                    child: Tap(
                      radius: 14,
                      color: on ? kYellow : free ? c.surf : Colors.transparent,
                      onTap: free ? () => setState(() {
                            slot = s;
                            live = false;
                          }) : null,
                      child: Center(
                        child: Text(s['startTime'].toString(),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: on ? kInk : free ? c.text : c.faint,
                              decoration: free ? null : TextDecoration.lineThrough,
                            )),
                      ),
                    ),
                  );
                }),
            ]);
          });
        },
      );

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final d = widget.d;
    final ready = live || slot != null;
    return Scaffold(
      backgroundColor: context.isDark ? c.bg : _paper,
      body: Column(children: [
        Expanded(
          child: SafeArea(
            bottom: false,
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), children: [
              const _StepBar(1),
              const SizedBox(height: 18),
              Text(tr('Qachon kelasiz?', 'Когда придёте?', 'When will you come?'), style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w800, letterSpacing: -.9)),
              const SizedBox(height: 4),
              Text([_cleanName(d), d.spec].where((s) => s.isNotEmpty).join(' · '), style: TextStyle(fontSize: 14, color: c.muted)),
              const SizedBox(height: 16),
              Row(children: [_dayCard(c, 0), const SizedBox(width: 10), _dayCard(c, 1)]),
              const SizedBox(height: 8),
              Text(tr('Navbat faqat bugun yoki ertaga uchun olinadi.', 'Запись только на сегодня или завтра.', 'Booking is for today or tomorrow only.'),
                  style: TextStyle(fontSize: 12.5, color: c.muted)),
              if (demo && d.live && day == 0) ...[const SizedBox(height: 14), _liveOption(c)],
              const SizedBox(height: 18),
              Text(demo && d.live && day == 0 ? tr('YOKI ANIQ VAQT', 'ИЛИ ТОЧНОЕ ВРЕМЯ', 'OR A SET TIME') : tr('BO‘SH VAQTLAR', 'СВОБОДНОЕ ВРЕМЯ', 'FREE TIMES'),
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: .4, color: c.muted)),
              const SizedBox(height: 10),
              _slots(c),
            ]),
          ),
        ),
        _bottomPanel(
          context,
          hint: Text.rich(
            TextSpan(text: '${tr('Tanlandi', 'Выбрано', 'Selected')}: ', children: [TextSpan(text: summary, style: TextStyle(fontWeight: FontWeight.w700, color: c.text))]),
            style: TextStyle(fontSize: 14, color: c.muted),
          ),
          button: _bigButton(tr('Davom etish', 'Продолжить', 'Continue'), dark: !context.isDark, onTap: ready ? _next : null),
        ),
      ]),
    );
  }
}

Widget _radio(BC c, bool on, Color color) => AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 22,
      height: 22,
      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: on ? color : c.line, width: on ? 7 : 2)),
    );

// ─── 2. To'lov ──────────────────────────────────────

class BookPayScreen extends StatefulWidget {
  const BookPayScreen(this.d, {super.key, required this.day, required this.dayLabel, this.slot});
  final Doctor d;
  final String day, dayLabel;

  /// null — jonli navbat (demo).
  final Map<String, dynamic>? slot;

  @override
  State<BookPayScreen> createState() => _BookPayScreenState();
}

class _BookPayScreenState extends State<BookPayScreen> {
  String method = 'PAY_AT_CLINIC';
  bool saving = false;
  late final Future<PayInfo> info = widget.d.apiData == null ? Future.value(const PayInfo(clickEnabled: true, balance: 300000)) : PayInfo.load();

  int get price => visitPrice(widget.d);
  bool get demoPlusFree => widget.d.apiData == null && appState.isPlus && widget.d.plus;
  int get total => demoPlusFree ? 0 : price;
  String get when => widget.slot == null ? '${widget.dayLabel}, ${tr('jonli navbat', 'живая очередь', 'live queue')}' : '${widget.dayLabel}, ${widget.slot!['startTime']}';

  List<(String, String, String, IconData, Color, Color, bool)> _methods(PayInfo p, BC c) => [
        ('PAY_AT_CLINIC',
            p.canPayAtClinic ? tr('Klinikada to‘lash', 'Оплата в клинике', 'Pay at the clinic') : tr('Klinikada to‘lash yopilgan', 'Оплата в клинике закрыта', 'Pay at clinic closed'),
            p.canPayAtClinic ? tr('Qabul kuni kassada', 'В день приёма', 'On the visit day') : tr('2 marta kelinmagani uchun', 'Из-за 2 неявок', 'After 2 no-shows'),
            Icons.local_hospital_outlined, c.text, context.isDark ? c.fill : _paper, p.canPayAtClinic),
        ('CLICK', 'Click',
            !p.clickEnabled ? tr('Hozircha ulanmagan', 'Пока не подключено', 'Not available yet') : tr('Uzcard yoki Humo · ilova ichida', 'Uzcard или Humo · в приложении', 'Uzcard or Humo · in the app'),
            CupertinoIcons.creditcard, const Color(0xFF1D5FD1), const Color(0xFFE6F0FF), p.clickEnabled && total > 0),
        ('BECOIN', 'BeCoin',
            '${tr('Balans', 'Баланс', 'Balance')}: ${money(p.balance)}${total > 0 && p.balance < total ? ' · ${tr('yetarli emas', 'недостаточно', 'not enough')}' : ''}',
            CupertinoIcons.bitcoin_circle, const Color(0xFF8A6400), const Color(0xFFFFF6D6), total > 0 && p.balance >= total),
      ];

  String get _cta => switch (method) {
        'CLICK' => tr('${som(total)} to‘lash', 'Оплатить ${som(total)}', 'Pay ${som(total)}'),
        'BECOIN' => tr('BeCoin bilan to‘lash', 'Оплатить BeCoin', 'Pay with BeCoin'),
        _ => tr('Navbatni tasdiqlash', 'Подтвердить запись', 'Confirm booking'),
      };

  String get _hint => switch (method) {
        'CLICK' || 'BECOIN' => tr('Bekor qilinsa yoki kelinmasa, pul BeCoin hamyonga qaytadi', 'При отмене или неявке деньги вернутся на BeCoin', 'If cancelled or missed, refunded to your BeCoin wallet'),
        _ => tr('2 marta kelinmasa, klinikada to‘lash yopiladi', 'После 2 неявок оплата в клинике закроется', 'Pay-at-clinic closes after 2 no-shows'),
      };

  Future<void> _confirm() async {
    if (saving) return;
    setState(() => saving = true);
    final d = widget.d;
    try {
      if (d.apiData == null) {
        var paid = method == 'BECOIN';
        if (method == 'CLICK' && total > 0) {
          paid = await payWithClickCard(context, target: 'appointment', id: 'demo', amount: total, title: _cleanName(d));
          if (!mounted) return;
          if (!paid) return;
        }
        final t = appState.book(d, widget.slot == null ? tr('Jonli navbat', 'Живая очередь', 'Live queue') : when);
        if (!mounted) return;
        _toTicket(BookTicketScreen(d, number: t.number, when: when, method: method, paid: paid || demoPlusFree));
        return;
      }
      final token = appState.accessToken;
      final s = widget.slot;
      if (token == null || s == null) return;
      final name = '${appState.firstName} ${appState.lastName}'.trim();
      final visit = await api.bookVisit(token, d.id, widget.day, s, paymentMethod: method, patientName: name);
      if (!mounted) return;
      var paid = method == 'BECOIN';
      if (method == 'CLICK') {
        // To'lanmasa navbat 20 daqiqadan keyin bekor bo'ladi; Navbatlarim'dan to'lash mumkin.
        paid = await payVisitWithClick(context, {...visit, 'doctor': d.apiData}, fallbackAmount: price);
        if (!mounted) return;
      }
      appState.set(() => appState.visitRevision++);
      _toTicket(BookTicketScreen(d, visit: visit, when: when, method: method, paid: paid));
    } catch (e) {
      if (mounted) toast(context, e is ApiException ? e.message : e.toString());
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  void _toTicket(Widget page) {
    final nav = Navigator.of(context);
    nav.popUntil((r) => r.isFirst);
    nav.push(CupertinoPageRoute(fullscreenDialog: true, builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final d = widget.d;
    return Scaffold(
      backgroundColor: context.isDark ? c.bg : _paper,
      body: Column(children: [
        Expanded(
          child: SafeArea(
            bottom: false,
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), children: [
              const _StepBar(2),
              const SizedBox(height: 18),
              Text(tr('Qanday to‘laysiz?', 'Как оплатите?', 'How will you pay?'), style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w800, letterSpacing: -.9)),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                decoration: BoxDecoration(color: kInk, borderRadius: BorderRadius.circular(22)),
                child: Row(children: [
                  Avatar(d.initials, size: 44, radius: 15, color: d.color, photo: doctorPhoto(d.apiData?['photo'])),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_cleanName(d), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
                      Text([when, if (_room(d).isNotEmpty) '${_room(d)}-${tr('xona', 'каб.', 'room')}'].join(' · '),
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: _heroGrey)),
                    ]),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Text(tr('O‘zgartirish', 'Изменить', 'Change'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kYellow)),
                  ),
                ]),
              ),
              const SizedBox(height: 16),
              FutureBuilder<PayInfo>(
                future: info,
                builder: (context, snap) {
                  if (!snap.hasData) return const Padding(padding: EdgeInsets.all(20), child: IosLoader());
                  final list = _methods(snap.data!, c);
                  final open = list.where((m) => m.$7).map((m) => m.$1).toList();
                  if (!open.contains(method) && open.isNotEmpty) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) setState(() => method = open.first);
                    });
                  }
                  return Column(children: [
                    for (final m in list)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Opacity(
                          opacity: m.$7 ? 1 : .45,
                          child: Tap(
                            radius: 20,
                            color: c.surf,
                            onTap: m.$7 && !saving ? () => setState(() => method = m.$1) : null,
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: method == m.$1 ? c.text : Colors.transparent, width: 2)),
                              child: Row(children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(color: m.$6, borderRadius: BorderRadius.circular(14)),
                                  child: Icon(m.$4, size: 22, color: m.$5),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text(m.$2, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                                    Text(m.$3, style: TextStyle(fontSize: 13, color: c.muted)),
                                  ]),
                                ),
                                _radio(c, method == m.$1, c.text),
                              ]),
                            ),
                          ),
                        ),
                      ),
                  ]);
                },
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(22)),
                child: Column(children: [
                  _sumRow(c, tr('Qabul narxi', 'Стоимость приёма', 'Visit price'), price > 0 ? som(price) : tr('Klinikada aniqlanadi', 'Уточняется', 'Ask the clinic')),
                  if (demoPlusFree) ...[
                    Divider(height: 1, color: c.line),
                    _sumRow(c, "Bee's Plus", '−${som(price)}', color: c.ok),
                  ],
                  Divider(height: 1, color: c.line),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(children: [
                      Expanded(child: Text(tr('Jami', 'Итого', 'Total'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
                      Text(som(total), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    ]),
                  ),
                ]),
              ),
              if (d.apiData != null) ...[
                const SizedBox(height: 10),
                Text(tr('Shifokor tasdiqlagach navbat kuchga kiradi.', 'Запись вступит в силу после подтверждения врача.', 'Valid once the doctor approves.'),
                    style: TextStyle(fontSize: 12.5, color: c.muted)),
              ],
            ]),
          ),
        ),
        _bottomPanel(
          context,
          hint: Text(_hint, textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: c.muted)),
          button: _bigButton(_cta, dark: false, loading: saving, onTap: _confirm),
        ),
      ]),
    );
  }

  Widget _sumRow(BC c, String label, String value, {Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          Expanded(child: Text(label, style: TextStyle(fontSize: 14.5, color: c.muted))),
          Text(value, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: color)),
        ]),
      );
}

// ─── 3. Chipta ──────────────────────────────────────

class BookTicketScreen extends StatelessWidget {
  const BookTicketScreen(this.d, {super.key, this.visit, this.number, required this.when, required this.method, required this.paid});
  final Doctor d;

  /// API javobi (API rejimi) yoki demo navbat raqami.
  final Map<String, dynamic>? visit;
  final int? number;
  final String when, method;
  final bool paid;

  String get _subtitle {
    if (paid) return tr('To‘lov qabul qilindi', 'Оплата принята', 'Payment received');
    return switch (method) {
      'CLICK' => tr('To‘lov qilinmadi — Navbatlarim’dan 20 daqiqa ichida to‘lang', 'Не оплачено — оплатите в течение 20 минут', 'Not paid — pay within 20 minutes'),
      _ => tr('To‘lov klinikada, qabul kuni', 'Оплата в клинике в день приёма', 'Pay at the clinic on the day'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final api = visit != null;
    final pending = api && visit!['status'] != 'ACCEPTED';
    final room = _room(d);
    final address = _address(d);
    void done() {
      appState.set(() => appState.visitRevision++);
      openVisits(context, fromRoot: true);
    }

    return Scaffold(
      backgroundColor: kInk,
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 24), children: [
          Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              width: 40,
              height: 40,
              child: Tap(radius: 13, color: _ink2, onTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
                  child: Icon(CupertinoIcons.xmark, size: 17, color: Colors.white, semanticLabel: tr('Yopish', 'Закрыть', 'Close'))),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: pending ? kYellow : kLiveGreen, shape: BoxShape.circle),
              child: Icon(pending ? CupertinoIcons.clock : CupertinoIcons.checkmark_alt, size: 32, color: pending ? kInk : Colors.white),
            ),
          ),
          const SizedBox(height: 12),
          Text(pending ? tr('So‘rov yuborildi', 'Запрос отправлен', 'Request sent') : tr('Navbat olindi', 'Вы записаны', 'You’re booked'),
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w800, letterSpacing: -.9, color: Colors.white)),
          const SizedBox(height: 4),
          Text(_subtitle, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: _heroGrey)),
          const SizedBox(height: 22),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(api ? tr('Qabul vaqti', 'Время приёма', 'Visit time') : tr('Navbat raqamingiz', 'Ваш номер', 'Your number'),
                          style: const TextStyle(fontSize: 13, color: _grey)),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(api ? (visit!['startTime'] ?? '—').toString() : '№$number',
                            style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w800, letterSpacing: -2, height: 1.05, color: kInk)),
                      ),
                    ]),
                  ),
                  Container(
                    width: 84,
                    height: 84,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: _paper, borderRadius: BorderRadius.circular(14)),
                    child: CustomPaint(painter: QrPainter((visit?['id'] ?? 'bees-${d.id}-$number').toString())),
                  ),
                ]),
              ),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: CustomPaint(size: const Size(double.infinity, 2), painter: _DashPainter())),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(children: [
                  Row(children: [
                    _cell(tr('Shifokor', 'Врач', 'Doctor'), _cleanName(d)),
                    _cell(tr('Vaqt', 'Время', 'Time'), when),
                  ]),
                  const SizedBox(height: 14),
                  Row(children: [
                    _cell(tr('Klinika', 'Клиника', 'Clinic'), _clinic(d).isEmpty ? '—' : _clinic(d)),
                    _cell(tr('Xona', 'Кабинет', 'Room'), room.isEmpty ? '—' : room),
                  ]),
                ]),
              ),
              Container(
                color: pending ? const Color(0xFFFFF6D6) : const Color(0xFFE3F5E8),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Row(children: [
                  Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: pending ? kYellow : kLiveGreen)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      api
                          ? (visit!['status'] == 'PAYMENT_PENDING' && !paid
                              ? tr('To‘lov kutilmoqda', 'Ожидает оплаты', 'Awaiting payment')
                              : tr('Shifokor tasdiqlagach kuchga kiradi', 'Вступит в силу после подтверждения', 'Valid once the doctor approves'))
                          : tr('Hozir №${d.current} · sizdan oldin ${(number ?? 0) - d.current - 1} kishi', 'Сейчас №${d.current}', 'Now #${d.current}'),
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: pending ? const Color(0xFF6E5200) : const Color(0xFF145C33)),
                    ),
                  ),
                ]),
              ),
            ]),
          ),
          if (address.isNotEmpty) ...[
            const SizedBox(height: 14),
            SizedBox(
              height: 50,
              child: Tap(
                radius: 16,
                color: _ink2,
                onTap: () => launchUrl(Uri.parse('https://maps.google.com/?q=${Uri.encodeComponent('${_clinic(d)}, $address')}'), mode: LaunchMode.externalApplication),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(CupertinoIcons.location, size: 18, color: kYellow),
                  const SizedBox(width: 8),
                  Text(tr('Yo‘l ko‘rsatish', 'Маршрут', 'Directions'), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: Colors.white)),
                ]),
              ),
            ),
          ],
          const SizedBox(height: 22),
          _bigButton(tr('Navbatlarimga o‘tish', 'К моим записям', 'Go to my visits'), dark: false, onTap: done),
        ]),
      ),
    );
  }

  Widget _cell(String label, String value) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 12, color: _grey)),
          const SizedBox(height: 2),
          Text(value, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kInk)),
        ]),
      );
}

class _DashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFFE3E1D9)
      ..strokeWidth = 2;
    for (double x = 0; x < size.width; x += 10) {
      canvas.drawLine(Offset(x, 1), Offset((x + 5).clamp(0, size.width), 1), p);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => false;
}

extension on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}
