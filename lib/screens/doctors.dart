import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'plus.dart';
import 'live_catalog.dart';
import 'reviews.dart';
import 'doctor_cards.dart';
import 'booking.dart';

// ─── Shifokorlar ro'yxati ───────────────────────────

class DoctorsTab extends StatefulWidget {
  const DoctorsTab({super.key});

  @override
  State<DoctorsTab> createState() => _DoctorsTabState();
}

class _DoctorsTabState extends State<DoctorsTab> {
  String query = '';

  @override
  Widget build(BuildContext context) => DoctorCatalogBuilder(builder: (context, catalog, reload) {
    final c = context.c;
    final all = catalog.data ?? const <Doctor>[];
    final categories = <String, String>{for (final d in all) if (d.spec.isNotEmpty) doctorSpecialtyKey(d): d.spec};
    final filter = appState.doctorFilter;
    final q = query.toLowerCase();
    final list = all.where((d) {
      if (q.isNotEmpty && !d.name.toLowerCase().contains(q) && !d.spec.toLowerCase().contains(q) && !doctorClinic(d).toLowerCase().contains(q)) return false;
      if (filter == 'Plus') return d.plus;
      if (filter == 'Qabulda') return d.live;
      if (filter != 'Hammasi') return doctorSpecialtyKey(d) == filter;
      return true;
    }).toList();
    final live = list.where((d) => d.live).toList();
    final clinics = {for (final d in all) doctorClinic(d)}..remove('');
    final tiles = <(String, String, IconData)>[
      ('Hammasi', tr('Hammasi', 'Все', 'All'), Icons.grid_view_rounded),
      if (all.any((d) => d.live)) ('Qabulda', tr('Qabulda', 'Принимают', 'Live'), Icons.sensors_rounded),
      if (all.any((d) => d.plus)) ('Plus', 'Plus', CupertinoIcons.sparkles),
      for (final e in categories.entries) (e.key, e.value, specialtyIcon(e.value)),
    ];

    return ListView(
      padding: const EdgeInsets.only(bottom: 120),
      children: [
        // Qora sarlavha: qidiruv va mutaxassisliklar
        Container(
          decoration: const BoxDecoration(color: kInk, borderRadius: BorderRadius.vertical(bottom: Radius.circular(32))),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    catalog.hasData
                        ? [tr('${all.length} ta shifokor', 'Врачей: ${all.length}', '${all.length} doctors'), if (clinics.isNotEmpty) tr('${clinics.length} klinika', 'клиник: ${clinics.length}', '${clinics.length} clinics')].join(' · ')
                        : ' ',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFFD9D7CF)),
                  ),
                ]),
              ),
              SizedBox(
                width: 44,
                height: 44,
                child: Tap(
                  radius: 14,
                  color: const Color(0xFF262626),
                  onTap: () => toast(context, tr('Xarita — tez kunda', 'Карта — скоро', 'Map — soon')),
                  child: Icon(CupertinoIcons.map, size: 20, color: kYellow, semanticLabel: tr('Xaritada', 'На карте', 'Map')),
                ),
              ),
            ]),
            const SizedBox(height: 16),
            Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(color: const Color(0xFF262626), borderRadius: BorderRadius.circular(16)),
              child: Row(children: [
                const Icon(CupertinoIcons.search, size: 19, color: Color(0xFFA8A8A0)),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    onChanged: (v) => setState(() => query = v),
                    style: const TextStyle(fontSize: 15.5, color: Colors.white),
                    cursorColor: kYellow,
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      hintText: tr('Ism, mutaxassislik yoki klinika', 'Имя, специальность или клиника', 'Name, specialty or clinic'),
                      hintStyle: const TextStyle(fontSize: 15.5, color: Color(0xFF8A8A84)),
                    ),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 78,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: tiles.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final t = tiles[i];
                  final on = t.$1 == filter;
                  return GestureDetector(
                    onTap: () => appState.set(() => appState.doctorFilter = t.$1),
                    child: Semantics(
                      button: true,
                      selected: on,
                      child: SizedBox(
                        width: 70,
                        child: Column(children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(color: on ? kYellow : const Color(0xFF262626), borderRadius: BorderRadius.circular(18)),
                            child: Icon(t.$3, size: 24, color: on ? kInk : kYellow),
                          ),
                          const SizedBox(height: 6),
                          Text(t.$2, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: on ? Colors.white : const Color(0xFFA8A8A0))),
                        ]),
                      ),
                    ),
                  );
                },
              ),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (catalog.hasError)
              EmptyState(icon: CupertinoIcons.wifi_exclamationmark, title: tr('Shifokorlar yuklanmadi', 'Не удалось загрузить врачей', 'Could not load doctors'), action: tr('Qayta urinish', 'Повторить', 'Try again'), onAction: reload)
            else if (!catalog.hasData)
              const IosLoader()
            else if (list.isEmpty)
              EmptyState(icon: CupertinoIcons.search, title: tr('Hech narsa topilmadi', 'Ничего не найдено', 'Nothing found'))
            else ...[
              if (live.isNotEmpty && filter != 'Qabulda') ...[
                Row(children: [
                  Container(width: 8, height: 8, decoration: const BoxDecoration(color: kLiveGreen, shape: BoxShape.circle)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(tr('Bugun qabulda', 'Сегодня принимают', 'Seeing today'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -.4))),
                  Text(tr('${live.length} shifokor', 'врачей: ${live.length}', '${live.length} doctors'), style: TextStyle(fontSize: 13, color: c.muted)),
                ]),
                const SizedBox(height: 12),
                SizedBox(
                  height: 168,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: live.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (_, i) => LiveDoctorCard(live[i]),
                  ),
                ),
                const SizedBox(height: 22),
              ],
              Text(filter == 'Hammasi' ? tr('Barcha shifokorlar', 'Все врачи', 'All doctors') : tr('${list.length} ta shifokor', 'Врачей: ${list.length}', '${list.length} doctors'),
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -.4)),
              const SizedBox(height: 12),
              // Bosh sahifadagi bilan bir xil kartalar.
              for (final d in list) DoctorTile(d),
            ],
          ]),
        ),
      ],
    );
  });
}

class DoctorRow extends StatelessWidget {
  const DoctorRow(this.d, {super.key, this.last = false});
  final Doctor d;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Tap(
      radius: 0,
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => DoctorScreen(d))),
      child: Container(
        margin: const EdgeInsets.only(left: 14),
        padding: const EdgeInsets.fromLTRB(0, 11, 12, 11),
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: c.line, width: .6))),
        child: Row(children: [
          Avatar(d.initials, size: 50, color: d.color, live: d.live, photo: doctorPhoto(d.apiData?['photo'])),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600, letterSpacing: -.3)),
              const SizedBox(height: 2),
              Text(doctorSubtitle(d), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, color: c.muted)),
              const SizedBox(height: 4),
              Row(children: [
                if (d.live) ...[const LiveDot(size: 6), const SizedBox(width: 2)],
                Flexible(
                  child: Text(
                    d.live ? 'Hozir №${d.current} · ${d.waiting} kishi' : d.apiData != null ? doctorClinic(d) : '${d.startsAt} dan qabul',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: d.live ? c.live : c.muted),
                  ),
                ),
              ]),
            ]),
          ),
          if (d.plus) ...[const SizedBox(width: 6), const PlusBadge()],
          const SizedBox(width: 6),
          Icon(CupertinoIcons.chevron_forward, size: 17, color: c.faint),
        ]),
      ),
    );
  }
}

// ─── Shifokor sahifasi (dizayn: Variant 2) ─────────

class DoctorScreen extends StatefulWidget {
  const DoctorScreen(this.d, {super.key});
  final Doctor d;

  @override
  State<DoctorScreen> createState() => _DoctorScreenState();
}

class _DoctorScreenState extends State<DoctorScreen> {

  void _book() => Navigator.of(context, rootNavigator: true).push(CupertinoPageRoute(builder: (_) => BookTimeScreen(widget.d)));

  Widget _heroBtn(IconData icon, String label, VoidCallback onTap) => SizedBox(
        width: 40,
        height: 40,
        child: Tap(radius: 13, color: const Color(0xFF262626), onTap: onTap, child: Icon(icon, size: 19, color: Colors.white, semanticLabel: label)),
      );

  Widget _stat(String v, String l) => Expanded(
        child: Column(children: [
          FittedBox(fit: BoxFit.scaleDown, child: Text(v, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -.4))),
          const SizedBox(height: 2),
          Text(l, style: TextStyle(fontSize: 12, color: context.c.muted)),
        ]),
      );

  Widget _card(BC c, Widget child, {EdgeInsets padding = const EdgeInsets.all(16)}) => Container(
        padding: padding,
        decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(22)),
        child: child,
      );

  Widget _infoRow(BC c, IconData icon, String title, String sub, {bool last = false}) => Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: c.line.withValues(alpha: .7)))),
        child: Row(children: [
          Icon(icon, size: 20, color: const Color(0xFF8A6400)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
              if (sub.isNotEmpty) Text(sub, style: TextStyle(fontSize: 12.5, color: c.muted)),
            ]),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final c = context.c;
        final data = d.apiData;
        final clinic = data == null ? 'Bees Clinic' : doctorClinic(d);
        final clinicMap = data?['clinic'] is Map ? data!['clinic'] as Map : const {};
        final address = clinicMap['address']?.toString() ?? '';
        final room = data?['room']?.toString() ?? '';
        final bio = data == null ? '' : (data[appState.lang == 'RU' ? 'bioru' : 'biouz'] ?? data['biouz'] ?? '').toString().trim();
        final price = visitPrice(d);
        final plusFree = d.plus && appState.isPlus && data == null;
        final top = MediaQuery.paddingOf(context).top;
        return Scaffold(
          body: Column(children: [
            Expanded(
              child: ListView(padding: EdgeInsets.zero, children: [
                Stack(children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 26),
                    child: Container(
                      decoration: const BoxDecoration(color: kInk, borderRadius: BorderRadius.vertical(bottom: Radius.circular(32))),
                      padding: EdgeInsets.fromLTRB(20, top + 12, 20, 72),
                      child: Column(children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: _heroBtn(CupertinoIcons.chevron_back, tr('Orqaga', 'Назад', 'Back'), () => Navigator.of(context).maybePop()),
                        ),
                        const SizedBox(height: 18),
                        Row(children: [
                          Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(borderRadius: BorderRadius.circular(32), border: Border.all(color: d.live ? kLiveGreen : Colors.transparent, width: 2)),
                            child: Avatar(d.initials, size: 88, radius: 28, color: d.color, photo: doctorPhoto(data?['photo'])),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              if (d.plus) Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(color: kYellow, borderRadius: BorderRadius.circular(6)),
                                child: const Text("BEE'S PLUS", style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: kInk)),
                              ),
                              Text(d.name.replaceFirst('Dr. ', ''), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -.8, color: Colors.white)),
                              const SizedBox(height: 3),
                              Text([d.spec, clinic].where((s) => s.isNotEmpty).join(' · '), style: const TextStyle(fontSize: 14, color: Color(0xFFA8A8A0))),
                            ]),
                          ),
                        ]),
                      ]),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
                      decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(24), boxShadow: const [BoxShadow(color: Color(0x14141414), blurRadius: 24, offset: Offset(0, 8))]),
                      child: IntrinsicHeight(
                        child: Row(children: [
                          _stat(d.rating > 0 ? '★ ${d.rating.toStringAsFixed(1)}' : tr('Yangi', 'Новый', 'New'), tr('reyting', 'рейтинг', 'rating')),
                          VerticalDivider(width: 1, color: c.line),
                          _stat(d.years > 0 ? '${d.years} ${tr('yil', 'лет', 'yrs')}' : '—', tr('tajriba', 'стаж', 'experience')),
                          VerticalDivider(width: 1, color: c.line),
                          data == null
                              ? _stat('${money(d.patients)}+', tr('bemor', 'пациентов', 'patients'))
                              : _stat(data['avgServiceMin'] is num ? '${data['avgServiceMin']} ${tr('daq', 'мин', 'min')}' : '—', tr('qabul', 'приём', 'visit')),
                        ]),
                      ),
                    ),
                  ),
                ]),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    if (d.live) ...[
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                        decoration: BoxDecoration(color: c.okBg, borderRadius: BorderRadius.circular(20)),
                        child: Row(children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(color: kLiveGreen, borderRadius: BorderRadius.circular(13)),
                            child: const Icon(Icons.sensors_rounded, color: Colors.white, size: 21),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 350),
                                child: Text(tr('Hozir qabulda · №${d.current}', 'Сейчас приём · №${d.current}', 'Seeing now · #${d.current}'),
                                    key: ValueKey(d.current), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.ok)),
                              ),
                              Text(tr('${d.waiting} kishi kutmoqda · ~${(d.waiting + 1) * 5} daqiqa', 'Ждут: ${d.waiting}', '${d.waiting} waiting'),
                                  style: TextStyle(fontSize: 13, color: c.ok.withValues(alpha: .85))),
                            ]),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (d.plus) ...[
                      GestureDetector(
                        onTap: () => openPlus(context),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(color: appState.isPlus ? c.okBg : c.warnBg, borderRadius: BorderRadius.circular(20)),
                          child: Row(children: [
                            Icon(appState.isPlus ? CupertinoIcons.checkmark_shield : CupertinoIcons.sparkles, size: 22, color: appState.isPlus ? c.ok : c.warn),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(appState.isPlus ? tr("Bee's Plus bilan qabul", 'Приём по Bee’s Plus', 'Covered by Bee’s Plus') : tr("Plus a'zolariga imtiyoz", 'Скидка для Plus', 'Plus member benefit'),
                                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: appState.isPlus ? c.ok : c.warn)),
                            ),
                            Icon(CupertinoIcons.chevron_forward, size: 16, color: appState.isPlus ? c.ok : c.warn),
                          ]),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (bio.isNotEmpty) ...[
                      _card(c, Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(tr('Shifokor haqida', 'О враче', 'About'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        Text(bio, style: TextStyle(fontSize: 14, height: 1.5, color: c.text.withValues(alpha: .78))),
                      ])),
                      const SizedBox(height: 12),
                    ],
                    _card(
                      c,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      Column(children: [
                        _infoRow(c, CupertinoIcons.location, [clinic, if (room.isNotEmpty) '$room-${tr('xona', 'каб.', 'room')}'].where((s) => s.isNotEmpty).join(', '), address,
                            last: data != null),
                        if (data == null) _infoRow(c, CupertinoIcons.clock, d.startsAt != null ? tr('Qabul ${d.startsAt} dan', 'Приём с ${d.startsAt}', 'From ${d.startsAt}') : tr('Bugun qabul bor', 'Сегодня принимает', 'Seeing today'), tr('Qabul ~20 daqiqa', 'Приём ~20 мин', 'Visit ~20 min'), last: true),
                      ]),
                    ),
                    DoctorReviewsSection(doctorId: d.id, doctorName: d.name.replaceFirst('Dr. ', ''), demoRating: d.rating > 0 ? d.rating : 4.8),
                  ]),
                ),
              ]),
            ),
            Container(
              decoration: BoxDecoration(
                color: c.surf,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: const [BoxShadow(color: Color(0x10141414), blurRadius: 24, offset: Offset(0, -6))],
              ),
              padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.paddingOf(context).bottom + 18),
              child: Row(children: [
                Flexible(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(tr('Qabul narxi', 'Стоимость приёма', 'Visit price'), style: TextStyle(fontSize: 12, color: c.muted)),
                  Text(plusFree ? "0 so'm" : price > 0 ? "${money(price)} so'm" : '—', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -.4)),
                  ]),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: SizedBox(
                    height: 54,
                    child: Tap(
                      radius: 18,
                      color: kYellow,
                      onTap: _book,
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Text(tr('Navbat olish', 'Записаться', 'Book'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kInk)),
                              const SizedBox(width: 8),
                              const Icon(CupertinoIcons.arrow_right, size: 16, color: kInk),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          ]),
        );
      },
    );
  }
}
