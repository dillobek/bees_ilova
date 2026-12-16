import 'package:flutter/material.dart';
import '../app_state.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';

// ─── Asosiy ekrandagi Bee's Plus banneri ────────────

class PlusHero extends StatelessWidget {
  const PlusHero({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => openPlus(context),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: kInk,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: kYellow.withValues(alpha: .35)),
          boxShadow: const [BoxShadow(color: Color(0x55D6A000), blurRadius: 34, offset: Offset(0, 18), spreadRadius: -18)],
        ),
        child: Stack(children: [
          Positioned(
            right: -70,
            top: -80,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [kYellow.withValues(alpha: .42), kYellow.withValues(alpha: 0)], stops: const [0, .62])),
            ),
          ),
          const Positioned(right: 20, top: 18, child: BeesMark(height: 70, dark: Colors.white)),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const PlusTag(onDark: true),
              const SizedBox(height: 10),
              const Text('Butun oilangiz\nhimoyada', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, height: 1.1, letterSpacing: -.9, color: Colors.white)),
              const SizedBox(height: 8),
              const Text("Sug'urtaga o'xshash oilaviy obuna", style: TextStyle(fontSize: 13.5, color: Color(0xFFB4B4AC))),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    GoldText("${money(plusPrice)} so'm", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -.6)),
                    const Text('oyiga · 1 kishi', style: TextStyle(fontSize: 12, color: Color(0xFF9C9C95))),
                  ]),
                ),
                SizedBox(
                  height: 44,
                  child: Tap(
                    radius: 14,
                    gradient: kGold,
                    onTap: () => openPlus(context),
                    child: const Padding(padding: EdgeInsets.symmetric(horizontal: 18), child: Center(child: Text('Batafsil', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: kInk)))),
                  ),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Plus a'zosi bo'lgandan keyin asosiy ekranda ko'rinadigan qator.
class PlusMemberRow extends StatelessWidget {
  const PlusMemberRow({super.key});

  @override
  Widget build(BuildContext context) => Tap(
        radius: 20,
        gradient: kGold,
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PlusMemberScreen())),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            const BeesMark(height: 30, dark: kInk),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text("Bee's Plus · Faol", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kInk)),
                Text("${appState.plusCount} a'zo himoyada", style: const TextStyle(fontSize: 13, color: Color(0xFF4A3A00))),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, color: kInk),
          ]),
        ),
      );
}

void openPlus(BuildContext context) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => appState.isPlus ? const PlusMemberScreen() : const PlusScreen()));
}

// ─── Oltin a'zolik kartasi ──────────────────────────

class PlusCard extends StatelessWidget {
  const PlusCard({super.key, this.height = 176, this.angle = 0, this.status});
  final double height;
  final double angle;
  final String? status;

  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: angle,
        child: Container(
          height: height,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(gradient: kGold, borderRadius: BorderRadius.circular(24), boxShadow: const [BoxShadow(color: Color(0x66C98F00), blurRadius: 40, offset: Offset(0, 26), spreadRadius: -22)]),
          child: Stack(children: [
            Positioned(
              right: -40,
              bottom: -60,
              child: Container(width: 200, height: 200, decoration: const BoxDecoration(color: Color(0xE6141414), borderRadius: BorderRadius.only(topLeft: Radius.circular(100), topRight: Radius.circular(100), bottomRight: Radius.circular(100)))),
            ),
            const Positioned(right: 24, bottom: 22, child: Icon(Icons.auto_awesome, size: 40, color: kYellow)),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Row(children: [
                  const BeesMark(height: 26, dark: kInk),
                  const SizedBox(width: 8),
                  const Expanded(child: Text("Bee's Plus", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kInk))),
                  if (status != null)
                    Container(
                      height: 26,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(color: kInk, borderRadius: BorderRadius.circular(13)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [const LiveDot(size: 6), Text(status!, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF7BE0A3)))]),
                    ),
                ]),
                const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text("OILAVIY A'ZOLIK", style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 1, color: Color(0xB3141414))),
                  SizedBox(height: 3),
                  Text('•••• 2048', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: 2.4, color: kInk)),
                ]),
              ]),
            ),
          ]),
        ),
      );
}

class _Perk extends StatelessWidget {
  const _Perk(this.icon, this.title, this.sub);
  final IconData icon;
  final String title, sub;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Row(children: [
      Container(width: 46, height: 46, decoration: BoxDecoration(color: c.warnBg, borderRadius: BorderRadius.circular(15)), child: Icon(icon, color: c.warn, size: 22)),
      const SizedBox(width: 14),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
          Text(sub, style: TextStyle(fontSize: 13, color: c.muted)),
        ]),
      ),
    ]);
  }
}

// ─── Ilova ochilganda: taklif ───────────────────────

class PlusPromoScreen extends StatelessWidget {
  const PlusPromoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 6, 24, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Align(alignment: Alignment.centerRight, child: CircleBtn(Icons.close_rounded, tooltip: 'Yopish', onTap: () => Navigator.of(context).pop())),
            const SizedBox(height: 6),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutBack,
              builder: (_, v, child) => Transform.translate(offset: Offset(0, 40 * (1 - v)), child: Opacity(opacity: v.clamp(0, 1), child: child)),
              child: const Padding(padding: EdgeInsets.symmetric(horizontal: 22), child: PlusCard(height: 176, angle: -.07)),
            ),
            const SizedBox(height: 26),
            const PlusTag(),
            const SizedBox(height: 8),
            const Text('Butun oila —\nbitta obunada', style: TextStyle(fontSize: 31, fontWeight: FontWeight.w800, height: 1.08, letterSpacing: -1.2)),
            const SizedBox(height: 18),
            const _Perk(Icons.verified_user_outlined, "Sug'urtaga o'xshash himoya", 'Oila salomatligi uchun'),
            const SizedBox(height: 14),
            const _Perk(Icons.group_outlined, "Har bir a'zo alohida", "Turmush o'rtog'i, farzandlar"),
            const SizedBox(height: 14),
            const _Perk(Icons.support_agent_outlined, 'Shaxsiy yordam chati', "Faqat Plus a'zolari uchun"),
            const Spacer(),
            Center(
              child: Text.rich(TextSpan(children: [
                TextSpan(text: "${money(plusPrice)} so'm", style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -.6)),
                TextSpan(text: '  / oy · 1 kishi', style: TextStyle(fontSize: 14, color: c.muted)),
              ])),
            ),
            const SizedBox(height: 12),
            PrimaryButton("Plus a'zosi bo'lish", gold: true, onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const PlusScreen()))),
            GhostButton('Keyinroq', onTap: () => Navigator.of(context).pop()),
          ]),
        ),
      ),
    );
  }
}

// ─── Obuna rasmiylashtirish ─────────────────────────

class PlusScreen extends StatefulWidget {
  const PlusScreen({super.key});

  @override
  State<PlusScreen> createState() => _PlusScreenState();
}

class _PlusScreenState extends State<PlusScreen> {
  int kind = 0;
  int method = 0; // 0 Click, 1 BeCoin

  Future<void> _pay() async {
    final c = context.c;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 30),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Container(width: 40, height: 5, decoration: BoxDecoration(color: c.line, borderRadius: BorderRadius.circular(3)))),
            const SizedBox(height: 18),
            const Text("To'lov usuli", style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            for (final (i, name, color, sub) in [(0, 'Click', const Color(0xFF0F6FFF), 'Karta orqali'), (1, 'BeCoin', kYellow, 'Balansdan')])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Tap(
                  radius: 18,
                  color: c.surf,
                  border: Border.all(color: method == i ? kYellow : Colors.transparent, width: 2),
                  onTap: () {
                    setSheet(() {});
                    setState(() => method = i);
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(children: [
                      Container(width: 44, height: 32, alignment: Alignment.center, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(9)), child: Text(name == 'Click' ? 'Click' : 'B', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: name == 'Click' ? Colors.white : kInk))),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)), Text(sub, style: TextStyle(fontSize: 12.5, color: c.muted))])),
                      if (method == i) const Icon(Icons.check_circle_rounded, color: kYellow),
                    ]),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            PrimaryButton("${money(appState.plusTotal)} so'm to'lash", gold: true, onTap: () => Navigator.pop(ctx, true)),
            const SizedBox(height: 8),
            Center(child: Text("Demo: haqiqiy to'lov qilinmaydi", style: TextStyle(fontSize: 12.5, color: c.faint))),
          ]),
        ),
      ),
    );
    if (ok != true || !mounted) return;
    appState.set(() => appState.isPlus = true);
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const PlusSuccessScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => Scaffold(
        body: SafeArea(
          child: Column(children: [
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 6, 20, 16), children: [
                const TopBar(title: "Bee's Plus"),
                const SizedBox(height: 14),
                Seg(items: const ['Oila', 'Shaxsiy shifokor'], value: kind, onChanged: (v) => setState(() => kind = v)),
                const SizedBox(height: 14),
                Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(color: kInk, borderRadius: BorderRadius.circular(22), border: Border.all(color: kYellow.withValues(alpha: .35))),
                  child: Stack(children: [
                    Positioned(right: -60, top: -70, child: Container(width: 200, height: 200, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [kYellow.withValues(alpha: .38), kYellow.withValues(alpha: 0)], stops: const [0, .62])))),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                      child: Row(children: [
                        const BeesMark(height: 48, dark: Colors.white),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(kind == 0 ? 'Oilaviy himoya' : 'Shaxsiy shifokor', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white)),
                            Text(kind == 0 ? "Sug'urtaga o'xshash obuna" : 'Shifokoringiz bilan doimiy aloqa', style: const TextStyle(fontSize: 13, color: Color(0xFFB4B4AC))),
                          ]),
                        ),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          GoldText(kind == 0 ? money(plusPrice) : 'Narx', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                          Text(kind == 0 ? "so'm / oy · 1 kishi" : 'shifokorga qarab', style: const TextStyle(fontSize: 11.5, color: Color(0xFF9C9C95))),
                        ]),
                      ]),
                    ),
                  ]),
                ),
                if (kind == 0) ...[
                  const SizedBox(height: 18),
                  const Text('Kimlar kiradi?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Section(children: [
                    for (final m in appState.members)
                      InkWell(
                        onTap: () => appState.set(() => m.selected = !m.selected),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(children: [
                            Avatar(m.initials, size: 40, color: m.color),
                            const SizedBox(width: 12),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(m.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)), Text(m.sub, style: TextStyle(fontSize: 12.5, color: c.muted))])),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(shape: BoxShape.circle, color: m.selected ? kYellow : null, border: m.selected ? null : Border.all(color: c.faint, width: 1.5)),
                              child: m.selected ? const Icon(Icons.check_rounded, size: 17, color: kInk) : null,
                            ),
                          ]),
                        ),
                      ),
                    InkWell(
                      onTap: () => appState.set(() => appState.members.add(Member('Y', "Yangi a'zo", "Ma'lumot kiritiladi", const Color(0xFFF7E3A1)))),
                      child: const SizedBox(height: 52, child: Row(children: [Icon(Icons.add_rounded, size: 21), SizedBox(width: 12), Text("A'zo qo'shish", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600))])),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                      Expanded(child: Text('${money(plusPrice)} × ${appState.plusCount} kishi', style: TextStyle(fontSize: 14.5, color: c.muted))),
                      Text("${money(appState.plusTotal)} so'm", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -.6)),
                    ]),
                  ),
                ] else ...[
                  const SizedBox(height: 18),
                  for (final d in doctors.take(3))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Tap(
                        radius: 18,
                        color: c.surf,
                        onTap: () => toast(context, '${d.name} — shaxsiy obuna tez orada'),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(children: [
                            Avatar(d.initials, size: 44, color: d.color),
                            const SizedBox(width: 12),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(d.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)), Text(d.spec, style: TextStyle(fontSize: 13, color: c.muted))])),
                            Icon(Icons.chevron_right_rounded, color: c.muted),
                          ]),
                        ),
                      ),
                    ),
                ],
              ]),
            ),
            if (kind == 0)
              Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                decoration: BoxDecoration(color: c.navBg, border: Border(top: BorderSide(color: c.line))),
                child: PrimaryButton("Oyiga ${money(appState.plusTotal)} so'm · To'lash", gold: true, onTap: appState.plusCount == 0 ? null : _pay),
              ),
          ]),
        ),
      ),
    );
  }
}

class PlusSuccessScreen extends StatelessWidget {
  const PlusSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 16),
          child: Column(children: [
            const Spacer(),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: .6, end: 1),
              duration: const Duration(milliseconds: 700),
              curve: Curves.elasticOut,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: const Padding(padding: EdgeInsets.symmetric(horizontal: 30), child: PlusCard(height: 180, status: 'Faol')),
            ),
            const SizedBox(height: 34),
            const Text("Xush kelibsiz,\nPlus a'zosi!", textAlign: TextAlign.center, style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, height: 1.1, letterSpacing: -1)),
            const SizedBox(height: 10),
            Text("${appState.plusCount} a'zo himoyada", style: TextStyle(fontSize: 15, color: c.muted)),
            const Spacer(),
            PrimaryButton('Asosiyga qaytish', onTap: () {
              appState.goTab(0);
              Navigator.of(context).pop();
            }),
          ]),
        ),
      ),
    );
  }
}

// ─── A'zolik (obuna faol) ───────────────────────────

class PlusMemberScreen extends StatelessWidget {
  const PlusMemberScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final rows = [('Holat', 'Faol'), ("A'zolar", '${appState.plusCount} kishi'), ("To'lov", 'Click')];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const TopBar(title: "Bee's Plus"),
            const SizedBox(height: 16),
            const PlusCard(height: 196, status: 'Faol'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(22)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text("Keyingi to'lov · 15 yanvar", style: TextStyle(fontSize: 13, color: c.muted)),
                Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                  Text(money(appState.plusTotal), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -.8)),
                  const SizedBox(width: 6),
                  Text("so'm / oy", style: TextStyle(fontSize: 14, color: c.muted)),
                ]),
                for (final r in rows) ...[
                  const SizedBox(height: 12),
                  Divider(height: 1, color: c.line),
                  const SizedBox(height: 12),
                  Row(children: [Expanded(child: Text(r.$1, style: const TextStyle(fontSize: 14.5))), Text(r.$2, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700))]),
                ],
              ]),
            ),
            const Spacer(),
            PrimaryButton('Plus yordam chati', icon: Icons.support_agent_outlined, onTap: () => toast(context, 'Yordam chati — tez kunda')),
          ]),
        ),
      ),
    );
  }
}
