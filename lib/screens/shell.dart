import 'dart:ui' show ImageFilter;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../api.dart';
import '../app_state.dart';
import '../data.dart';
import '../nav_icons.dart';
import '../theme.dart';
import '../widgets.dart';
import 'ai.dart';
import 'doctors.dart';
import 'doctor_cards.dart';
import 'live_catalog.dart';
import 'plus.dart';
import 'profile.dart';
import 'live_queue.dart';
import 'services.dart';
import 'inbox.dart';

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
    appState.loadPlusPrice();
    final status = appState.loadPlusStatus();
    // HomeShell yangi login, ro'yxatdan o'tish yoki saqlangan sessiyani tiklashda ochiladi.
    // Reklama faqat obuna holati serverdan kelgach (faol obunachiga ko'rsatilmaydi).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!appState.isPlus && !appState.promoShown && mounted) {
        Future.wait([status, Future<void>.delayed(const Duration(milliseconds: 500))]).then((_) {
          if (!mounted || appState.promoShown || appState.isPlus ||
              ModalRoute.of(context)?.isCurrent != true) return;
          if (apiEnabled && appState.accessToken == null) return;
          appState.promoShown = true;
          showPlusOffer(context);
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
            // Har bo'limning o'z navigatori: ichki sahifalar ochilganda ham pastki panel ko'rinib turadi.
            // Orqaga (Android/brauzer) avval ochiq bo'limning ichki sahifasini yopadi.
            child: NavigatorPopHandler(
              onPopWithResult: (_) => tabNavigators[appState.tab].currentState?.maybePop(),
              child: IndexedStack(index: appState.tab, children: [
                for (var i = 0; i < 5; i++) _TabNavigator(i),
              ]),
            ),
          ),
          extendBody: true,
          bottomNavigationBar: _IosTabBar(c: c),
        );
      },
    );
  }
}

/// Bo'limlar navigatorlari (0 — Bosh sahifa … 4 — Profil).
final tabNavigators = List.generate(5, (_) => GlobalKey<NavigatorState>());

class _TabNavigator extends StatelessWidget {
  const _TabNavigator(this.index);
  final int index;

  // Bo'lim sahifasi appState o'zgarganda qayta chiziladi (jonli navbat raqamlari).
  // ignore: prefer_const_constructors
  Widget _page() => switch (index) { 0 => HomeTab(), 1 => DoctorsTab(), 2 => AiTab(), 3 => ServicesTab(), _ => ProfileTab() };

  @override
  Widget build(BuildContext context) => Navigator(
        key: tabNavigators[index],
        onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => ListenableBuilder(listenable: appState, builder: (_, __) => _page())),
      );
}

/// Qaysi tab bosilgani (indeks, hisoblagich) — ikonka har bosishda sakraydi.
final _navPulse = ValueNotifier<(int, int)>((-1, 0));

/// Telegramdagidek: bosilganda ikonka siqiladi, sakraydi va biroz chayqaladi.
class _BounceIcon extends StatefulWidget {
  const _BounceIcon({required this.index, required this.child});
  final int index;
  final Widget child;

  @override
  State<_BounceIcon> createState() => _BounceIconState();
}

class _BounceIconState extends State<_BounceIcon> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  late final Animation<double> scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween<double>(begin: 1, end: .78).chain(CurveTween(curve: Curves.easeOut)), weight: 22),
    TweenSequenceItem(tween: Tween<double>(begin: .78, end: 1.18).chain(CurveTween(curve: Curves.easeOut)), weight: 33),
    TweenSequenceItem(tween: Tween<double>(begin: 1.18, end: 1).chain(CurveTween(curve: Curves.elasticOut)), weight: 45),
  ]).animate(a);
  late final Animation<double> turn = TweenSequence<double>([
    TweenSequenceItem(tween: ConstantTween<double>(0), weight: 22),
    TweenSequenceItem(tween: Tween<double>(begin: 0, end: -.06), weight: 18),
    TweenSequenceItem(tween: Tween<double>(begin: -.06, end: .045), weight: 20),
    TweenSequenceItem(tween: Tween<double>(begin: .045, end: 0).chain(CurveTween(curve: Curves.easeOut)), weight: 40),
  ]).animate(a);

  void _onPulse() {
    if (_navPulse.value.$1 == widget.index) a.forward(from: 0);
  }

  @override
  void initState() {
    super.initState();
    _navPulse.addListener(_onPulse);
  }

  @override
  void dispose() {
    _navPulse.removeListener(_onPulse);
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: a,
        builder: (_, child) => Transform.rotate(angle: turn.value, child: Transform.scale(scale: scale.value, child: child)),
        child: widget.child,
      );
}

/// Pastki tab bar: xira shaffof fon, ingichka chiziq, tibbiy yo'nalishdagi belgilar.
/// O'rtada — ko'tarilgan Bees AI tugmasi.
class _IosTabBar extends StatelessWidget {
  const _IosTabBar({required this.c});
  final BC c;

  @override
  Widget build(BuildContext context) {
    final items = [
      (NavGlyph.home, tr('Asosiy', 'Главная', 'Home')),
      (NavGlyph.doctors, tr('Shifokorlar', 'Врачи', 'Doctors')),
      (null, 'Bees AI'),
      (NavGlyph.services, tr('Xizmatlar', 'Услуги', 'Services')),
      (NavGlyph.profile, tr('Profil', 'Профиль', 'Profile')),
    ];
    final bottom = MediaQuery.of(context).padding.bottom;
    // Shaffof "shisha" navbar: faol ikonka — Bee's sarig'i, yozuvi qalin va to'q.
    return SizedBox(
      height: 58 + bottom + 18,
      child: Stack(clipBehavior: Clip.none, alignment: Alignment.bottomCenter, children: [
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: Container(
                height: 58 + bottom,
                decoration: BoxDecoration(color: c.navBg, border: Border(top: BorderSide(color: c.line, width: .5))),
                padding: EdgeInsets.only(top: 7, bottom: bottom + 4),
                child: Row(children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          // Ochiq bo'lim yana bosilsa — uning bosh sahifasiga qaytadi (iOS kabi).
                          if (appState.tab == i) tabNavigators[i].currentState?.popUntil((r) => r.isFirst);
                          _navPulse.value = (i, _navPulse.value.$2 + 1);
                          appState.goTab(i);
                        },
                        child: Semantics(
                          selected: appState.tab == i,
                          button: true,
                          label: items[i].$2,
                          child: Column(mainAxisAlignment: MainAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
                            if (items[i].$1 == null)
                              const SizedBox(height: 25)
                            else
                              _BounceIcon(
                                index: i,
                                child: NavIcon(items[i].$1!, size: 25, active: appState.tab == i, color: appState.tab == i ? kYellow : c.muted, cutout: c.navBg.withAlpha(255)),
                              ),
                            const SizedBox(height: 3),
                            Text(items[i].$2, maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 10.5, fontWeight: appState.tab == i ? FontWeight.w700 : FontWeight.w500, color: appState.tab == i ? c.text : c.muted)),
                          ]),
                        ),
                      ),
                    ),
                ]),
              ),
            ),
          ),
        ),
        // Ko'tarilgan AI tugmasi
        Positioned(
          bottom: bottom + 26,
          child: GestureDetector(
            onTap: () {
              _navPulse.value = (2, _navPulse.value.$2 + 1);
              appState.goTab(2);
            },
            child: _BounceIcon(
              index: 2,
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: kGold,
                  border: Border.all(color: c.bg, width: 4),
                  boxShadow: [BoxShadow(color: kYellow.withValues(alpha: .45), blurRadius: 18, offset: const Offset(0, 6))],
                ),
                child: const Icon(CupertinoIcons.sparkles, color: kInk, size: 26),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

// ─── Asosiy ─────────────────────────────────────────

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  String? specialty;
  // O'qilmagan bildirishnomalar soni — navbat/bildirishnoma o'zgarganda qayta so'raladi.
  Future<int>? _unread;
  int _unreadRev = -1;

  Future<int> get unread {
    if (_unread == null || _unreadRev != appState.visitRevision) {
      _unreadRev = appState.visitRevision;
      _unread = unreadNotifications();
    }
    return _unread!;
  }

  @override
  Widget build(BuildContext context) => DoctorCatalogBuilder(builder: (context, catalog, reload) {
    final doctorList = catalog.data ?? const <Doctor>[];
    final categories = <String, String>{for (final d in doctorList) if (d.spec.isNotEmpty) doctorSpecialtyKey(d): d.spec};
    final filtered = doctorList.where((d) => specialty == null || doctorSpecialtyKey(d) == specialty).toList();
    final c = context.c;
    final t = appState.ticket;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 120),
      children: [
        Row(children: [
          const BeesMark(height: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Text(appState.firstName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -.7)),
          ),
          FutureBuilder<int>(
            future: unread,
            builder: (context, snap) => CircleBtn(CupertinoIcons.bell, dot: (snap.data ?? 0) > 0, tooltip: tr('Bildirishnomalar', 'Уведомления', 'Notifications'),
                onTap: () async {
                  await Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const NotificationsScreen()));
                  if (mounted) setState(() => _unread = null);
                }),
          ),
        ]),
        const SizedBox(height: 16),
        SearchBox(hint: tr('Shifokor yoki mutaxassislik', 'Врач или специальность', 'Doctor or specialty'), readOnly: true, onTap: () => appState.goTab(1)),
        const SizedBox(height: 16),
        const HomeServicesRow(),
        if (t != null) ...[
          const SizedBox(height: 16),
          Tap(
            radius: 14,
            color: c.surf,
            onTap: () => openVisits(context),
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
                Icon(CupertinoIcons.chevron_forward, size: 17, color: c.faint),
              ]),
            ),
          ),
        ],
        const SizedBox(height: 16),
        appState.isPlus ? const PlusMemberRow() : const PlusHero(),
        const SizedBox(height: 24),
        GroupLabel(tr('Mutaxassisliklar', 'Специальности', 'Specialties'), action: specialty == null ? null : tr('Tozalash', 'Сбросить', 'Clear'), onAction: () => setState(() => specialty = null)),
        const SizedBox(height: 4),
        if (categories.isNotEmpty)
          SizedBox(height: 40, child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final entry in categories.entries)
                Padding(padding: const EdgeInsets.only(right: 8), child: Chip2(entry.value, selected: specialty == entry.key,
                  onTap: () => setState(() => specialty = specialty == entry.key ? null : entry.key))),
            ],
          )),
        const SizedBox(height: 24),
        const LiveQueueHomeCard(),
        const SizedBox(height: 24),
        GroupLabel(tr('Shifokorlar', 'Врачи', 'Doctors'), action: tr('Barchasi', 'Все', 'See all'), onAction: () => appState.goTab(1, filter: specialty ?? 'Hammasi')),
        const SizedBox(height: 4),
        if (catalog.hasError)
          EmptyState(icon: CupertinoIcons.wifi_exclamationmark, title: tr('Shifokorlar yuklanmadi', 'Не удалось загрузить врачей', 'Could not load doctors'), action: tr('Qayta urinish', 'Повторить', 'Try again'), onAction: reload)
        else if (!catalog.hasData)
          const IosLoader()
        else
          Column(children: [for (final d in filtered.take(10)) DoctorTile(d)]),
      ],
    );
  });
}

// ─── Navbatlarim (Profil ichidagi sahifa) ───────────

/// Navbatlarim sahifasini ochadi (Profil, bosh sahifa va yozilgandan keyin).
void openVisits(BuildContext context, {bool fromRoot = false}) {
  if (fromRoot) Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
  appState.goTab(4);
  final nav = tabNavigators[4].currentState ?? Navigator.of(context);
  nav.popUntil((r) => r.isFirst);
  nav.push(CupertinoPageRoute(builder: (_) => const VisitsScreen()));
}

class VisitsScreen extends StatelessWidget {
  const VisitsScreen({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: appState,
        builder: (context, _) => apiEnabled
            ? QueueTab(key: ValueKey(appState.visitRevision), embedded: true)
            : const Scaffold(body: SafeArea(child: QueueTab(embedded: true))),
      );
}

// ─── Navbat ─────────────────────────────────────────

class QueueTab extends StatefulWidget {
  const QueueTab({super.key, this.embedded = false});

  /// Profil → Navbatlarim sahifasi ichida: sarlavhasiz, pastki joy kichik.
  final bool embedded;

  @override
  State<QueueTab> createState() => _QueueTabState();
}

class _QueueTabState extends State<QueueTab> {
  int seg = 0;

  @override
  Widget build(BuildContext context) {
    if (apiEnabled) return LivePatientList(key: ValueKey(appState.visitRevision),
        title: tr('Navbatlarim', 'Мои записи', 'My visits'), resource: 'appointments', page: widget.embedded);
    final c = context.c;
    final t = appState.ticket;
    return ListView(
      padding: EdgeInsets.fromLTRB(20, widget.embedded ? 0 : 6, 20, widget.embedded ? 32 : 120),
      children: [
        if (widget.embedded) TopBar(title: tr('Navbatlarim', 'Мои записи', 'My visits')) else const PageTitle('Navbat'),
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
            Expanded(child: _softBtn(c, CupertinoIcons.location, "Yo'nalish", c.text, () => toast(context, '12-xona, 2-qavat · Bees Clinic'))),
            const SizedBox(width: 8),
            Expanded(child: _softBtn(c, null, 'Bekor qilish', c.danger, () => _cancel(context))),
          ]),
          const SizedBox(height: 16),
          Section(children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(children: [
                const Expanded(child: Text('Navbatim yaqinlashsa xabar ber', style: TextStyle(fontSize: 16, letterSpacing: -.3))),
                Toggle(value: appState.notifyNear, onChanged: (v) => appState.set(() => appState.notifyNear = v)),
              ]),
            ),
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
      decoration: BoxDecoration(color: c.hero, borderRadius: BorderRadius.circular(20)),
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
            Icon(CupertinoIcons.checkmark_shield, size: 16, color: appState.isPlus ? const Color(0xFF7BE0B8) : c.heroMuted),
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

  Widget _softBtn(BC c, IconData? icon, String label, Color color, VoidCallback onTap) => SoftButton(label, icon: icon, color: color, onTap: onTap);

  Widget _empty(BC c) => Padding(
        padding: const EdgeInsets.only(top: 60),
        child: Column(children: [
          Icon(CupertinoIcons.tickets, size: 52, color: c.faint),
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
              decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(14)),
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
    final ok = await iosConfirm(context, title: tr('Navbatni bekor qilasizmi?', 'Отменить запись?', 'Cancel appointment?'), confirm: tr('Bekor qilish', 'Отменить', 'Cancel visit'), cancel: tr('Yo‘q', 'Нет', 'Keep'), destructive: true);
    if (ok) {
      appState.set(() => appState.ticket = null);
      if (context.mounted) toast(context, 'Navbat bekor qilindi');
    }
  }
}
