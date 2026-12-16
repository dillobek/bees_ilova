import 'package:flutter/material.dart';
import '../app_state.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'ai.dart';
import 'doctors.dart';
import 'plus.dart';
import 'profile.dart';
import 'records.dart';

// ─── Asosiy qobiq: 5 ta bo'lim ──────────────────────

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  @override
  void initState() {
    super.initState();
    // Ilova ochilganda Plus a'zosi bo'lmaganlarga bir marta taklif ko'rsatiladi.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!appState.isPlus && !appState.promoShown && mounted) {
        appState.promoShown = true;
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) Navigator.of(context).push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const PlusPromoScreen()));
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final c = context.c;
        return Scaffold(
          body: SafeArea(
            bottom: false,
            // Har appState o'zgarishida bo'limlar qayta chiziladi (jonli navbat raqamlari).
            // ignore: prefer_const_constructors, prefer_const_literals_to_create_immutables
            child: IndexedStack(index: appState.tab, children: [HomeTab(), DoctorsTab(), AiTab(), QueueTab(), ProfileTab()]),
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(color: c.navBg, border: Border(top: BorderSide(color: c.line))),
            padding: EdgeInsets.only(top: 8, bottom: MediaQuery.of(context).padding.bottom + 4),
            child: Row(children: [
              for (final (i, icon, label) in const [
                (0, Icons.home_rounded, 'Asosiy'),
                (1, Icons.medical_services_outlined, 'Shifokorlar'),
                (2, Icons.auto_awesome, 'AI'),
                (3, Icons.confirmation_number_outlined, 'Navbat'),
                (4, Icons.person_outline_rounded, 'Profil'),
              ])
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => appState.goTab(i),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 56,
                        height: 32,
                        decoration: BoxDecoration(color: appState.tab == i ? c.surf : Colors.transparent, borderRadius: BorderRadius.circular(16)),
                        child: Icon(icon, size: 23, color: i == 2 && appState.tab == i ? kYellow : (appState.tab == i ? c.text : c.muted)),
                      ),
                      const SizedBox(height: 4),
                      Text(label, style: TextStyle(fontSize: 11, fontWeight: appState.tab == i ? FontWeight.w700 : FontWeight.w500, color: appState.tab == i ? c.text : c.muted)),
                    ]),
                  ),
                ),
            ]),
          ),
        );
      },
    );
  }
}

// ─── Asosiy ─────────────────────────────────────────

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = appState.ticket;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
      children: [
        Row(children: [
          const BeesMark(height: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Xayrli kun', style: TextStyle(fontSize: 13, color: c.muted)),
              Text(appState.firstName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -.4)),
            ]),
          ),
          CircleBtn(Icons.notifications_none_rounded, dot: true, tooltip: 'Bildirishnomalar', onTap: () => toast(context, 'Yangi bildirishnoma yo‘q')),
        ]),
        const SizedBox(height: 16),
        SearchBox(hint: 'Shifokor, xizmat yoki klinika', readOnly: true, onTap: () => appState.goTab(1)),
        const SizedBox(height: 16),
        appState.isPlus ? const PlusMemberRow() : const PlusHero(),
        if (t != null) ...[
          const SizedBox(height: 16),
          Tap(
            radius: 20,
            color: c.surf,
            onTap: () => appState.goTab(3),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                SizedBox(
                  width: 44,
                  height: 44,
                  child: Stack(clipBehavior: Clip.none, children: [
                    Container(alignment: Alignment.center, decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(14)), child: Text('${t.number}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                    const Positioned(top: -6, right: -6, child: LiveDot(size: 8)),
                  ]),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.ahead <= 0 ? 'Navbatingiz keldi!' : 'Navbatingiz · Hozir №${t.doctor.current}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    Text('${t.doctor.name.replaceFirst('Dr. ', '').split(' ').last} · ${t.ahead <= 0 ? '${t.doctor.spec}ga kiring' : '${t.ahead} kishi · ~${t.ahead * 5} daq'}', style: TextStyle(fontSize: 13, color: c.muted)),
                  ]),
                ),
                Icon(Icons.chevron_right_rounded, color: c.muted),
              ]),
            ),
          ),
        ],
        const SizedBox(height: 18),
        Row(children: [
          for (final (icon, label, gold, onTap) in [
            (Icons.event_available_outlined, 'Navbat', true, () => appState.goTab(1)),
            (Icons.science_outlined, 'Tahlillar', false, () => push(context, const LabsScreen())),
            (Icons.medication_outlined, 'Retseptlar', false, () => push(context, const PrescriptionsScreen())),
            (Icons.map_outlined, 'Klinikalar', false, () => push(context, const ClinicsScreen())),
          ])
            Expanded(
              child: GestureDetector(
                onTap: onTap,
                child: Column(children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(color: gold ? kYellow : c.surf, borderRadius: BorderRadius.circular(20)),
                    child: Icon(icon, size: 25, color: gold ? kInk : c.text),
                  ),
                  const SizedBox(height: 7),
                  Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
        ]),
        const SizedBox(height: 24),
        Row(children: [
          const Expanded(child: Text('Shifokorlar', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -.3))),
          GestureDetector(onTap: () => appState.goTab(1, filter: 'Hammasi'), child: Text('Barchasi', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.muted))),
        ]),
        const SizedBox(height: 12),
        SizedBox(
          height: 186,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: doctors.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) => _DoctorCard(doctors[i]),
          ),
        ),
        const SizedBox(height: 24),
        Row(children: [
          const Expanded(child: Text('Mutaxassisliklar', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -.3))),
          GestureDetector(onTap: () => appState.goTab(1, filter: 'Hammasi'), child: Text('Barchasi', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.muted))),
        ]),
        const SizedBox(height: 12),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: specialties.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => Chip2(specialties[i], onTap: () => appState.goTab(1, filter: specialties[i])),
          ),
        ),
      ],
    );
  }
}

class _DoctorCard extends StatelessWidget {
  const _DoctorCard(this.d);
  final Doctor d;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SizedBox(
      width: 160,
      child: Tap(
        radius: 22,
        color: c.surf,
        onTap: () => push(context, DoctorScreen(d)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Avatar(d.initials, size: 48, color: d.color, live: d.live),
              const Spacer(),
              if (d.plus) const PlusBadge(),
            ]),
            const SizedBox(height: 10),
            Text(d.name.replaceFirst('Dr. ', ''), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, height: 1.2)),
            const SizedBox(height: 2),
            Text('${d.spec} · ★ ${d.rating}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: c.muted)),
            const Spacer(),
            Container(
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(color: d.live ? c.okBg : c.bg, borderRadius: BorderRadius.circular(9)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (d.live) const LiveDot(size: 6),
                Flexible(child: Text(d.live ? 'Hozir №${d.current}' : '${d.startsAt} dan', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: d.live ? c.ok : c.muted))),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

// ─── Navbat ─────────────────────────────────────────

class QueueTab extends StatefulWidget {
  const QueueTab({super.key});

  @override
  State<QueueTab> createState() => _QueueTabState();
}

class _QueueTabState extends State<QueueTab> {
  int seg = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = appState.ticket;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
      children: [
        const PageTitle('Navbat'),
        const SizedBox(height: 16),
        Seg(items: const ['Faol', 'Tarix'], value: seg, onChanged: (v) => setState(() => seg = v)),
        const SizedBox(height: 16),
        if (seg == 1)
          ..._history(c)
        else if (t == null)
          _empty(c)
        else ...[
          _ticket(c, t),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _softBtn(c, Icons.place_outlined, "Yo'nalish", c.text, () => toast(context, '12-xona, 2-qavat · Bees Clinic'))),
            const SizedBox(width: 8),
            Expanded(child: _softBtn(c, null, 'Bekor qilish', c.danger, () => _cancel(context))),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            const Expanded(child: Text('Navbatim yaqinlashsa xabar ber', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
            Toggle(value: appState.notifyNear, onChanged: (v) => appState.set(() => appState.notifyNear = v)),
          ]),
        ],
      ],
    );
  }

  Widget _ticket(BC c, Ticket t) {
    final d = t.doctor;
    final done = t.ahead <= 0;
    final progress = t.progress;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: c.hero, borderRadius: BorderRadius.circular(26)),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.all(18),
          child: Column(children: [
            Row(children: [
              Avatar(d.initials, size: 44, color: d.color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(d.name, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: Colors.white)),
                  Text('${d.spec} · 12-xona', style: TextStyle(fontSize: 13, color: c.heroMuted)),
                ]),
              ),
              const LiveDot(),
              const Text('Jonli', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF7BE0A3))),
            ]),
            const SizedBox(height: 16),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Sizning raqamingiz', style: TextStyle(fontSize: 13, color: c.heroMuted)),
                  Text('${t.number}', style: const TextStyle(fontSize: 72, fontWeight: FontWeight.w800, letterSpacing: -3.5, height: 1, color: kYellow)),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('Hozir', style: TextStyle(fontSize: 13, color: c.heroMuted)),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  transitionBuilder: (w, a) => SlideTransition(position: Tween(begin: const Offset(0, .6), end: Offset.zero).animate(a), child: FadeTransition(opacity: a, child: w)),
                  child: Text('${d.current}', key: ValueKey(d.current), style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -1.4, color: Colors.white)),
                ),
              ]),
            ]),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: progress),
                duration: const Duration(milliseconds: 500),
                builder: (_, v, __) => LinearProgressIndicator(value: v, minHeight: 6, backgroundColor: Colors.white.withValues(alpha: .16), color: kYellow),
              ),
            ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: Text(done ? 'Navbatingiz keldi — kiring!' : '${t.ahead} kishi oldinda', style: const TextStyle(fontSize: 13.5, color: Colors.white))),
              if (!done) Text('~${t.ahead * 5} daq', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Colors.white)),
            ]),
          ]),
        ),
        Container(
          color: Colors.white.withValues(alpha: .06),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Row(children: [
            Icon(Icons.verified_user_outlined, size: 16, color: appState.isPlus ? const Color(0xFF7BE0B8) : c.heroMuted),
            const SizedBox(width: 6),
            Expanded(
              child: Text(appState.isPlus ? "Bee's Plus · 0 so'm" : "${money(d.price)} so'm",
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: appState.isPlus ? const Color(0xFF7BE0B8) : Colors.white)),
            ),
            Text(t.time, style: TextStyle(fontSize: 13, color: c.heroMuted)),
          ]),
        ),
      ]),
    );
  }

  Widget _softBtn(BC c, IconData? icon, String label, Color color, VoidCallback onTap) => SizedBox(
        height: 50,
        child: Tap(
          radius: 16,
          color: c.surf,
          onTap: onTap,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (icon != null) ...[Icon(icon, size: 18, color: color), const SizedBox(width: 8)],
            Text(label, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: color)),
          ]),
        ),
      );

  Widget _empty(BC c) => Padding(
        padding: const EdgeInsets.only(top: 60),
        child: Column(children: [
          Icon(Icons.confirmation_number_outlined, size: 56, color: c.faint),
          const SizedBox(height: 12),
          const Text("Faol navbat yo'q", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          PrimaryButton('Shifokor tanlash', onTap: () => appState.goTab(1)),
        ]),
      );

  List<Widget> _history(BC c) => [
        for (final (d, date) in [(doctors[1], '28 noyabr'), (doctors[3], '12 oktabr')])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(border: Border.all(color: c.line), borderRadius: BorderRadius.circular(20)),
              child: Row(children: [
                Avatar(d.initials, size: 44, color: d.color),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(d.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)), Text('${d.spec} · $date', style: TextStyle(fontSize: 13, color: c.muted))])),
                Text('Yakunlangan', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.ok)),
              ]),
            ),
          ),
      ];

  Future<void> _cancel(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Navbatni bekor qilasizmi?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Yo'q")),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('Bekor qilish', style: TextStyle(color: context.c.danger))),
        ],
      ),
    );
    if (ok == true) {
      appState.set(() => appState.ticket = null);
      if (context.mounted) toast(context, 'Navbat bekor qilindi');
    }
  }
}
