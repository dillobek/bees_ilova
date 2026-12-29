import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'doctors.dart';
import 'plus.dart';

class _Msg {
  _Msg(this.text, {this.me = false, this.doctor, this.plus = false});
  final String text;
  final bool me;
  final Doctor? doctor;
  final bool plus;
}

/// Bees AI (demo): tayyor javoblar. Keyin /ai-agent API'ga ulanadi.
class AiTab extends StatefulWidget {
  const AiTab({super.key});

  @override
  State<AiTab> createState() => _AiTabState();
}

class _AiTabState extends State<AiTab> {
  final ctrl = TextEditingController();
  final scroll = ScrollController();
  final msgs = <_Msg>[_Msg('Salom! Nima bezovta qilyapti?')];
  bool typing = false;

  static const suggestions = ['Simptomni tekshirish', 'Qaysi shifokor kerak?', "Bee's Plus nima beradi?"];

  @override
  void dispose() {
    ctrl.dispose();
    scroll.dispose();
    super.dispose();
  }

  void _send(String text) {
    final t = text.trim();
    if (t.isEmpty || typing) return;
    ctrl.clear();
    setState(() {
      msgs.add(_Msg(t, me: true));
      typing = true;
    });
    _toEnd();
    Future.delayed(const Duration(milliseconds: 1100), () {
      if (!mounted) return;
      setState(() {
        typing = false;
        msgs.add(_reply(t.toLowerCase()));
      });
      _toEnd();
    });
  }

  _Msg _reply(String q) {
    if (q.contains('plus')) {
      return _Msg("Bee's Plus — har bir oila a'zosi alohida himoyada. Oyiga ${money(plusPrice)} so'm, har bir kishi uchun.", plus: true);
    }
    if (q.contains('bola') || q.contains('farzand') || q.contains('isitma')) {
      return _Msg("Pediatr ko'rigi tavsiya etiladi.", doctor: doctors[2]);
    }
    if (q.contains('bosh') || q.contains('bosim') || q.contains('yurak')) {
      return _Msg("Kardiolog ko'rigi tavsiya etiladi.", doctor: doctors[0]);
    }
    return _Msg('Avval terapevt ko‘rigi tavsiya etiladi.', doctor: doctors[3]);
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
        child: Row(children: [
          Container(width: 52, height: 52, decoration: BoxDecoration(gradient: kGold, borderRadius: BorderRadius.circular(17)), child: const Icon(CupertinoIcons.sparkles, color: kInk, size: 26)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Bees AI', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -.5)),
              Text("Shifokor o'rnini bosmaydi", style: TextStyle(fontSize: 12.5, color: c.muted)),
            ]),
          ),
          CircleBtn(CupertinoIcons.add, tooltip: 'Yangi suhbat', onTap: () => setState(() => msgs..clear()..add(_Msg('Salom! Nima bezovta qilyapti?')))),
        ]),
      ),
      Expanded(
        child: ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
          children: [
            for (var i = 0; i < msgs.length; i++) ...[
              _bubble(c, msgs[i]),
              if (i == 0 && msgs.length == 1)
                Wrap(spacing: 8, runSpacing: 8, children: [for (final s in suggestions) Chip2(s, outlined: true, onTap: () => _send(s))]),
              const SizedBox(height: 12),
            ],
            if (typing) Align(alignment: Alignment.centerLeft, child: _typing(c)),
          ],
        ),
      ),
      // Pastki tab bar ostida qolmasligi uchun: tab bar balandligi MediaQuery padding'ida keladi.
      Padding(
        padding: EdgeInsets.fromLTRB(16, 4, 16, 10 + MediaQuery.paddingOf(context).bottom),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
          decoration: BoxDecoration(
            color: c.surf,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: c.line, width: .6),
            boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, 4))],
          ),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: ctrl,
                onSubmitted: _send,
                cursorColor: kYellow,
                style: const TextStyle(fontSize: 15.5),
                decoration: InputDecoration(isCollapsed: true, border: InputBorder.none, hintText: 'Savol yozing…', hintStyle: TextStyle(color: c.muted)),
              ),
            ),
            IconButton(onPressed: () => toast(context, 'Ovozli xabar — tez kunda'), icon: Icon(CupertinoIcons.mic, color: c.muted), tooltip: 'Ovoz'),
            SizedBox(width: 44, height: 44, child: Tap(radius: 22, color: kYellow, onTap: () => _send(ctrl.text), child: const Icon(CupertinoIcons.arrow_up_circle_fill, color: kInk, size: 20))),
          ]),
        ),
      ),
    ]);
  }

  Widget _bubble(BC c, _Msg m) {
    final r = Radius.circular(20);
    const s = Radius.circular(6);
    return Align(
      alignment: m.me ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(color: m.me ? c.pri : c.surf, borderRadius: BorderRadius.only(topLeft: r, topRight: r, bottomLeft: m.me ? r : s, bottomRight: m.me ? s : r)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(m.text, style: TextStyle(fontSize: 15, height: 1.4, color: m.me ? c.priText : c.text)),
            if (m.doctor != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(16)),
                child: Row(children: [
                  Avatar(m.doctor!.initials, size: 42, color: m.doctor!.color),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(m.doctor!.name.replaceFirst('Dr. ', 'Dr. ').split(' ').take(2).join(' '), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                      Text(m.doctor!.live ? 'Hozir №${m.doctor!.current}' : '${m.doctor!.startsAt} dan', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: m.doctor!.live ? c.live : c.muted)),
                    ]),
                  ),
                  SizedBox(
                    height: 38,
                    child: Tap(
                      radius: 12,
                      color: c.pri,
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => DoctorScreen(m.doctor!))),
                      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: Center(child: Text('Navbat', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: c.priText)))),
                    ),
                  ),
                ]),
              ),
            ],
            if (m.plus) ...[
              const SizedBox(height: 10),
              SizedBox(height: 44, child: Tap(radius: 14, gradient: kGold, onTap: () => openPlus(context), child: const Center(child: Text("Bee's Plus'ni ko'rish", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kInk))))),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _typing(BC c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(18)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(width: 5),
            Container(width: 7, height: 7, decoration: BoxDecoration(color: c.muted, shape: BoxShape.circle)),
          ],
        ]),
      );
}
