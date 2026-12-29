import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../api.dart';
import '../app_state.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'live_catalog.dart' show tr;
import 'records.dart';

// ─── Yordam: savol-javoblar, murojaatlar (support chat) va aloqa ──────────
// API: GET/POST /users/:id/support, POST /users/:id/support/:ticketId/messages

String get _uid => Uri.encodeComponent(appState.userId ?? '');

/// Demo rejimdagi murojaatlar (API'siz).
final _demoTickets = <Map<String, dynamic>>[];

Future<List<Map<String, dynamic>>> _loadTickets() async {
  if (!apiEnabled) return [..._demoTickets];
  return api.list('/users/$_uid/support', token: appState.accessToken);
}

String _status(Object? s) => switch (s) {
      'OPEN' => tr('Ochiq', 'Открыт', 'Open'),
      'IN_PROGRESS' => tr('Ko‘rib chiqilmoqda', 'В работе', 'In progress'),
      'RESOLVED' => tr('Hal qilindi', 'Решён', 'Resolved'),
      'CLOSED' => tr('Yopilgan', 'Закрыт', 'Closed'),
      _ => s?.toString() ?? '',
    };

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  late Future<List<Map<String, dynamic>>> tickets = _loadTickets();
  int? open;

  List<(String, String)> get faq => [
        (tr('Navbatni qanday olaman?', 'Как записаться?', 'How do I book?'),
            tr('Shifokorlar bo‘limidan shifokorni tanlang → “Bo‘sh vaqtni tanlash”. Navbat faqat bugun yoki ertaga uchun olinadi.', 'Выберите врача → «Выбрать время». Запись — только на сегодня или завтра.', 'Pick a doctor → “Choose a time”. Booking is for today or tomorrow only.')),
        (tr('Qanday to‘lash mumkin?', 'Как оплатить?', 'How can I pay?'),
            tr('Klinikada, Click (Uzcard/Humo karta bilan ilova ichida) yoki BeCoin orqali. 2 marta kelinmasa klinikada to‘lash yopiladi.', 'В клинике, через Click (карта Uzcard/Humo в приложении) или BeCoin. После 2 неявок оплата в клинике закрывается.', 'At the clinic, with Click (Uzcard/Humo card in the app) or BeCoin. Pay-at-clinic closes after 2 no-shows.')),
        (tr('Navbatni bekor qilsam pul qaytadimi?', 'Вернут ли деньги при отмене?', 'Do I get a refund if I cancel?'),
            tr('Ha. Click yoki BeCoin bilan oldindan to‘langan summa — bekor qilinsa ham, qabulga kelinmasa ham — BeCoin hamyoningizga to‘liq qaytadi. Kartaga qaytarilmaydi.', 'Да. Предоплата через Click или BeCoin — и при отмене, и при неявке — полностью возвращается на кошелёк BeCoin, а не на карту.', 'Yes. Prepaid amounts (Click or BeCoin) are fully returned to your BeCoin wallet if you cancel or miss the visit — not to the card.')),
        (tr('Jonli navbat nima?', 'Что такое живая очередь?', 'What is the live queue?'),
            tr('Shifokor hozir qaysi raqamni chaqirayotganini ko‘rasiz. Kuzatishni yoqsangiz, har chaqiruvda xabar keladi.', 'Видно, какой номер врач вызывает сейчас. Включите отслеживание — придёт уведомление.', 'See which number the doctor is calling now. Follow to get notified on each call.')),
        (tr("Bee's Plus nima beradi?", 'Что даёт Bee’s Plus?', 'What does Bee’s Plus give?'),
            tr("Har bir oila a’zosi alohida himoyada: oyiga ${money(plusPrice)} so‘m, har bir kishi uchun.", 'Каждый член семьи под отдельной защитой: ${money(plusPrice)} сум в месяц за каждого.', 'Every family member protected separately: ${money(plusPrice)} UZS per person per month.')),
        (tr('Tahlil natijam qayerda?', 'Где мои анализы?', 'Where are my results?'),
            tr('Profil → Tahlillar. Klinika natijani yuklagach shu yerda paydo bo‘ladi.', 'Профиль → Анализы. Появятся после загрузки клиникой.', 'Profile → Tests. They appear once the clinic uploads them.')),
      ];

  Future<void> _new() async {
    final created = await showModalBottomSheet<Map<String, dynamic>>(context: context, useRootNavigator: true, isScrollControlled: true, showDragHandle: true, builder: (_) => const _NewTicketSheet());
    if (created == null || !mounted) return;
    setState(() { tickets = _loadTickets(); });
    push(context, TicketScreen(created));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 32), children: [
          TopBar(title: tr('Yordam', 'Помощь', 'Help')),
          const SizedBox(height: 14),
          // Bosh karta: murojaat yozish
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: kInk, borderRadius: BorderRadius.circular(22)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: kYellow.withValues(alpha: .2), borderRadius: BorderRadius.circular(13)),
                  child: const Icon(CupertinoIcons.chat_bubble_2_fill, color: kYellow, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tr('Savolingiz bormi?', 'Есть вопрос?', 'Have a question?'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
                    Text(tr('Bees jamoasi odatda 1 soat ichida javob beradi', 'Команда Bees обычно отвечает в течение часа', 'The Bees team usually replies within an hour'),
                        style: const TextStyle(fontSize: 13, color: Color(0xFF9C9C95))),
                  ]),
                ),
              ]),
              const SizedBox(height: 14),
              PrimaryButton(tr('Murojaat yozish', 'Написать обращение', 'Write to support'), gold: true, icon: CupertinoIcons.pencil, onTap: _new),
            ]),
          ),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: tickets,
            builder: (context, snap) {
              final list = snap.data ?? const [];
              if (list.isEmpty) return const SizedBox.shrink();
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _label(c, tr('MUROJAATLARIM', 'МОИ ОБРАЩЕНИЯ', 'MY REQUESTS')),
                Section(children: [
                  for (final t in list)
                    Tap(
                      radius: 0,
                      onTap: () async {
                        await push2(context, TicketScreen(t));
                        if (mounted) setState(() { tickets = _loadTickets(); });
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        child: Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('#${t['number'] ?? ''} · ${t['subject'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                              Text(_lastText(t), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, color: c.muted)),
                            ]),
                          ),
                          const SizedBox(width: 8),
                          _StatusChip(t['status']),
                        ]),
                      ),
                    ),
                ]),
              ]);
            },
          ),
          _label(c, tr('KO‘P SO‘RALADIGAN SAVOLLAR', 'ЧАСТЫЕ ВОПРОСЫ', 'FAQ')),
          Section(children: [
            for (var i = 0; i < faq.length; i++)
              Tap(
                radius: 0,
                onTap: () => setState(() => open = open == i ? null : i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(faq[i].$1, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, letterSpacing: -.3))),
                      AnimatedRotation(
                        turns: open == i ? .25 : 0,
                        duration: const Duration(milliseconds: 180),
                        child: Icon(CupertinoIcons.chevron_forward, size: 16, color: c.faint),
                      ),
                    ]),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOut,
                      child: open == i
                          ? Padding(padding: const EdgeInsets.only(top: 8), child: Text(faq[i].$2, style: TextStyle(fontSize: 14.5, height: 1.4, color: c.muted)))
                          : const SizedBox(width: double.infinity),
                    ),
                  ]),
                ),
              ),
          ]),
          _label(c, tr('ALOQA', 'КОНТАКТЫ', 'CONTACT')),
          Section(children: [
            MenuRow(CupertinoIcons.paperplane_fill, 'Telegram', tile: const Color(0xFF2AABEE), value: '@BeesUz_bot',
                onTap: () => launchUrl(Uri.https('t.me', '/BeesUz_bot'), mode: LaunchMode.externalApplication)),
            MenuRow(CupertinoIcons.exclamationmark_triangle_fill, tr('Shoshilinch yordam', 'Скорая помощь', 'Emergency'), tile: const Color(0xFFFF3B30), value: '103',
                onTap: () => launchUrl(Uri(scheme: 'tel', path: '103'))),
          ]),
        ]),
      ),
    );
  }

  static String _lastText(Map<String, dynamic> t) {
    final msgs = (t['messages'] as List? ?? const []).whereType<Map>().toList();
    if (msgs.isEmpty) return '';
    final last = msgs.last;
    final who = last['sender'] == 'USER' ? tr('Siz: ', 'Вы: ', 'You: ') : 'Bees: ';
    return '$who${last['message'] ?? ''}';
  }

  static Widget _label(BC c, String t) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
        child: Text(t, style: TextStyle(fontSize: 12.5, color: c.muted, letterSpacing: .2)),
      );
}

Future<void> push2(BuildContext context, Widget page) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

class _StatusChip extends StatelessWidget {
  const _StatusChip(this.status);
  final Object? status;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final done = status == 'RESOLVED' || status == 'CLOSED';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: done ? c.okBg : c.warnBg, borderRadius: BorderRadius.circular(100)),
      child: Text(_status(status), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: done ? c.ok : c.warn)),
    );
  }
}

class _NewTicketSheet extends StatefulWidget {
  const _NewTicketSheet();

  @override
  State<_NewTicketSheet> createState() => _NewTicketSheetState();
}

class _NewTicketSheetState extends State<_NewTicketSheet> {
  final subject = TextEditingController();
  final message = TextEditingController();
  bool saving = false;
  String? error;

  List<String> get topics => [
        tr('Navbat', 'Запись', 'Booking'),
        tr('To‘lov', 'Оплата', 'Payment'),
        "Bee's Plus",
        tr('Ilova ishlashi', 'Работа приложения', 'App issue'),
      ];

  @override
  void dispose() {
    subject.dispose();
    message.dispose();
    super.dispose();
  }

  bool get ok => subject.text.trim().length >= 3 && message.text.trim().length >= 2;

  Future<void> _send() async {
    if (!ok || saving) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final Map<String, dynamic> t;
      if (apiEnabled) {
        t = await api.post('/users/$_uid/support', {'subject': subject.text.trim(), 'message': message.text.trim()}, token: appState.accessToken);
      } else {
        t = {
          'id': 'demo-${_demoTickets.length + 1}',
          'number': 100 + _demoTickets.length + 1,
          'subject': subject.text.trim(),
          'status': 'OPEN',
          'messages': [
            {'sender': 'USER', 'message': message.text.trim(), 'createdAt': DateTime.now().toIso8601String()},
          ],
        };
        _demoTickets.insert(0, t);
      }
      if (mounted) Navigator.pop(context, t);
    } catch (e) {
      if (mounted) setState(() => error = e is ApiException ? e.message : e.toString());
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(tr('Yangi murojaat', 'Новое обращение', 'New request'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -.5)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final t in topics) Chip2(t, selected: subject.text == t, onTap: () => setState(() => subject.text = t)),
        ]),
        const SizedBox(height: 12),
        CupertinoTextField(
          controller: subject,
          placeholder: tr('Mavzu', 'Тема', 'Subject'),
          maxLength: 200,
          onChanged: (_) => setState(() {}),
          padding: const EdgeInsets.all(14),
          style: TextStyle(fontSize: 16, color: c.text),
          decoration: BoxDecoration(color: c.fill, borderRadius: BorderRadius.circular(12)),
        ),
        const SizedBox(height: 10),
        CupertinoTextField(
          controller: message,
          placeholder: tr('Muammoni batafsil yozing', 'Опишите вопрос подробно', 'Describe the issue'),
          minLines: 4,
          maxLines: 7,
          maxLength: 4000,
          onChanged: (_) => setState(() {}),
          padding: const EdgeInsets.all(14),
          style: TextStyle(fontSize: 16, color: c.text),
          decoration: BoxDecoration(color: c.fill, borderRadius: BorderRadius.circular(12)),
        ),
        if (error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(error!, style: const TextStyle(color: Color(0xFFFF3B30)))),
        const SizedBox(height: 14),
        PrimaryButton(tr('Yuborish', 'Отправить', 'Send'), gold: ok, loading: saving, onTap: ok ? _send : null),
      ]),
    );
  }
}

/// Bitta murojaat: xabarlar yozishmasi.
class TicketScreen extends StatefulWidget {
  const TicketScreen(this.ticket, {super.key});
  final Map<String, dynamic> ticket;

  @override
  State<TicketScreen> createState() => _TicketScreenState();
}

class _TicketScreenState extends State<TicketScreen> {
  late Map<String, dynamic> t = widget.ticket;
  final ctrl = TextEditingController();
  final scroll = ScrollController();
  bool sending = false;
  Timer? poll;

  @override
  void initState() {
    super.initState();
    // Javob kelishini kutish: ekran ochiq turganda har 10 soniyada yangilanadi.
    if (apiEnabled) poll = Timer.periodic(const Duration(seconds: 10), (_) => _refresh());
  }

  Future<void> _refresh() async {
    try {
      final list = await _loadTickets();
      final fresh = list.where((x) => x['id'] == t['id']).firstOrNull;
      if (fresh == null || !mounted) return;
      final grew = (fresh['messages'] as List? ?? const []).length != (t['messages'] as List? ?? const []).length;
      if (grew || fresh['status'] != t['status']) setState(() { t = fresh; });
    } catch (_) {}
  }

  @override
  void dispose() {
    poll?.cancel();
    ctrl.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = ctrl.text.trim();
    if (text.length < 2 || sending) return;
    setState(() => sending = true);
    try {
      if (apiEnabled) {
        final res = await api.post('/users/$_uid/support/${Uri.encodeComponent(t['id'].toString())}/messages', {'message': text}, token: appState.accessToken);
        t = res;
      } else {
        (t['messages'] as List).add({'sender': 'USER', 'message': text, 'createdAt': DateTime.now().toIso8601String()});
      }
      ctrl.clear();
      if (mounted) setState(() {});
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      });
    } catch (e) {
      if (mounted) toast(context, e is ApiException ? e.message : e.toString());
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final msgs = (t['messages'] as List? ?? const []).whereType<Map>().toList();
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: TopBar(title: '#${t['number'] ?? ''}', trailing: _StatusChip(t['status']))),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Text(t['subject']?.toString() ?? '', textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          ),
          Expanded(
            child: ListView(controller: scroll, padding: const EdgeInsets.fromLTRB(16, 8, 16, 12), children: [
              for (final m in msgs) _bubble(c, m),
              if (msgs.every((m) => m['sender'] == 'USER'))
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(tr('Murojaatingiz qabul qilindi. Javob shu yerda paydo bo‘ladi.', 'Обращение принято. Ответ появится здесь.', 'Request received. The reply will appear here.'),
                      textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: c.muted)),
                ),
            ]),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            decoration: BoxDecoration(color: c.navBg, border: Border(top: BorderSide(color: c.line, width: .5))),
            child: Row(children: [
              Expanded(
                child: CupertinoTextField(
                  controller: ctrl,
                  placeholder: tr('Xabar yozing…', 'Напишите сообщение…', 'Write a message…'),
                  minLines: 1,
                  maxLines: 4,
                  onChanged: (_) => setState(() {}),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  style: TextStyle(fontSize: 16, color: c.text),
                  decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(20)),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 42,
                height: 42,
                child: Tap(
                  radius: 21,
                  color: ctrl.text.trim().length >= 2 ? kYellow : c.fill,
                  onTap: _send,
                  child: sending
                      ? const Center(child: CupertinoActivityIndicator())
                      : const Icon(CupertinoIcons.arrow_up, color: kInk, size: 20),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _bubble(BC c, Map m) {
    final me = m['sender'] == 'USER';
    final time = DateTime.tryParse(m['createdAt']?.toString() ?? '')?.toLocal();
    return Align(
      alignment: me ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 300),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: me ? kYellow : c.surf, borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(m['message']?.toString() ?? '', style: TextStyle(fontSize: 15.5, height: 1.35, color: me ? kInk : c.text)),
          if (time != null)
            Text('${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                style: TextStyle(fontSize: 11, color: me ? kInk.withValues(alpha: .55) : c.muted)),
        ]),
      ),
    );
  }
}
