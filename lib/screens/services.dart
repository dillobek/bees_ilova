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
import 'plus.dart';

/// Bitta xizmat plitkasi: belgi, rang, nom, qisqa izoh va ochiladigan sahifa.
typedef ServiceItem = ({IconData icon, Color color, String title, String hint, void Function(BuildContext) open, bool soon});

List<ServiceItem> serviceItems() => [
      (icon: CupertinoIcons.heart_circle_fill, color: const Color(0xFFFF3B30), title: tr('Tibbiy xizmatlar', 'Медуслуги', 'Medical services'), hint: tr('Klinikalar xizmatlari', 'Услуги клиник', 'Clinic services'), open: (c) => _push(c, const SoonScreen(kind: SoonKind.medical)), soon: true),
      (icon: CupertinoIcons.house_fill, color: const Color(0xFF34C759), title: tr('Hamshiralar', 'Медсёстры', 'Nurses'), hint: tr('Uyga chaqirish', 'Вызов на дом', 'Home visit'), open: (c) => _push(c, const SoonScreen(kind: SoonKind.nurse)), soon: true),
      (icon: CupertinoIcons.cart_fill, color: const Color(0xFF007AFF), title: 'Market', hint: tr('Salomatlik uchun', 'Для здоровья', 'Health products'), open: (c) => _push(c, const SoonScreen(kind: SoonKind.market)), soon: true),
      (icon: CupertinoIcons.capsule_fill, color: const Color(0xFFFF9500), title: tr('Dorilar', 'Лекарства', 'Pharmacy'), hint: tr('Dorixonalardan', 'Из аптек', 'From pharmacies'), open: (c) => _push(c, const SoonScreen(kind: SoonKind.pharmacy)), soon: true),
      (icon: CupertinoIcons.clock_fill, color: const Color(0xFF30B0C7), title: tr('Fitnes bilaguzuk', 'Фитнес-браслет', 'Fitness band'), hint: tr('Qadam, puls, uyqu', 'Шаги, пульс, сон', 'Steps, pulse, sleep'), open: (c) => _push(c, const SoonScreen(kind: SoonKind.fitness)), soon: true),
      (icon: CupertinoIcons.person_crop_circle_badge_checkmark, color: const Color(0xFF5856D6), title: tr('Shifokor obunasi', 'Подписка на врача', 'Doctor plan'), hint: tr('Shaxsiy shifokor', 'Личный врач', 'Personal doctor'), open: (c) => _push(c, const DoctorSubscriptionScreen()), soon: false),
      (icon: CupertinoIcons.star_circle_fill, color: kYellow, title: "Bee's Plus", hint: tr('Oilaviy obuna', 'Семейная подписка', 'Family plan'), open: openPlus, soon: false),
    ];

void _push(BuildContext context, Widget page) => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => page));

// ─── Bosh sahifadagi qator: 4 ta asosiy xizmat ──────

class HomeServicesRow extends StatelessWidget {
  const HomeServicesRow({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final items = serviceItems().take(4);
    return Row(children: [
      for (final s in items)
        Expanded(
          child: Tap(
            onTap: () => s.open(context),
            child: Column(children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(16)),
                child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
                  _ServiceIcon(s, size: 28),
                  if (s.soon)
                    Positioned(
                      top: -5,
                      right: -9,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(color: c.fill, borderRadius: BorderRadius.circular(100)),
                        child: Text(tr('tez', 'скоро', 'soon'), style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: c.muted)),
                      ),
                    ),
                ]),
              ),
              const SizedBox(height: 7),
              SizedBox(
                height: 32,
                child: Text(s.title, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, height: 1.2, fontWeight: FontWeight.w500)),
              ),
            ]),
          ),
        ),
    ]);
  }
}

/// Kapsula belgisi gorizontal turganda dog'ga o'xshaydi — qiya burib qo'yamiz.
class _ServiceIcon extends StatelessWidget {
  const _ServiceIcon(this.s, {required this.size});
  final ServiceItem s;
  final double size;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(s.icon, size: size, color: s.color);
    return s.icon == CupertinoIcons.capsule_fill ? Transform.rotate(angle: -.75, child: icon) : icon;
  }
}

// ─── Xizmatlar bo'limi (tab) ────────────────────────

class ServicesTab extends StatelessWidget {
  const ServicesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final all = serviceItems();
    final items = all.sublist(0, all.length - 1);
    final plus = all.last;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 120),
      children: [
        const SizedBox(height: 8),
        Tap(
          radius: 18,
          color: kInk,
          onTap: () => plus.open(context),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: kYellow.withValues(alpha: .2), borderRadius: BorderRadius.circular(13)),
                child: Icon(plus.icon, color: kYellow, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(plus.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
                  Text('${plus.hint} · ${money(plusPrice)} so‘m/oy', style: const TextStyle(fontSize: 13.5, color: Color(0xFF9C9C95))),
                ]),
              ),
              const Icon(CupertinoIcons.chevron_forward, size: 18, color: kYellow),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, mainAxisExtent: 132),
          itemBuilder: (context, i) {
            final s = items[i];
            return Tap(
              radius: 18,
              color: c.surf,
              onTap: () => s.open(context),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(color: s.color.withValues(alpha: .14), borderRadius: BorderRadius.circular(12)),
                      child: _ServiceIcon(s, size: 26),
                    ),
                    const SizedBox(width: 8),
                    if (s.soon)
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: c.fill, borderRadius: BorderRadius.circular(100)),
                          child: Text(tr('Tez kunda', 'Скоро', 'Soon'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.muted)),
                          ),
                        ),
                      ),
                  ]),
                  const Spacer(),
                  Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600, letterSpacing: -.3, color: c.text)),
                  Text(s.hint, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: c.muted)),
                ]),
              ),
            );
          },
        ),
      ],
    );
  }
}

// ─── Tibbiy xizmatlar ───────────────────────────────

class MedicalServicesScreen extends StatefulWidget {
  const MedicalServicesScreen({super.key});

  @override
  State<MedicalServicesScreen> createState() => _MedicalServicesScreenState();
}

/// Klinikalar xizmatlari va hamshira chaqirsa bo'ladigan klinikalar (API: GET /clinics/webapp/catalog).
Future<Map<String, dynamic>> loadServiceCatalog() async {
  if (apiEnabled) return api.getMap('/clinics/webapp/catalog');
  const clinic = {'id': 'c-1', 'nameUz': 'Bees Clinic', 'nameRu': 'Bees Clinic', 'address': 'Toshkent, Chilonzor 9', 'phone': '+998712000000'};
  return {
    'services': [
      {'id': 's1', 'name': 'Umumiy qon tahlili', 'description': 'Natija 1 kunda', 'price': 60000, 'clinic': clinic},
      {'id': 's2', 'name': 'EKG', 'description': 'Elektrokardiogramma va xulosa', 'price': 90000, 'clinic': clinic},
      {'id': 's3', 'name': 'UZI (qorin bo‘shlig‘i)', 'description': null, 'price': 150000, 'clinic': clinic},
      {'id': 's4', 'name': 'Massaj', 'description': '10 seans', 'price': 400000, 'clinic': clinic},
    ],
    'nurseClinics': [clinic],
  };
}

class _MedicalServicesScreenState extends State<MedicalServicesScreen> {
  late Future<Map<String, dynamic>> data = loadServiceCatalog();
  String query = '';

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<Map<String, dynamic>>(
          future: data,
          builder: (context, snap) {
            final all = ((snap.data?['services'] as List?) ?? const []).cast<Map>();
            final q = query.trim().toLowerCase();
            final list = all.where((s) => q.isEmpty || '${s['name']} ${s['description'] ?? ''} ${(s['clinic'] as Map?)?['nameUz'] ?? ''}'.toLowerCase().contains(q)).toList();
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              children: [
                TopBar(title: tr('Tibbiy xizmatlar', 'Медуслуги', 'Medical services')),
                const SizedBox(height: 8),
                SearchBox(hint: tr('Xizmat yoki klinika', 'Услуга или клиника', 'Service or clinic'), onChanged: (v) => setState(() => query = v)),
                const SizedBox(height: 16),
                if (snap.hasError)
                  EmptyState(icon: CupertinoIcons.wifi_exclamationmark, title: tr('Xizmatlar yuklanmadi', 'Не удалось загрузить', 'Could not load'), action: tr('Qayta urinish', 'Повторить', 'Try again'), onAction: () => setState(() => data = loadServiceCatalog()))
                else if (!snap.hasData)
                  const IosLoader()
                else if (list.isEmpty)
                  EmptyState(icon: CupertinoIcons.heart_circle, title: q.isEmpty ? tr('Hozircha xizmatlar qo‘shilmagan', 'Услуг пока нет', 'No services yet') : tr('Hech narsa topilmadi', 'Ничего не найдено', 'Nothing found'))
                else
                  Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(12)),
                    child: Column(children: [
                      for (var i = 0; i < list.length; i++) _ServiceRow(list[i].cast<String, dynamic>(), last: i == list.length - 1),
                    ]),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

String _clinicName(Map? clinic) {
  if (clinic == null) return '';
  final ru = clinic['nameRu']?.toString();
  return (appState.lang == 'RU' && ru != null && ru.isNotEmpty ? ru : clinic['nameUz']?.toString()) ?? '';
}

class _ServiceRow extends StatelessWidget {
  const _ServiceRow(this.s, {required this.last});
  final Map<String, dynamic> s;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final price = (s['price'] as num?)?.toInt() ?? 0;
    return Tap(
      radius: 0,
      onTap: () => _details(context),
      child: Container(
        margin: const EdgeInsets.only(left: 14),
        padding: const EdgeInsets.fromLTRB(0, 12, 14, 12),
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: c.line, width: .6))),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s['name']?.toString() ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, letterSpacing: -.3)),
              Text(_clinicName(s['clinic'] as Map?), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, color: c.muted)),
            ]),
          ),
          const SizedBox(width: 10),
          Text(price > 0 ? '${money(price)} so‘m' : tr('Kelishilgan', 'Договорная', 'On request'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }

  void _details(BuildContext context) {
    final clinic = (s['clinic'] as Map?)?.cast<String, dynamic>();
    final phone = clinic?['phone']?.toString();
    final price = (s['price'] as num?)?.toInt() ?? 0;
    showModalBottomSheet<void>(context: context, useRootNavigator: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s['name']?.toString() ?? '', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -.5)),
            if ((s['description']?.toString() ?? '').isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(s['description'].toString(), style: TextStyle(fontSize: 15, color: ctx.c.muted)),
            ],
            const SizedBox(height: 14),
            Section(children: [
              MenuRow(CupertinoIcons.money_dollar_circle_fill, tr('Narxi', 'Цена', 'Price'), tile: const Color(0xFF34C759), value: price > 0 ? '${money(price)} so‘m' : tr('Kelishilgan', 'Договорная', 'On request'), chevron: false),
              MenuRow(CupertinoIcons.building_2_fill, _clinicName(clinic), tile: const Color(0xFF007AFF), value: clinic?['address']?.toString(), chevron: false),
            ]),
            const SizedBox(height: 14),
            if (phone != null && phone.isNotEmpty)
              PrimaryButton(tr('Klinikaga qo‘ng‘iroq', 'Позвонить в клинику', 'Call clinic'), icon: CupertinoIcons.phone_fill, gold: true,
                  onTap: () => launchUrl(Uri(scheme: 'tel', path: phone.replaceAll(' ', '')))),
          ]),
        ),
      ),
    );
  }
}

// ─── Uyga hamshira ──────────────────────────────────

class NurseScreen extends StatefulWidget {
  const NurseScreen({super.key});

  @override
  State<NurseScreen> createState() => _NurseScreenState();
}

class _NurseScreenState extends State<NurseScreen> {
  late Future<Map<String, dynamic>> catalog = loadServiceCatalog();
  late Future<List<Map<String, dynamic>>> mine = _mine();
  final address = TextEditingController();
  final note = TextEditingController();
  String? clinicId;
  String service = 'Ukol';
  String when = 'Bugun';
  bool sending = false;

  static const services = ['Ukol', 'Tomchi (kapelnitsa)', 'Bog‘lam', 'Qon olish', 'Bosim o‘lchash'];
  static const times = ['Bugun', 'Ertaga', 'Kelishamiz'];

  Future<List<Map<String, dynamic>>> _mine() async {
    final id = appState.userId, token = appState.accessToken;
    if (!apiEnabled || id == null || token == null) return const [];
    return api.list('/users/${Uri.encodeComponent(id)}/home-nurse', token: token);
  }

  @override
  void dispose() {
    address.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> _send(List<Map> clinics) async {
    final clinic = clinicId ?? (clinics.isNotEmpty ? clinics.first['id'].toString() : null);
    if (clinic == null) return;
    if (address.text.trim().length < 5) {
      toast(context, tr('Manzilni to‘liq yozing', 'Укажите полный адрес', 'Enter the full address'));
      return;
    }
    setState(() => sending = true);
    try {
      if (apiEnabled) {
        final id = appState.userId, token = appState.accessToken;
        if (id == null || token == null) throw ApiException(401, tr('Qayta kiring', 'Войдите снова', 'Sign in again'));
        await api.post('/users/${Uri.encodeComponent(id)}/home-nurse', {
          'clinicId': clinic,
          'service': service,
          'address': address.text.trim(),
          'preferredAt': when,
          if (note.text.trim().isNotEmpty) 'note': note.text.trim(),
        }, token: token);
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
      if (!mounted) return;
      await iosInfo(context,
          title: tr('So‘rov yuborildi', 'Запрос отправлен', 'Request sent'),
          message: tr('Klinika siz bilan tez orada bog‘lanadi', 'Клиника скоро свяжется с вами', 'The clinic will contact you shortly'),
          ok: tr('Yaxshi', 'Хорошо', 'OK'));
      if (!mounted) return;
      address.clear();
      note.clear();
      setState(() => mine = _mine());
    } catch (e) {
      if (mounted) toast(context, e.toString());
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<Map<String, dynamic>>(
          future: catalog,
          builder: (context, snap) {
            final clinics = ((snap.data?['nurseClinics'] as List?) ?? const []).cast<Map>();
            final selected = clinicId ?? (clinics.isNotEmpty ? clinics.first['id'].toString() : null);
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              children: [
                TopBar(title: tr('Uyga hamshira', 'Медсестра на дом', 'Home nurse')),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: const Color(0xFF34C759).withValues(alpha: .12), borderRadius: BorderRadius.circular(16)),
                  child: Row(children: [
                    const Icon(CupertinoIcons.house_fill, color: Color(0xFF34C759), size: 30),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(tr('Hamshira uyingizga keladi: ukol, tomchi, bog‘lam va boshqalar', 'Медсестра приедет к вам: уколы, капельницы, перевязки', 'A nurse comes to you: injections, IV drips, dressings'),
                          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: c.text)),
                    ),
                  ]),
                ),
                if (snap.hasError) ...[
                  const SizedBox(height: 16),
                  EmptyState(icon: CupertinoIcons.wifi_exclamationmark, title: tr('Ma’lumot yuklanmadi', 'Не удалось загрузить', 'Could not load'), action: tr('Qayta urinish', 'Повторить', 'Try again'), onAction: () => setState(() => catalog = loadServiceCatalog())),
                ] else if (!snap.hasData)
                  const IosLoader()
                else if (clinics.isEmpty) ...[
                  const SizedBox(height: 16),
                  EmptyState(icon: CupertinoIcons.house, title: tr('Hozircha uyga hamshira xizmati yo‘q', 'Пока нет клиник с выездом', 'No clinics offer home visits yet')),
                ] else ...[
                  _label(c, tr('Klinika', 'Клиника', 'Clinic')),
                  Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(12)),
                    child: Column(children: [
                      for (var i = 0; i < clinics.length; i++)
                        Tap(
                          radius: 0,
                          onTap: () => setState(() => clinicId = clinics[i]['id'].toString()),
                          child: Container(
                            margin: const EdgeInsets.only(left: 16),
                            padding: const EdgeInsets.fromLTRB(0, 11, 14, 11),
                            decoration: BoxDecoration(border: i == clinics.length - 1 ? null : Border(bottom: BorderSide(color: c.line, width: .6))),
                            child: Row(children: [
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(_clinicName(clinics[i]), style: const TextStyle(fontSize: 16, letterSpacing: -.3)),
                                  if ((clinics[i]['address']?.toString() ?? '').isNotEmpty)
                                    Text(clinics[i]['address'].toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: c.muted)),
                                ]),
                              ),
                              if (selected == clinics[i]['id'].toString()) Icon(CupertinoIcons.checkmark_alt, size: 20, color: c.tint),
                            ]),
                          ),
                        ),
                    ]),
                  ),
                  _label(c, tr('Xizmat', 'Услуга', 'Service')),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final s in services) Chip2(s, selected: service == s, onTap: () => setState(() => service = s)),
                  ]),
                  _label(c, tr('Qachon', 'Когда', 'When')),
                  Seg(items: times, value: times.indexOf(when), onChanged: (i) => setState(() => when = times[i])),
                  _label(c, tr('Manzil', 'Адрес', 'Address')),
                  _field(c, address, tr('Ko‘cha, uy, xonadon', 'Улица, дом, квартира', 'Street, building, apt'), CupertinoIcons.location_solid),
                  const SizedBox(height: 10),
                  _field(c, note, tr('Izoh (ixtiyoriy)', 'Комментарий (необязательно)', 'Note (optional)'), CupertinoIcons.text_bubble, lines: 2),
                  const SizedBox(height: 18),
                  PrimaryButton(tr('Hamshira chaqirish', 'Вызвать медсестру', 'Request a nurse'), gold: true, loading: sending, onTap: sending ? null : () => _send(clinics)),
                ],
                FutureBuilder<List<Map<String, dynamic>>>(
                  future: mine,
                  builder: (context, s) {
                    final list = s.data ?? const [];
                    if (list.isEmpty) return const SizedBox.shrink();
                    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _label(c, tr('So‘rovlarim', 'Мои заявки', 'My requests')),
                      Section(children: [
                        for (final r in list)
                          MenuRow(null, r['service']?.toString() ?? '', chevron: false,
                              value: _nurseStatus(r['status']?.toString())),
                      ]),
                    ]);
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  static String _nurseStatus(String? s) => switch (s) {
        'NEW' => tr('Yangi', 'Новая', 'New'),
        'ACCEPTED' || 'CONFIRMED' => tr('Qabul qilindi', 'Принята', 'Accepted'),
        'DONE' || 'COMPLETED' => tr('Bajarildi', 'Выполнена', 'Done'),
        'CANCELLED' || 'REJECTED' => tr('Bekor qilindi', 'Отменена', 'Cancelled'),
        _ => s ?? '',
      };

  Widget _label(BC c, String text) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
        child: Text(text.toUpperCase(), style: TextStyle(fontSize: 12.5, color: c.muted, letterSpacing: .2)),
      );

  Widget _field(BC c, TextEditingController ctrl, String hint, IconData icon, {int lines = 1}) => CupertinoTextField(
        controller: ctrl,
        placeholder: hint,
        minLines: lines,
        maxLines: lines,
        padding: const EdgeInsets.all(14),
        prefix: Padding(padding: const EdgeInsets.only(left: 12), child: Icon(icon, size: 19, color: c.muted)),
        style: TextStyle(fontSize: 16, color: c.text),
        decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(12)),
      );
}

// ─── Shifokor obunasi ───────────────────────────────

class DoctorSubscriptionScreen extends StatefulWidget {
  const DoctorSubscriptionScreen({super.key});

  @override
  State<DoctorSubscriptionScreen> createState() => _DoctorSubscriptionScreenState();
}

class _DoctorSubscriptionScreenState extends State<DoctorSubscriptionScreen> {
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          children: [
            TopBar(title: tr('Shifokor obunasi', 'Подписка на врача', 'Doctor plan')),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: const Color(0xFF5856D6).withValues(alpha: .12), borderRadius: BorderRadius.circular(16)),
              child: Row(children: [
                const Icon(CupertinoIcons.person_crop_circle_badge_checkmark, color: Color(0xFF5856D6), size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(tr('Shaxsiy shifokoringiz: oylik obuna bilan doimiy maslahat va kuzatuv', 'Личный врач: консультации и наблюдение по месячной подписке', 'Your personal doctor: ongoing advice with a monthly plan'),
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: c.text)),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            const DoctorOffersList(),
          ],
        ),
      ),
    );
  }
}

/// Obuna ochgan shifokorlar (API: /doctor-subscriptions/offerings/:userId) — narxi va obuna holati bilan.
/// Bosilsa Click yoki BeCoin orqali obuna bo'linadi. "Shifokor obunasi" va Bee's Plus sahifalarida ishlatiladi.
class DoctorOffersList extends StatefulWidget {
  const DoctorOffersList({super.key});

  @override
  State<DoctorOffersList> createState() => _DoctorOffersListState();
}

class _DoctorOffersListState extends State<DoctorOffersList> {
  late Future<List<Map<String, dynamic>>> offers = _load();

  Future<List<Map<String, dynamic>>> _load() async {
    if (!apiEnabled) {
      return [
        for (final d in doctors.take(3))
          {
            'id': d.id,
            'firstName': d.name.replaceFirst('Dr. ', ''),
            'lastName': '',
            'specialty': {'nameUz': d.spec},
            'effectiveSubscriptionPrice': 250000,
            'hasActiveSubscription': false,
          },
      ];
    }
    final id = appState.userId, token = appState.accessToken;
    if (id == null || token == null) return const [];
    return api.list('/doctor-subscriptions/offerings/${Uri.encodeComponent(id)}', token: token);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return FutureBuilder<List<Map<String, dynamic>>>(
          future: offers,
          builder: (context, snap) {
              if (snap.hasError) {
                return EmptyState(icon: CupertinoIcons.wifi_exclamationmark, title: tr('Yuklanmadi', 'Не удалось загрузить', 'Could not load'), action: tr('Qayta urinish', 'Повторить', 'Try again'), onAction: () => setState(() { offers = _load(); }));
              }
              if (!snap.hasData) return const IosLoader();
              if (snap.data!.isEmpty) {
                return EmptyState(icon: CupertinoIcons.person_crop_circle, title: tr('Hozircha obuna ochgan shifokor yo‘q', 'Пока нет врачей с подпиской', 'No doctors offer a plan yet'));
              }
              return Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(12)),
                  child: Column(children: [
                    for (var i = 0; i < snap.data!.length; i++)
                      _OfferRow(snap.data![i], last: i == snap.data!.length - 1, onChanged: () => setState(() { offers = _load(); })),
                  ]),
                );
          },
    );
  }
}

class _OfferRow extends StatelessWidget {
  const _OfferRow(this.d, {required this.last, required this.onChanged});
  final Map<String, dynamic> d;
  final bool last;
  final VoidCallback onChanged;

  String get name => [d['firstName'], d['lastName']].whereType<String>().where((s) => s.isNotEmpty).join(' ');
  String get spec => ((d['specialty'] as Map?)?['nameUz'])?.toString() ?? '';
  int get price => (d['effectiveSubscriptionPrice'] as num?)?.toInt() ?? (d['subscriptionPrice'] as num?)?.toInt() ?? 0;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final active = d['hasActiveSubscription'] == true;
    return Tap(
      radius: 0,
      onTap: () => _open(context),
      child: Container(
        margin: const EdgeInsets.only(left: 14),
        padding: const EdgeInsets.fromLTRB(0, 11, 14, 11),
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: c.line, width: .6))),
        child: Row(children: [
          Avatar(name.split(' ').where((s) => s.isNotEmpty).take(2).map((s) => s[0]).join(), size: 48, photo: doctorPhoto(d['photo'])),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600, letterSpacing: -.3)),
              Text(spec, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, color: c.muted)),
            ]),
          ),
          if (active)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(color: c.okBg, borderRadius: BorderRadius.circular(100)),
              child: Text(tr('Faol', 'Активна', 'Active'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.ok)),
            )
          else
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(money(price), style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
              Text(tr('so‘m/oy', 'сум/мес', 'UZS/mo'), style: TextStyle(fontSize: 12, color: c.muted)),
            ]),
        ]),
      ),
    );
  }

  Future<void> _open(BuildContext context) async {
    final active = d['hasActiveSubscription'] == true;
    final choice = await showCupertinoModalPopup<String>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(name),
        message: Text(active
            ? tr('Obunangiz faol', 'Подписка активна', 'Your plan is active')
            : tr('Oylik obuna: ${money(price)} so‘m', 'Подписка: ${money(price)} сум в месяц', 'Monthly plan: ${money(price)} UZS')),
        actions: [
          if (!active) ...[
            CupertinoActionSheetAction(onPressed: () => Navigator.pop(ctx, 'click'), child: Text(tr('Click orqali to‘lash', 'Оплатить через Click', 'Pay with Click'))),
            CupertinoActionSheetAction(onPressed: () => Navigator.pop(ctx, 'becoin'), child: Text(tr('BeCoin bilan to‘lash', 'Оплатить BeCoin', 'Pay with BeCoin'))),
          ],
        ],
        cancelButton: CupertinoActionSheetAction(onPressed: () => Navigator.pop(ctx), child: Text(tr('Yopish', 'Закрыть', 'Close'))),
      ),
    );
    if (choice == null || !context.mounted) return;
    if (!apiEnabled) {
      toast(context, tr('Demo rejimda to‘lov yo‘q', 'В демо-режиме оплаты нет', 'No payments in demo mode'));
      return;
    }
    final userId = appState.userId, token = appState.accessToken;
    if (userId == null || token == null) return;
    try {
      final sub = await api.post('/doctor-subscriptions/subscribe/${Uri.encodeComponent(d['id'].toString())}', {'userId': userId}, token: token);
      final subId = sub['id'].toString();
      if (choice == 'click') {
        if (!context.mounted) return;
        // Ilova ichida karta bilan to'lov (Click saytiga o'tmasdan).
        final paid = await payWithClickCard(context, target: 'doctor-subscription', id: subId, amount: price, title: name);
        if (paid && context.mounted) toast(context, tr('Obuna faollashdi', 'Подписка активна', 'Plan activated'));
      } else {
        await api.post('/doctor-subscriptions/${Uri.encodeComponent(subId)}/pay-becoin', {'userId': userId}, token: token);
        if (context.mounted) toast(context, tr('Obuna faollashdi', 'Подписка активна', 'Plan activated'));
      }
      onChanged();
    } catch (e) {
      if (context.mounted) toast(context, e.toString());
    }
  }
}

// ─── Market va Dorilar: tez kunda ───────────────────

enum SoonKind { medical, nurse, market, pharmacy, fitness }

class SoonScreen extends StatelessWidget {
  const SoonScreen({super.key, required this.kind});
  final SoonKind kind;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final item = serviceItems()[kind.index];
    final text = switch (kind) {
      SoonKind.medical => tr('Klinikalar xizmatlari: tahlil, UZI, EKG va boshqalar — narxlari bilan bir joyda', 'Услуги клиник: анализы, УЗИ, ЭКГ — с ценами в одном месте', 'Clinic services — tests, ultrasound, ECG — with prices in one place'),
      SoonKind.nurse => tr('Hamshira uyingizga keladi: ukol, tomchi, bog‘lam va boshqalar', 'Медсестра приедет к вам: уколы, капельницы, перевязки', 'A nurse comes to you: injections, IV drips, dressings'),
      SoonKind.market => tr('Tibbiy jihozlar va salomatlik mahsulotlarini uyga yetkazib beramiz', 'Медтехника и товары для здоровья с доставкой', 'Medical devices and health products, delivered'),
      SoonKind.pharmacy => tr('Dorilarni dorixonalardan qidirish va uyga buyurtma qilish', 'Поиск лекарств в аптеках и доставка на дом', 'Find medicines in pharmacies and order delivery'),
      SoonKind.fitness => tr('Bilaguzukdan qadam, puls va uyqu ma’lumotlari shifokoringizga ko‘rinadi', 'Шаги, пульс и сон с браслета — видны вашему врачу', 'Steps, pulse and sleep from your band, shared with your doctor'),
    };
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          children: [
            TopBar(title: item.title),
            const SizedBox(height: 60),
            Center(
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(color: item.color.withValues(alpha: .14), borderRadius: BorderRadius.circular(28)),
                child: Center(child: _ServiceIcon(item, size: 48)),
              ),
            ),
            const SizedBox(height: 20),
            Text(tr('Tez kunda', 'Скоро', 'Coming soon'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -.6)),
            const SizedBox(height: 8),
            Text(text, textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: c.muted)),
            const SizedBox(height: 28),
            SoftButton(tr('Ochilganda xabar berish', 'Сообщить о запуске', 'Notify me'), icon: CupertinoIcons.bell,
                onTap: () => toast(context, tr('Ochilganda xabar beramiz', 'Сообщим о запуске', 'We’ll let you know'))),
          ],
        ),
      ),
    );
  }
}
