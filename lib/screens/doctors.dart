import 'package:flutter/material.dart';
import '../app_state.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'plus.dart';

// ─── Shifokorlar ro'yxati ───────────────────────────

class DoctorsTab extends StatefulWidget {
  const DoctorsTab({super.key});

  @override
  State<DoctorsTab> createState() => _DoctorsTabState();
}

class _DoctorsTabState extends State<DoctorsTab> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final filter = appState.doctorFilter;
    final q = query.toLowerCase();
    final list = doctors.where((d) {
      if (q.isNotEmpty && !d.name.toLowerCase().contains(q) && !d.spec.toLowerCase().contains(q)) return false;
      if (filter == 'Plus') return d.plus;
      if (filter == 'Qabulda') return d.live;
      if (filter != 'Hammasi') return d.spec == filter;
      return true;
    }).toList();
    const chips = ['Hammasi', 'Plus', 'Qabulda', ...specialties];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
      children: [
        PageTitle('Shifokorlar', trailing: CircleBtn(Icons.map_outlined, tooltip: 'Xaritada', onTap: () => toast(context, 'Xarita — tez kunda'))),
        const SizedBox(height: 16),
        SearchBox(hint: 'Ism yoki mutaxassislik', onChanged: (v) => setState(() => query = v), onFilter: () => toast(context, 'Filtrlar — tez kunda')),
        const SizedBox(height: 14),
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: chips.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => Chip2(chips[i], selected: chips[i] == filter, onTap: () => appState.set(() => appState.doctorFilter = chips[i])),
          ),
        ),
        const SizedBox(height: 6),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 50),
            child: Center(child: Text('Hech narsa topilmadi', style: TextStyle(fontSize: 15, color: c.muted))),
          ),
        for (var i = 0; i < list.length; i++) DoctorRow(list[i], last: i == list.length - 1),
      ],
    );
  }
}

class DoctorRow extends StatelessWidget {
  const DoctorRow(this.d, {super.key, this.last = false});
  final Doctor d;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return InkWell(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => DoctorScreen(d))),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: c.line))),
        child: Row(children: [
          Avatar(d.initials, size: 54, color: d.color, live: d.live),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d.name, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text('${d.spec} · ★ ${d.rating}', style: TextStyle(fontSize: 13, color: c.muted)),
              const SizedBox(height: 4),
              Row(children: [
                if (d.live) ...[const LiveDot(size: 6), const SizedBox(width: 2)],
                Flexible(
                  child: Text(
                    d.live ? 'Hozir №${d.current} · ${d.waiting} kishi' : '${d.startsAt} dan qabul',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: d.live ? c.live : c.muted),
                  ),
                ),
              ]),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            if (d.plus) const PlusBadge() else const SizedBox(height: 24),
            const SizedBox(height: 10),
            Icon(Icons.chevron_right_rounded, color: c.muted),
          ]),
        ]),
      ),
    );
  }
}

// ─── Shifokor sahifasi ──────────────────────────────

class DoctorScreen extends StatefulWidget {
  const DoctorScreen(this.d, {super.key});
  final Doctor d;

  @override
  State<DoctorScreen> createState() => _DoctorScreenState();
}

class _DoctorScreenState extends State<DoctorScreen> {
  int? slot;
  bool fav = false;
  static const slots = ['16:10', '16:30', '17:10', '17:40'];

  void _book() {
    final d = widget.d;
    final time = slot == null ? 'Jonli navbat' : 'Bugun, ${slots[slot!]}';
    final t = appState.book(d, time);
    appState.goTab(3);
    Navigator.of(context).popUntil((r) => r.isFirst);
    toast(context, 'Navbat olindi · №${t.number}');
  }

  Widget _stat(BC c, String v, String l) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(18)),
          child: Column(children: [
            Text(v, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -.4)),
            const SizedBox(height: 2),
            Text(l, style: TextStyle(fontSize: 12, color: c.muted)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final c = context.c;
        final next = d.current + d.waiting + 1;
        return Scaffold(
          body: SafeArea(
            child: Column(children: [
              Expanded(
                child: ListView(padding: const EdgeInsets.fromLTRB(20, 6, 20, 16), children: [
                  TopBar(trailing: CircleBtn(fav ? Icons.favorite_rounded : Icons.favorite_border_rounded, tooltip: 'Saqlash', onTap: () => setState(() => fav = !fav))),
                  const SizedBox(height: 8),
                  Center(child: Avatar(d.initials, size: 88, color: d.color, live: d.live)),
                  const SizedBox(height: 12),
                  Text(d.name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -.7)),
                  const SizedBox(height: 3),
                  Text('${d.spec} · Bees Clinic', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: c.muted)),
                  const SizedBox(height: 16),
                  Row(children: [
                    _stat(c, '${d.years} yil', 'Tajriba'),
                    const SizedBox(width: 8),
                    _stat(c, '★ ${d.rating}', 'Reyting'),
                    const SizedBox(width: 8),
                    _stat(c, '${money(d.patients)}+', 'Bemorlar'),
                  ]),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    decoration: BoxDecoration(color: c.hero, borderRadius: BorderRadius.circular(22)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        if (d.live) const LiveDot(),
                        Text(d.live ? 'Jonli navbat' : 'Qabul ${d.startsAt} da boshlanadi', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: d.live ? const Color(0xFF7BE0A3) : c.heroMuted)),
                      ]),
                      const SizedBox(height: 10),
                      Row(children: [
                        for (final (v, l, y) in [('${d.current}', 'Hozir', true), ('${d.waiting}', 'Navbatda', false), ('~${(d.waiting + 1) * 5}', 'daq kutish', false)])
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 350),
                                child: Text(d.live ? v : '—', key: ValueKey(v), style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -1.1, color: y ? kYellow : Colors.white)),
                              ),
                              Text(l, style: TextStyle(fontSize: 12, color: c.heroMuted)),
                            ]),
                          ),
                      ]),
                    ]),
                  ),
                  const SizedBox(height: 14),
                  if (d.plus)
                    GestureDetector(
                      onTap: () => openPlus(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(color: appState.isPlus ? c.okBg : c.warnBg, borderRadius: BorderRadius.circular(20)),
                        child: Row(children: [
                          Icon(appState.isPlus ? Icons.verified_user_outlined : Icons.auto_awesome, size: 22, color: appState.isPlus ? c.ok : c.warn),
                          const SizedBox(width: 12),
                          Expanded(child: Text(appState.isPlus ? "Bee's Plus bilan" : "Plus a'zolariga imtiyoz", style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: appState.isPlus ? c.ok : c.warn))),
                          if (appState.isPlus) ...[
                            Text(money(d.price), style: TextStyle(fontSize: 12.5, decoration: TextDecoration.lineThrough, color: c.ok.withValues(alpha: .6))),
                            const SizedBox(width: 8),
                            Text("0 so'm", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: c.ok)),
                          ] else
                            Text("${money(d.price)} so'm", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: c.warn)),
                        ]),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(20)),
                      child: Row(children: [const Expanded(child: Text("Ko'rik narxi", style: TextStyle(fontSize: 14.5))), Text("${money(d.price)} so'm", style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800))]),
                    ),
                  const SizedBox(height: 16),
                  const Text("Bugun bo'sh vaqtlar", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  Row(children: [
                    for (var i = 0; i < slots.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: SizedBox(
                          height: 44,
                          child: Tap(
                            radius: 14,
                            color: slot == i ? c.pri : c.surf,
                            onTap: () => setState(() => slot = slot == i ? null : i),
                            child: Center(child: Text(slots[i], style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: slot == i ? c.priText : c.text))),
                          ),
                        ),
                      ),
                    ],
                  ]),
                ]),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                decoration: BoxDecoration(color: c.navBg, border: Border(top: BorderSide(color: c.line))),
                child: PrimaryButton(slot == null ? 'Navbatga yozilish · №$next' : 'Yozilish · ${slots[slot!]}', onTap: _book),
              ),
            ]),
          ),
        );
      },
    );
  }
}
