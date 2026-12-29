import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../api.dart';
import '../app_state.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'click_pay.dart' show payWithClickCard;
import 'services.dart' show DoctorOffersList;

// ─── Asosiy ekrandagi Bee's Plus banneri ────────────

/// Bosh sahifadagi Bee's Plus kartasi: aylanuvchi oltin hoshiya, yaltiroq chiziq,
/// pulslovchi nur va suzuvchi uchqunlar — e'tiborni tortish uchun.
class PlusHero extends StatefulWidget {
  const PlusHero({super.key});

  @override
  State<PlusHero> createState() => _PlusHeroState();
}

class _PlusHeroState extends State<PlusHero> with TickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 4));
  /// Har 4,5 soniyada karta 3D aylanib, orqa tomonida imtiyozlarni ko'rsatadi.
  late final AnimationController _flip = AnimationController(vsync: this, duration: const Duration(milliseconds: 750));
  Timer? _flipTimer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ctrl.stop();
      _ctrl.value = .35;
      _flipTimer?.cancel();
      _flipTimer = null;
    } else {
      if (!_ctrl.isAnimating) _ctrl.repeat();
      _flipTimer ??= Timer.periodic(const Duration(milliseconds: 4500), (_) {
        if (!mounted) return;
        _flip.value < .5 ? _flip.forward() : _flip.reverse();
      });
    }
  }

  @override
  void dispose() {
    _flipTimer?.cancel();
    _flip.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: "Bee's Plus",
      child: GestureDetector(
        onTap: () => openPlus(context),
        child: AnimatedBuilder(
          animation: _flip,
          builder: (context, _) {
            final v = Curves.easeInOutBack.transform(_flip.value).clamp(-.1, 1.1);
            final back = _flip.value >= .5;
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, .0012)
                ..rotateY(math.pi * v),
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.rotationY(back ? math.pi : 0),
                child: _card(back),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _card(bool back) => AnimatedBuilder(
          animation: _ctrl,
          builder: (context, child) {
            final t = _ctrl.value;
            final pulse = .5 + .5 * math.sin(t * 2 * math.pi);
            return Container(
              // Aylanuvchi oltin hoshiya
              padding: const EdgeInsets.all(1.6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: SweepGradient(
                  transform: GradientRotation(t * 2 * math.pi),
                  colors: const [Color(0x00F5C518), Color(0xFFF5C518), Color(0xFFFFF1B8), Color(0xFFD6A000), Color(0x00F5C518), Color(0x00F5C518)],
                  stops: const [0, .12, .2, .3, .42, 1],
                ),
                boxShadow: [BoxShadow(color: kYellow.withValues(alpha: .18 + .22 * pulse), blurRadius: 18 + 16 * pulse, offset: const Offset(0, 10), spreadRadius: -10)],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22.4),
                child: Stack(children: [
                  Positioned.fill(child: Container(color: kInk)),
                  // Pulslovchi nur
                  Positioned(
                    right: -80 + 10 * pulse,
                    top: -90,
                    child: Container(
                      width: 260 + 30 * pulse,
                      height: 260 + 30 * pulse,
                      decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [kYellow.withValues(alpha: .30 + .18 * pulse), kYellow.withValues(alpha: 0)], stops: const [0, .62])),
                    ),
                  ),
                  // Suzuvchi uchqunlar
                  for (final (x, y, size, phase) in const [(.62, .22, 11.0, 0.0), (.84, .62, 8.0, .33), (.72, .82, 6.0, .66), (.93, .2, 7.0, .5)])
                    Positioned.fill(
                      child: Align(
                        alignment: Alignment(x * 2 - 1, (y * 2 - 1) + .06 * math.sin((t + phase) * 2 * math.pi)),
                        child: Opacity(
                          opacity: (.35 + .65 * (.5 + .5 * math.sin((t * 2 + phase) * 2 * math.pi))).clamp(0, 1),
                          child: Icon(Icons.auto_awesome, size: size, color: const Color(0xFFFFE27A)),
                        ),
                      ),
                    ),
                  // Yaltiroq chiziq (har aylanishda bir marta o'tadi)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: FractionalTranslation(
                        translation: Offset(-1.2 + 2.6 * Curves.easeInOut.transform((t * 1.6).clamp(0, 1)), 0),
                        child: Transform.rotate(
                          angle: .35,
                          child: Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(colors: [Color(0x00FFFFFF), Color(0x24FFFFFF), Color(0x00FFFFFF)], stops: [.35, .5, .65]),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  child!,
                ]),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(18),
            // Ikkala tomon bir xil balandlikda turishi uchun ikkalasi ham joy egallaydi.
            child: Stack(children: [
              Visibility(visible: !back, maintainSize: true, maintainAnimation: true, maintainState: true, child: _front()),
              Positioned.fill(child: Visibility(visible: back, child: _back())),
            ]),
          ),
        );

  Widget _front() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const PlusTag(onDark: true),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: .1), borderRadius: BorderRadius.circular(100)),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(CupertinoIcons.checkmark_shield_fill, size: 13, color: kYellow),
                    SizedBox(width: 4),
                    Text('Oilaviy', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                  ]),
                ),
              ]),
              const SizedBox(height: 12),
              const Text('Butun oilangiz\nhimoyada', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, height: 1.1, letterSpacing: -.9, color: Colors.white)),
              const SizedBox(height: 8),
              const Text("Har bir oila a'zosi — alohida himoyada", style: TextStyle(fontSize: 13.5, color: Color(0xFFB4B4AC))),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const _AnimatedPlusPrice(),
                    const Text('oyiga · 1 kishi', style: TextStyle(fontSize: 12, color: Color(0xFF9C9C95))),
                  ]),
                ),
                const _PulseCta(),
              ]),
            ]);

  Widget _back() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text("Bee's Plus bilan", style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -.5, color: Colors.white)),
        const Spacer(),
        for (final (icon, text) in const [
          (CupertinoIcons.checkmark_shield_fill, 'Oila salomatligi himoyasi'),
          (CupertinoIcons.person_3_fill, "Har bir oila a'zosi alohida"),
          (CupertinoIcons.chat_bubble_2_fill, 'Shaxsiy yordam chati'),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(color: kYellow.withValues(alpha: .16), borderRadius: BorderRadius.circular(8)),
                child: Icon(icon, size: 15, color: kYellow),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: Colors.white))),
            ]),
          ),
        const Spacer(),
        Row(children: [
          Expanded(child: GoldText("${money(plusPrice)} so‘m/oy", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -.4))),
          const _PulseCta(),
        ]),
      ]);
}

/// "Ulanish" tugmasi: sekin pulslab turadi.
class _PulseCta extends StatefulWidget {
  const _PulseCta();

  @override
  State<_PulseCta> createState() => _PulseCtaState();
}

class _PulseCtaState extends State<_PulseCta> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ctrl.stop();
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
        scale: Tween(begin: 1.0, end: 1.06).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut)),
        child: SizedBox(
          height: 44,
          child: Tap(
            radius: 14,
            gradient: kGold,
            onTap: () => openPlus(context),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 18),
              child: Center(
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('Ulanish', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: kInk)),
                  SizedBox(width: 4),
                  Icon(CupertinoIcons.arrow_right, size: 16, color: kInk),
                ]),
              ),
            ),
          ),
        ),
      );
}

class _AnimatedPlusPrice extends StatelessWidget {
  const _AnimatedPlusPrice();

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: .92, end: 1),
    duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 620),
    curve: Curves.easeOutBack,
    builder: (_, scale, child) => Transform.scale(scale: scale, alignment: Alignment.centerLeft, child: child),
    child: GoldText("${money(plusPrice)} so‘m", style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -.7)),
  );
}

Future<void> showPlusOffer(BuildContext context) => showModalBottomSheet<void>(context: context, useRootNavigator: true, isScrollControlled: true, useSafeArea: true,
  showDragHandle: true, backgroundColor: context.c.bg,
  builder: (sheet) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const PlusHero(),
      const SizedBox(height: 16),
      PrimaryButton('Bee’s Plus shartlarini ko‘rish', gold: true, onTap: () {
        Navigator.of(sheet).pop();
        openPlus(context);
      }),
      GhostButton('Keyinroq', onTap: () => Navigator.of(sheet).pop()),
    ]),
  ),
);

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
                Text("${appState.plusPersons ?? appState.plusCount} a'zo himoyada", style: const TextStyle(fontSize: 13, color: Color(0xFF4A3A00))),
              ]),
            ),
            const Icon(CupertinoIcons.chevron_forward, color: kInk),
          ]),
        ),
      );
}

void openPlus(BuildContext context) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => appState.isPlus ? const PlusMemberScreen() : const PlusScreen()));
}

// ─── Oltin a'zolik kartasi ──────────────────────────

class PlusCard extends StatelessWidget {
  const PlusCard({super.key, this.height = 176, this.angle = 0, this.status, this.label = "OILAVIY A'ZOLIK", this.number});
  final double height;
  final double angle;
  final String? status;
  /// Faol obunada — obuna raqamining oxirgi 4 belgisi (reklama kartalarida ko'rsatilmaydi).
  final String label;
  final String? number;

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
            const Positioned(right: 24, bottom: 22, child: Icon(CupertinoIcons.sparkles, size: 40, color: kYellow)),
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
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 1, color: Color(0xB3141414))),
                  const SizedBox(height: 3),
                  Text(number == null ? "Bee's Plus" : '•••• $number', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: 2.4, color: kInk)),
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
            Align(alignment: Alignment.centerRight, child: CircleBtn(CupertinoIcons.xmark, tooltip: 'Yopish', onTap: () => Navigator.of(context).pop())),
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
            const _Perk(CupertinoIcons.checkmark_shield, 'Oila salomatligi himoyasi', 'Har bir a’zo alohida himoyada'),
            const SizedBox(height: 14),
            const _Perk(CupertinoIcons.person_3, "Har bir a'zo alohida", "Turmush o'rtog'i, farzandlar"),
            const SizedBox(height: 14),
            const _Perk(CupertinoIcons.chat_bubble_2, 'Shaxsiy yordam chati', "Faqat Plus a'zolari uchun"),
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

/// Bee's Plus arizasidagi bitta odam (API rejimi): server har bir a'zoni JSHSHIR bilan ro'yxatga oladi.
class _PlusPerson {
  _PlusPerson({this.firstName = '', this.lastName = '', this.relation = ''});
  String firstName, lastName, relation;
  String pnfl = '';
  static final _pnflRe = RegExp(r'^\d{14}$');
  bool get valid => firstName.trim().isNotEmpty && lastName.trim().isNotEmpty && _pnflRe.hasMatch(pnfl);
  String get fullName => '$firstName $lastName'.trim();
  String get initials => (firstName.trim().isEmpty ? '?' : firstName.trim()[0]).toUpperCase();
}

enum _PayMethod { cash, click, becoin }

class _PlusScreenState extends State<PlusScreen> {
  int kind = 0;
  bool busy = false;
  late final List<_PlusPerson> people = [_PlusPerson(firstName: appState.firstName, lastName: appState.lastName, relation: "O'zim")];

  /// Tanlangan muddat (oy). Sotuvda bo'lmasa — eng qisqa sotuvdagi muddat.
  int months = 1;
  (int, int) get term {
    final tiers = appState.plusTiers;
    return tiers.firstWhere((t) => t.$1 == months, orElse: () => tiers.isEmpty ? (1, plusPrice) : tiers.first);
  }

  int get count => apiEnabled ? people.length : appState.plusCount;
  int get total => count * term.$2;
  String get termName => '${term.$1} oylik';

  Future<void> _editPerson(int? index) async {
    final isNew = index == null;
    final p = isNew ? _PlusPerson(relation: 'Farzandim') : people[index];
    final self = index == 0;
    final first = TextEditingController(text: p.firstName);
    final last = TextEditingController(text: p.lastName);
    final pnfl = TextEditingController(text: p.pnfl);
    var relation = p.relation;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheet) {
        final c = ctx.c;
        final taken = people.where((o) => !identical(o, p)).map((o) => o.pnfl).toSet();
        final pnflOk = _PlusPerson._pnflRe.hasMatch(pnfl.text);
        final dup = pnflOk && taken.contains(pnfl.text);
        final ok = first.text.trim().isNotEmpty && last.text.trim().isNotEmpty && pnflOk && !dup;
        Widget field(TextEditingController ctl, String hint, {bool digits = false}) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: CupertinoTextField(
                controller: ctl,
                placeholder: hint,
                keyboardType: digits ? TextInputType.number : TextInputType.name,
                textCapitalization: digits ? TextCapitalization.none : TextCapitalization.words,
                maxLength: digits ? 14 : 100,
                inputFormatters: digits ? [FilteringTextInputFormatter.digitsOnly] : null,
                onChanged: (_) => setSheet(() {}),
                padding: const EdgeInsets.all(14),
                style: TextStyle(fontSize: 16, color: c.text),
                decoration: BoxDecoration(color: c.fill, borderRadius: BorderRadius.circular(12)),
              ),
            );
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(self ? "Sizning ma'lumotlaringiz" : (isNew ? "Oila a'zosini qo'shish" : "A'zo ma'lumotlari"),
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -.5)),
            const SizedBox(height: 12),
            if (!self) ...[
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final r in const ["Turmush o'rtog'im", 'Farzandim', 'Ota-onam', 'Boshqa'])
                  Chip2(r, selected: relation == r, onTap: () => setSheet(() => relation = r)),
              ]),
              const SizedBox(height: 12),
            ],
            field(first, 'Ism'),
            field(last, 'Familiya'),
            field(pnfl, 'JSHSHIR — 14 ta raqam', digits: true),
            Text(dup ? "Bu JSHSHIR allaqachon qo'shilgan" : 'JSHSHIR — pasport yoki ID-kartadagi 14 xonali shaxsiy raqam',
                style: TextStyle(fontSize: 12.5, color: dup ? const Color(0xFFFF3B30) : c.muted)),
            const SizedBox(height: 14),
            PrimaryButton('Saqlash', gold: ok, onTap: ok ? () => Navigator.pop(ctx, true) : null),
          ]),
        );
      }),
    );
    if (saved != true || !mounted) return;
    setState(() {
      p
        ..firstName = first.text.trim()
        ..lastName = last.text.trim()
        ..pnfl = pnfl.text
        ..relation = relation;
      if (isNew) people.add(p);
    });
  }

  Future<int?> _becoinBalance() async {
    final uid = appState.userId;
    if (!apiEnabled || uid == null) return null;
    try {
      final m = await api.getMap('/users/${Uri.encodeComponent(uid)}/becoin', token: appState.accessToken);
      return (m['balance'] as num?)?.toInt();
    } catch (_) {
      return null;
    }
  }

  Future<_PayMethod?> _chooseMethod() => showModalBottomSheet<_PayMethod>(
        context: context,
        useRootNavigator: true,
        showDragHandle: false, // tutqich sheet ichida chiziladi
        backgroundColor: context.c.card,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
        builder: (_) => _PayMethodSheet(total: total, balance: _becoinBalance()),
      );

  Future<void> _pay() async {
    if (apiEnabled) {
      final bad = people.indexWhere((p) => !p.valid);
      if (bad >= 0) {
        toast(context, "Har bir a'zoning ismi, familiyasi va JSHSHIR raqamini kiriting");
        await _editPerson(bad);
        return;
      }
      final pn = people.map((p) => p.pnfl).toList();
      if (pn.toSet().length != pn.length) {
        await _showError('Bir xil JSHSHIR ikki marta kiritilgan', title: 'Tekshiring');
        return;
      }
      if (appState.plusPlanId == null) await appState.loadPlusPrice();
      if (!mounted) return;
      if (appState.plusPlanId == null) {
        await _showError("Bee's Plus hozircha mavjud emas. Keyinroq urinib ko'ring", title: 'Sotuvda emas');
        return;
      }
    }
    final method = await _chooseMethod();
    if (method == null || !mounted) return;
    if (!apiEnabled) {
      if (method == _PayMethod.cash) {
        await Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => PlusCashScreen(total: total)));
      } else {
        await _done();
      }
      return;
    }
    await _submit(method);
  }

  /// Ariza yaratiladi, keyin tanlangan usul: BeCoin (darhol), Click karta (darhol) yoki naqd (panelda tasdiqlanadi).
  Future<void> _submit(_PayMethod method) async {
    setState(() => busy = true);
    try {
      final token = appState.accessToken;
      final holder = people.first;
      final purchase = await api.post('/clinic-insurance/plans/${Uri.encodeComponent(appState.plusPlanId!)}/purchase', {
        'holderFirstName': holder.firstName.trim(),
        'holderLastName': holder.lastName.trim(),
        'holderPhone': appState.phone.isEmpty ? '' : '+998${appState.phone}',
        'holderPnfl': holder.pnfl,
        'durationMonths': term.$1,
        'members': [
          for (final p in people) {'firstName': p.firstName.trim(), 'lastName': p.lastName.trim(), 'pnfl': p.pnfl, 'relation': p.relation},
        ],
      }, token: token);
      final id = Uri.encodeComponent(purchase['id']?.toString() ?? '');
      final payments = (purchase['payments'] as List?) ?? const [];
      final paymentId = payments.isEmpty ? null : (payments.first as Map)['id']?.toString();
      final clinic = (purchase['clinic'] as Map?)?['nameUz']?.toString();
      if (!mounted) return;
      switch (method) {
        case _PayMethod.becoin:
          await api.post('/clinic-insurance/purchases/$id/pay-becoin', {}, token: token);
          if (mounted) await _done();
        case _PayMethod.click:
          final paid = await payWithClickCard(context, target: 'insurance', id: paymentId, amount: total, title: "Bee's Plus");
          if (!mounted) return;
          if (paid) {
            await _done();
          } else {
            await _showError("Karta orqali to'lov yakunlanmadi. Qayta urinib ko'rishingiz mumkin");
          }
        case _PayMethod.cash:
          await api.post('/clinic-insurance/purchases/$id/pay-cash', {}, token: token);
          if (mounted) await Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => PlusCashScreen(total: total, clinic: clinic)));
      }
    } catch (e) {
      // Snackbar pastki panel ortida qolib ketishi mumkin — to'lov xatosi aniq ko'rinadigan oynada.
      if (mounted) await _showError(e is ApiException ? e.message : "Internet aloqasini tekshirib, qayta urinib ko'ring");
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _showError(String message, {String title = "To'lov amalga oshmadi"}) => showCupertinoDialog<void>(
        context: context,
        useRootNavigator: true,
        builder: (ctx) => CupertinoAlertDialog(
          title: Text(title),
          content: Padding(padding: const EdgeInsets.only(top: 6), child: Text(message)),
          actions: [CupertinoDialogAction(isDefaultAction: true, onPressed: () => Navigator.pop(ctx), child: const Text('Yopish'))],
        ),
      );

  Future<void> _done() async {
    final persons = count;
    appState.set(() {
      appState.isPlus = true;
      appState.plusPersons = persons;
    });
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => PlusSuccessScreen(persons: persons)));
  }

  /// 1 / 3 / 6 / 12 oylik tanlovi: butun muddat narxi, oylik hisobi va oylikka nisbatan chegirma.
  Widget _termPicker(BuildContext context) {
    final c = context.c;
    final tiers = appState.plusTiers;
    final monthly = tiers.where((t) => t.$1 == 1).map((t) => t.$2).firstOrNull ?? plusPrice;
    return Row(children: [
      for (final (i, t) in tiers.indexed) ...[
        if (i > 0) const SizedBox(width: 8),
        Expanded(
          child: Tap(
            radius: 16,
            color: c.surf,
            border: Border.all(color: term.$1 == t.$1 ? kYellow : Colors.transparent, width: 2),
            onTap: () => setState(() => months = t.$1),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
              child: Column(children: [
                Text('${t.$1} oy', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                FittedBox(child: Text(money(t.$2), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                Builder(builder: (_) {
                  final off = t.$1 > 1 && monthly > 0 ? ((1 - t.$2 / (monthly * t.$1)) * 100).round() : 0;
                  return Text(off > 0 ? '−$off%' : (t.$1 == 1 ? 'har oy' : '${money((t.$2 / t.$1).round())}/oy'),
                      style: TextStyle(fontSize: 11.5, fontWeight: off > 0 ? FontWeight.w700 : FontWeight.w500, color: off > 0 ? c.ok : c.muted));
                }),
              ]),
            ),
          ),
        ),
      ],
    ]);
  }

  Widget _personRow(BuildContext context, int i, _PlusPerson p) {
    final c = context.c;
    return InkWell(
      onTap: () => _editPerson(i),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          Avatar(p.initials, size: 40, color: i == 0 ? kYellow : const Color(0xFFF7E3A1)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.fullName.isEmpty ? 'Ism kiritilmagan' : p.fullName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              Text(p.valid ? '${p.relation} · JSHSHIR ••••${p.pnfl.substring(10)}' : '${p.relation} · JSHSHIR kiriting',
                  style: TextStyle(fontSize: 12.5, color: p.valid ? c.muted : c.warn)),
            ]),
          ),
          if (i > 0)
            IconButton(
              tooltip: "Olib tashlash",
              onPressed: () => setState(() => people.removeAt(i)),
              icon: Icon(CupertinoIcons.minus_circle, color: c.muted),
            )
          else
            Padding(padding: const EdgeInsets.all(12), child: Icon(CupertinoIcons.pencil, size: 18, color: c.muted)),
        ]),
      ),
    );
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
                            Text(kind == 0 ? "Har bir oila a'zosi — alohida himoyada" : 'Shifokoringiz bilan doimiy aloqa', style: const TextStyle(fontSize: 13, color: Color(0xFFB4B4AC))),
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
                  if (appState.plusTiers.length > 1) ...[
                    const SizedBox(height: 18),
                    const Text('Muddat', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    _termPicker(context),
                  ],
                  const SizedBox(height: 18),
                  const Text('Kimlar kiradi?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Section(children: [
                    if (apiEnabled) ...[
                      for (final (i, p) in people.indexed) _personRow(context, i, p),
                      InkWell(
                        onTap: () => _editPerson(null),
                        child: const SizedBox(height: 52, child: Row(children: [Icon(CupertinoIcons.add, size: 21), SizedBox(width: 12), Text("A'zo qo'shish", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600))])),
                      ),
                    ] else ...[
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
                              child: m.selected ? const Icon(CupertinoIcons.checkmark, size: 17, color: kInk) : null,
                            ),
                          ]),
                        ),
                      ),
                    InkWell(
                      onTap: () => appState.set(() => appState.members.add(Member('Y', "Yangi a'zo", "Ma'lumot kiritiladi", const Color(0xFFF7E3A1)))),
                      child: const SizedBox(height: 52, child: Row(children: [Icon(CupertinoIcons.add, size: 21), SizedBox(width: 12), Text("A'zo qo'shish", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600))])),
                    ),
                    ],
                  ]),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                      Expanded(child: Text('${money(term.$2)} × $count kishi', style: TextStyle(fontSize: 14.5, color: c.muted))),
                      Text("${money(total)} so'm", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -.6)),
                    ]),
                  ),
                ] else ...[
                  const SizedBox(height: 18),
                  // Serverdagi obuna ochgan shifokorlar (demo ro'yxat emas).
                  const DoctorOffersList(),
                ],
              ]),
            ),
            if (kind == 0)
              Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                decoration: BoxDecoration(color: c.navBg, border: Border(top: BorderSide(color: c.line))),
                child: PrimaryButton("${money(total)} so'm · $termName · To'lash", gold: true, loading: busy, onTap: count == 0 || busy ? null : _pay),
              ),
          ]),
        ),
      ),
    );
  }
}

/// To'lov usulini tanlash oynasi. Tanlov o'z holatida saqlanadi — usul almashganda tugma darhol ishlaydi.
class _PayMethodSheet extends StatefulWidget {
  const _PayMethodSheet({required this.total, required this.balance});
  final int total;
  final Future<int?> balance;

  @override
  State<_PayMethodSheet> createState() => _PayMethodSheetState();
}

class _PayMethodSheetState extends State<_PayMethodSheet> {
  _PayMethod picked = _PayMethod.click;
  int? balance;
  bool loadingBalance = true;

  int get total => widget.total;

  @override
  void initState() {
    super.initState();
    widget.balance.then((v) => v, onError: (_) => null).then((v) {
      if (mounted) setState(() {
        balance = v;
        loadingBalance = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final bal = balance;
    final loading = apiEnabled && loadingBalance;
    final enoughCoin = !apiEnabled || (bal != null && bal >= total);
    if (picked == _PayMethod.becoin && !enoughCoin) picked = _PayMethod.click;
    final coinSub = !apiEnabled
        ? 'Balansdan'
        : loading
            ? 'Balans tekshirilmoqda…'
            : bal == null
                ? "Balansni olib bo'lmadi"
                : "Balans: ${money(bal)} so'm${enoughCoin ? '' : ' · yetarli emas'}";
    final options = <(_PayMethod, String, String, Color, bool)>[
      (_PayMethod.cash, 'Naqd', "Klinika kassasida to'laysiz", const Color(0xFF34C759), true),
      (_PayMethod.click, 'Click', 'Karta orqali — darhol faollashadi', const Color(0xFF0F6FFF), true),
      (_PayMethod.becoin, 'BeCoin', coinSub, kYellow, enoughCoin),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 30),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(child: Container(width: 40, height: 5, decoration: BoxDecoration(color: c.line, borderRadius: BorderRadius.circular(3)))),
        const SizedBox(height: 18),
        const Text("To'lov usuli", style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        for (final (m, name, sub, color, enabled) in options)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Opacity(
              opacity: enabled ? 1 : .5,
              child: Tap(
                radius: 18,
                color: c.surf,
                border: Border.all(color: picked == m ? kYellow : Colors.transparent, width: 2),
                onTap: enabled ? () => setState(() => picked = m) : null,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    Container(
                      width: 44,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(9)),
                      child: m == _PayMethod.cash
                          ? const Icon(CupertinoIcons.money_dollar, size: 20, color: Colors.white)
                          : Text(m == _PayMethod.click ? 'Click' : 'B',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: m == _PayMethod.click ? Colors.white : kInk)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                        Text(sub, style: TextStyle(fontSize: 12.5, color: c.muted)),
                      ]),
                    ),
                    if (picked == m) const Icon(CupertinoIcons.checkmark_circle_fill, color: kYellow),
                  ]),
                ),
              ),
            ),
          ),
        const SizedBox(height: 10),
        PrimaryButton(
          picked == _PayMethod.cash ? 'Ariza yuborish' : "${money(total)} so'm to'lash",
          gold: true,
          onTap: () => Navigator.pop(context, picked),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            !apiEnabled
                ? "Demo: haqiqiy to'lov qilinmaydi"
                : picked == _PayMethod.cash
                    ? "Obuna to'lov qabul qilingach faollashadi"
                    : 'Obuna to‘lovdan so‘ng darhol faollashadi',
            style: TextStyle(fontSize: 12.5, color: c.faint),
          ),
        ),
      ]),
    );
  }
}

class PlusSuccessScreen extends StatelessWidget {
  const PlusSuccessScreen({super.key, this.persons});
  final int? persons;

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
            Text("${persons ?? appState.plusCount} a'zo himoyada", style: TextStyle(fontSize: 15, color: c.muted)),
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

/// Naqd to'lov tanlanganda: ariza qabul qilindi, obuna to'lov qabul qilingach (Bee's Plus panelida) faollashadi.
class PlusCashScreen extends StatelessWidget {
  const PlusCashScreen({super.key, required this.total, this.clinic});
  final int total;
  final String? clinic;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final where = (clinic ?? '').isEmpty ? 'klinika kassasida' : '«$clinic» kassasida';
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 16),
          child: Column(children: [
            const Spacer(),
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(color: c.okBg, shape: BoxShape.circle),
              child: Icon(CupertinoIcons.checkmark_alt, size: 48, color: c.ok),
            ),
            const SizedBox(height: 28),
            const Text('Arizangiz qabul qilindi', textAlign: TextAlign.center, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, height: 1.1, letterSpacing: -1)),
            const SizedBox(height: 12),
            Text("To'lov — ${money(total)} so'm. Uni $where naqd to'lang.\nTo'lov qabul qilingach Bee's Plus faollashadi va sizga xabar keladi.",
                textAlign: TextAlign.center, style: TextStyle(fontSize: 15, height: 1.4, color: c.muted)),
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

class PlusMemberScreen extends StatefulWidget {
  const PlusMemberScreen({super.key});

  @override
  State<PlusMemberScreen> createState() => _PlusMemberScreenState();
}

/// Faol obuna — serverdagi haqiqiy ma'lumot: a'zolar, amal qilish muddati, to'lov usuli, klinika.
class _PlusMemberScreenState extends State<PlusMemberScreen> {
  late Future<Map<String, dynamic>?> purchase = _load();

  static const _live = {'ACTIVE', 'APPROVED', 'INSURANCE_ACTIVATED', 'MEDICAL_CHECK_PASSED', 'WAITING_MEDICAL_CHECK'};
  static const _months = ['yanvar', 'fevral', 'mart', 'aprel', 'may', 'iyun', 'iyul', 'avgust', 'sentabr', 'oktabr', 'noyabr', 'dekabr'];

  Future<Map<String, dynamic>?> _load() async {
    if (!apiEnabled) {
      return {
        'id': 'demo-2048',
        'status': 'ACTIVE',
        'durationMonths': 1,
        'totalPrice': appState.plusTotal,
        'endDate': DateTime.now().add(const Duration(days: 30)).toIso8601String(),
        'members': [
          {'firstName': appState.firstName, 'lastName': appState.lastName, 'relation': "O'zim", 'pnfl': '00000000000000'},
        ],
        'payments': [
          {'status': 'PAID', 'paymentMethod': 'CLICK'},
        ],
      };
    }
    final uid = appState.userId;
    if (uid == null) return null;
    final list = await api.list('/clinic-insurance/purchases/my/${Uri.encodeComponent(uid)}', token: appState.accessToken);
    for (final p in list) {
      if (_live.contains(p['status'])) return p;
    }
    return null;
  }

  static String _date(String? iso) {
    final d = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
    return d == null ? '—' : '${d.day}-${_months[d.month - 1]} ${d.year}';
  }

  static String _method(String? m) => switch (m) {
        'CLICK' => 'Click',
        'BECOIN' => 'BeCoin',
        'CASH' => 'Naqd',
        'PAYME' => 'Payme',
        null || '' => '—',
        _ => m,
      };

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<Map<String, dynamic>?>(
          future: purchase,
          builder: (context, snap) {
            final p = snap.data;
            Widget body;
            if (snap.connectionState != ConnectionState.done) {
              body = const Expanded(child: Center(child: CupertinoActivityIndicator()));
            } else if (snap.hasError || p == null) {
              body = Expanded(
                child: Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(snap.hasError ? "Ma'lumotni yuklab bo'lmadi" : 'Faol obuna topilmadi', style: TextStyle(fontSize: 15, color: c.muted)),
                    const SizedBox(height: 12),
                    CupertinoButton(onPressed: () => setState(() => purchase = _load()), child: const Text('Qayta urinish')),
                  ]),
                ),
              );
            } else {
              body = Expanded(child: _details(c, p));
            }
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const TopBar(title: "Bee's Plus"),
                const SizedBox(height: 16),
                body,
              ]),
            );
          },
        ),
      ),
    );
  }

  Widget _details(BC c, Map<String, dynamic> p) {
    final members = ((p['members'] as List?) ?? const []).cast<Map>();
    final payments = ((p['payments'] as List?) ?? const []).cast<Map>();
    final paid = payments.where((x) => x['status'] == 'PAID').toList();
    final lastPaid = paid.isEmpty ? null : paid.last;
    final id = p['id']?.toString() ?? '';
    final number = id.replaceAll('-', '').toUpperCase();
    final end = DateTime.tryParse(p['endDate']?.toString() ?? '')?.toLocal();
    final daysLeft = end == null ? null : end.difference(DateTime.now()).inDays;
    final months = (p['durationMonths'] as num?)?.toInt() ?? 1;
    final clinic = (p['clinic'] as Map?)?['nameUz']?.toString();
    final rows = [
      ('Muddat', '$months oylik'),
      ("To'lov", _method(lastPaid?['paymentMethod']?.toString())),
      if (clinic != null) ('Klinika', clinic),
    ];
    return ListView(padding: EdgeInsets.zero, children: [
      PlusCard(
        height: 196,
        status: 'Faol',
        label: members.length > 1 ? "OILAVIY A'ZOLIK" : "SHAXSIY A'ZOLIK",
        number: number.length >= 4 ? number.substring(number.length - 4) : number,
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(22)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Amal qiladi', style: TextStyle(fontSize: 13, color: c.muted)),
          const SizedBox(height: 2),
          Text(end == null ? "To'lov tasdiqlanmoqda" : '${_date(p['endDate']?.toString())} gacha',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -.6)),
          if (daysLeft != null) Text(daysLeft >= 0 ? '$daysLeft kun qoldi' : 'Muddati tugagan', style: TextStyle(fontSize: 13.5, color: daysLeft <= 7 ? const Color(0xFFFF9500) : c.muted)),
          for (final r in rows) ...[
            const SizedBox(height: 12),
            Divider(height: 1, color: c.line),
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.$1, style: const TextStyle(fontSize: 14.5)),
              const SizedBox(width: 16),
              Expanded(child: Text(r.$2, textAlign: TextAlign.right, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700))),
            ]),
          ],
        ]),
      ),
      const SizedBox(height: 20),
      Text("A'zolar · ${members.length} kishi", style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      const SizedBox(height: 10),
      Container(
        decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(22)),
        child: Column(children: [
          for (var i = 0; i < members.length; i++) ...[
            if (i > 0) Padding(padding: const EdgeInsets.only(left: 66), child: Divider(height: 1, color: c.line)),
            _memberRow(c, members[i]),
          ],
        ]),
      ),
      const SizedBox(height: 20),
      PrimaryButton('Plus yordam chati', icon: CupertinoIcons.chat_bubble_2, onTap: () => toast(context, 'Yordam chati — tez kunda')),
    ]);
  }

  Widget _memberRow(BC c, Map m) {
    final name = '${m['firstName'] ?? ''} ${m['lastName'] ?? ''}'.trim();
    final pnfl = m['pnfl']?.toString() ?? '';
    final relation = m['relation']?.toString() ?? '';
    final sub = [if (relation.isNotEmpty) relation, if (pnfl.length >= 4) 'JSHSHIR ••••${pnfl.substring(pnfl.length - 4)}'].join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: kYellow, shape: BoxShape.circle),
          child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kInk)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name.isEmpty ? "A'zo" : name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            if (sub.isNotEmpty) Text(sub, style: TextStyle(fontSize: 12.5, color: c.muted)),
          ]),
        ),
      ]),
    );
  }
}
