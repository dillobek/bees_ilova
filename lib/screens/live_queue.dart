import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../queue_watch.dart';
import '../theme.dart';
import '../widgets.dart';
import 'live_catalog.dart';

String _spec(LiveQueue q) {
  final s = q.doctor['specialty'];
  if (s is! Map) return '';
  return (appState.lang == 'RU' ? s['nameRu'] : s['nameUz'])?.toString() ?? s['nameUz']?.toString() ?? '';
}

String _initials(String name) => name.split(' ').where((s) => s.isNotEmpty).take(2).map((s) => s.characters.first).join().toUpperCase();

/// Kuzatish tugmasi: bosilganda kuzatadi / to'xtatadi.
Future<void> toggleFollow(BuildContext context, LiveQueue q) async {
  if (queueWatch.isFollowing(q.doctorId)) {
    await queueWatch.unfollow(q.doctorId);
    if (context.mounted) toast(context, appState.tr('Kuzatuv to‘xtatildi', 'Отслеживание выключено', 'Stopped following'));
  } else {
    await queueWatch.follow(q);
    if (context.mounted) {
      toast(context, appState.tr('Har yangi navbat chaqirilganda xabar beramiz', 'Сообщим о каждом новом вызове', 'We’ll notify you on every call'));
    }
  }
}

// ─── Bosh sahifa kartasi ────────────────────────────

class LiveQueueHomeCard extends StatefulWidget {
  const LiveQueueHomeCard({super.key});

  @override
  State<LiveQueueHomeCard> createState() => _LiveQueueHomeCardState();
}

class _LiveQueueHomeCardState extends State<LiveQueueHomeCard> {
  late Future<List<LiveQueue>> live = QueueWatcher.liveList();

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return ListenableBuilder(
      listenable: queueWatch,
      builder: (context, _) => FutureBuilder<List<LiveQueue>>(
        future: live,
        builder: (context, snap) {
          final list = snap.data ?? const <LiveQueue>[];
          final active = list.where((q) => q.active).length;
          final followed = queueWatch.follows.keys.map((id) => queueWatch.latest[id]).whereType<LiveQueue>().toList();
          return Tap(
            radius: 16,
            color: c.surf,
            onTap: () async {
              await Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const LiveQueueScreen()));
              if (mounted) setState(() => live = QueueWatcher.liveList());
            },
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: c.okBg, borderRadius: BorderRadius.circular(12)),
                    child: Icon(CupertinoIcons.dot_radiowaves_left_right, color: c.ok, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Text(appState.tr('Jonli navbat', 'Живая очередь', 'Live queue'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: -.3)),
                        if (active > 0) const LiveDot(size: 7),
                      ]),
                      Text(
                        snap.connectionState != ConnectionState.done
                            ? appState.tr('Yuklanmoqda…', 'Загрузка…', 'Loading…')
                            : active > 0
                                ? appState.tr('$active shifokor hozir qabulda', 'Сейчас принимают: $active', '$active doctors seeing patients')
                                : list.isNotEmpty
                                    ? appState.tr('${list.length} shifokorda jonli navbat', 'Живая очередь у ${list.length} врачей', '${list.length} doctors with live queue')
                                    : appState.tr('Navbatingiz yaqinlashganda xabar beramiz', 'Сообщим, когда подойдёт очередь', 'We’ll ping you when it’s your turn'),
                        style: TextStyle(fontSize: 13.5, color: c.muted),
                      ),
                    ]),
                  ),
                  Icon(CupertinoIcons.chevron_forward, size: 17, color: c.faint),
                ]),
                for (final q in followed) ...[
                  const SizedBox(height: 12),
                  _FollowedStrip(q),
                ],
              ]),
            ),
          );
        },
      ),
    );
  }
}

class _FollowedStrip extends StatelessWidget {
  const _FollowedStrip(this.q);
  final LiveQueue q;

  @override
  Widget build(BuildContext context) {
    final ticket = queueWatch.ticketOf(q.doctorId);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: kInk, borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        const Icon(CupertinoIcons.bell_fill, size: 16, color: kYellow),
        const SizedBox(width: 8),
        Expanded(child: Text(q.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: Colors.white))),
        Text(appState.tr('Hozir', 'Сейчас', 'Now'), style: const TextStyle(fontSize: 13, color: Color(0xFF9C9C95))),
        const SizedBox(width: 6),
        _Number(q.current, size: 20, color: kYellow),
        if (ticket != null) ...[
          const SizedBox(width: 10),
          Text('· ${appState.tr('Siz', 'Вы', 'You')} №$ticket', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
        ],
      ]),
    );
  }
}

/// Raqam o'zgarganda yuqoriga siljib almashadi.
class _Number extends StatelessWidget {
  const _Number(this.value, {required this.size, required this.color});
  final int value;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 380),
        transitionBuilder: (w, a) => SlideTransition(position: Tween(begin: const Offset(0, .5), end: Offset.zero).animate(a), child: FadeTransition(opacity: a, child: w)),
        child: Text(value > 0 ? '№$value' : '—', key: ValueKey(value), style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, letterSpacing: -.5, color: color)),
      );
}

// ─── Jonli navbat: shifokorlar ro'yxati ─────────────

class LiveQueueScreen extends StatefulWidget {
  const LiveQueueScreen({super.key});

  @override
  State<LiveQueueScreen> createState() => _LiveQueueScreenState();
}

class _LiveQueueScreenState extends State<LiveQueueScreen> {
  late Future<List<LiveQueue>> live = QueueWatcher.liveList();
  Timer? _refresh;

  @override
  void initState() {
    super.initState();
    _refresh = Timer.periodic(QueueWatcher.interval, (_) {
      if (mounted) setState(() => live = QueueWatcher.liveList());
    });
  }

  @override
  void dispose() {
    _refresh?.cancel();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() => live = QueueWatcher.liveList());
    try {
      await live;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: queueWatch,
          builder: (context, _) => FutureBuilder<List<LiveQueue>>(
            future: live,
            builder: (context, snap) {
              final Widget body;
              if (snap.connectionState != ConnectionState.done && !snap.hasData) {
                body = const IosLoader();
              } else if (snap.hasError) {
                body = EmptyState(icon: CupertinoIcons.wifi_exclamationmark, title: appState.tr('Navbat yuklanmadi', 'Не удалось загрузить', 'Could not load'), action: appState.tr('Qayta urinish', 'Повторить', 'Try again'), onAction: _reload);
              } else if (snap.data!.isEmpty) {
                body = EmptyState(icon: CupertinoIcons.dot_radiowaves_left_right, title: appState.tr('Hozircha jonli navbat ulagan shifokor yo‘q', 'Пока нет врачей с живой очередью', 'No doctors with a live queue yet'));
              } else {
                final list = snap.data!;
                body = Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(12)),
                  child: Column(children: [for (var i = 0; i < list.length; i++) _QueueRow(list[i], last: i == list.length - 1)]),
                );
              }
              return RefreshIndicator.adaptive(
                onRefresh: _reload,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  children: [
                    TopBar(title: appState.tr('Jonli navbat', 'Живая очередь', 'Live queue')),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: c.okBg, borderRadius: BorderRadius.circular(12)),
                      child: Row(children: [
                        Icon(CupertinoIcons.bell_fill, color: c.ok, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            appState.tr('Shifokorni kuzating — har yangi navbat chaqirilganda xabar beramiz', 'Отслеживайте врача — сообщим о каждом вызове', 'Follow a doctor — we’ll notify you on every call'),
                            style: TextStyle(fontSize: 14, color: c.ok, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 16),
                    body,
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _QueueRow extends StatelessWidget {
  const _QueueRow(this.q, {required this.last});
  final LiveQueue q;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final following = queueWatch.isFollowing(q.doctorId);
    return Tap(
      radius: 0,
      onTap: () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => LiveQueueDoctorScreen(q))),
      child: Container(
        margin: const EdgeInsets.only(left: 14),
        padding: const EdgeInsets.fromLTRB(0, 11, 8, 11),
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: c.line, width: .6))),
        child: Row(children: [
          Avatar(_initials(q.name), size: 48, live: q.active, photo: doctorPhoto(q.doctor['photo'])),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(q.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600, letterSpacing: -.3)),
              Text(_spec(q), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, color: c.muted)),
              const SizedBox(height: 2),
              Text(
                q.active
                    ? appState.tr('Hozir №${q.current} · ${q.waiting} kishi kutmoqda', 'Сейчас №${q.current} · ждут ${q.waiting}', 'Now #${q.current} · ${q.waiting} waiting')
                    : appState.tr('Qabul hali boshlanmagan', 'Приём ещё не начался', 'Not started yet'),
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: q.active ? c.live : c.muted),
              ),
            ]),
          ),
          Tap(
            radius: 18,
            onTap: () => toggleFollow(context, q),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: following ? kYellow : c.fill, shape: BoxShape.circle),
              child: Icon(following ? CupertinoIcons.bell_fill : CupertinoIcons.bell, size: 18, color: following ? kInk : c.text),
            ),
          ),
        ]),
      ),
    );
  }
}

// ─── Bitta shifokorning jonli navbati ───────────────

class LiveQueueDoctorScreen extends StatefulWidget {
  const LiveQueueDoctorScreen(this.initial, {super.key});
  final LiveQueue initial;

  @override
  State<LiveQueueDoctorScreen> createState() => _LiveQueueDoctorScreenState();
}

class _LiveQueueDoctorScreenState extends State<LiveQueueDoctorScreen> {
  late LiveQueue q = widget.initial;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 8), (_) => _refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    final next = await QueueWatcher.fetch(q.doctorId);
    if (mounted && next != null) setState(() => q = next);
  }

  Future<void> _pickTicket() async {
    var value = queueWatch.ticketOf(q.doctorId) ?? (q.current + 1).clamp(1, 100);
    final picked = await showCupertinoModalPopup<int>(
      context: context,
      builder: (ctx) => Container(
        height: 300,
        color: ctx.c.surf,
        child: SafeArea(
          top: false,
          child: Column(children: [
            Row(children: [
              CupertinoButton(onPressed: () => Navigator.pop(ctx), child: Text(appState.tr('Bekor', 'Отмена', 'Cancel'))),
              const Spacer(),
              CupertinoButton(onPressed: () => Navigator.pop(ctx, value), child: Text(appState.tr('Tayyor', 'Готово', 'Done'), style: const TextStyle(fontWeight: FontWeight.w600))),
            ]),
            Expanded(
              child: CupertinoPicker(
                itemExtent: 40,
                scrollController: FixedExtentScrollController(initialItem: value - 1),
                onSelectedItemChanged: (i) => value = i + 1,
                children: [for (var i = 1; i <= 100; i++) Center(child: Text('№$i'))],
              ),
            ),
          ]),
        ),
      ),
    );
    if (picked == null) return;
    if (!queueWatch.isFollowing(q.doctorId)) await queueWatch.follow(q);
    await queueWatch.setTicket(q.doctorId, picked);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return ListenableBuilder(
      listenable: queueWatch,
      builder: (context, _) {
        final following = queueWatch.isFollowing(q.doctorId);
        final ticket = queueWatch.ticketOf(q.doctorId);
        final left = ticket == null ? null : ticket - q.current;
        return Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              children: [
                TopBar(title: appState.tr('Jonli navbat', 'Живая очередь', 'Live queue')),
                const SizedBox(height: 8),
                Row(children: [
                  Avatar(_initials(q.name), size: 56, live: q.active, photo: doctorPhoto(q.doctor['photo'])),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(q.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -.5)),
                      Text([_spec(q), if (q.room != null && q.room!.isNotEmpty) appState.tr('Xona ${q.room}', 'Кабинет ${q.room}', 'Room ${q.room}')].where((s) => s.isNotEmpty).join(' · '),
                          style: TextStyle(fontSize: 14.5, color: c.muted)),
                    ]),
                  ),
                ]),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(color: kInk, borderRadius: BorderRadius.circular(20)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      if (q.active) const LiveDot(),
                      Text(q.active ? appState.tr('Hozir qabulda', 'Сейчас на приёме', 'Now serving') : appState.tr('Qabul hali boshlanmagan', 'Приём ещё не начался', 'Not started yet'),
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: q.active ? const Color(0xFF7BE0A3) : const Color(0xFF9C9C95))),
                    ]),
                    const SizedBox(height: 6),
                    _Number(q.current, size: 64, color: kYellow),
                    const SizedBox(height: 10),
                    Row(children: [
                      _stat(appState.tr('Keyingi', 'Следующий', 'Next'), q.next == null ? '—' : '№${q.next}'),
                      _stat(appState.tr('Kutmoqda', 'Ожидают', 'Waiting'), '${q.waiting}'),
                      if (ticket != null) _stat(appState.tr('Sizning raqam', 'Ваш номер', 'Your number'), '№$ticket'),
                    ]),
                    if (left != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(color: left <= 0 ? kYellow : Colors.white.withValues(alpha: .08), borderRadius: BorderRadius.circular(12)),
                        child: Text(
                          left <= 0
                              ? appState.tr('Navbatingiz keldi — xonaga kiring!', 'Ваша очередь — проходите!', 'Your turn — please go in!')
                              : left == 1
                                  ? appState.tr('Keyingi navbat sizniki', 'Следующий — вы', 'You are next')
                                  : appState.tr('Sizdan oldin $left ta navbat', 'Перед вами $left', '$left ahead of you'),
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: left <= 0 ? kInk : Colors.white),
                        ),
                      ),
                    ],
                  ]),
                ),
                const SizedBox(height: 16),
                PrimaryButton(
                  following ? appState.tr('Kuzatilmoqda · to‘xtatish', 'Отслеживается · выключить', 'Following · stop') : appState.tr('Kuzatish va xabar olish', 'Следить и получать уведомления', 'Follow & get notified'),
                  icon: following ? CupertinoIcons.bell_slash : CupertinoIcons.bell_fill,
                  gold: !following,
                  onTap: () => toggleFollow(context, q),
                ),
                const SizedBox(height: 12),
                Section(children: [
                  MenuRow(CupertinoIcons.ticket_fill, appState.tr('Mening navbat raqamim', 'Мой номер в очереди', 'My queue number'),
                      tile: const Color(0xFFFF9500), value: ticket == null ? appState.tr('Tanlang', 'Выбрать', 'Set') : '№$ticket', onTap: _pickTicket),
                ]),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Text(
                    appState.tr('Raqamingizni kiritsangiz, navbatingiz yaqinlashganini ham aytamiz. Ilova ochiq turganda xabar keladi.',
                        'Укажите свой номер — предупредим, когда очередь подойдёт. Уведомления приходят, пока приложение открыто.',
                        'Set your number and we’ll tell you when your turn is near. Notifications arrive while the app is open.'),
                    style: TextStyle(fontSize: 13, color: c.muted),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _stat(String label, String value) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white)),
          Text(label, style: const TextStyle(fontSize: 12.5, color: Color(0xFF9C9C95))),
        ]),
      );
}
