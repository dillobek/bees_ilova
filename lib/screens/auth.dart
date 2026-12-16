import 'dart:async';
import 'package:flutter/material.dart';
import '../api.dart';
import '../app_state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'shell.dart';

/// Demo: shu raqam "bot orqali ro'yxatdan o'tgan" deb hisoblanadi.
const demoExistingPhone = '901234567';

// ─── Xush kelibsiz + til ────────────────────────────

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    const langs = [["O'zbekcha", 'UZ'], ['English', 'EN'], ['Русский', 'RU']];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(children: [
            Expanded(
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const BeesLogo(height: 96),
                  const SizedBox(height: 20),
                  Text("Sog'lig'ingiz — bitta ilovada", style: TextStyle(fontSize: 16, color: c.muted)),
                ]),
              ),
            ),
            Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.only(left: 4, bottom: 10), child: Text('TIL', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.muted, letterSpacing: .5)))),
            ListenableBuilder(
              listenable: appState,
              builder: (context, _) => Section(children: [
                for (final l in langs)
                  InkWell(
                    onTap: () => appState.set(() => appState.lang = l[1]),
                    child: SizedBox(
                      height: 56,
                      child: Row(children: [
                        Expanded(child: Text(l[0], style: TextStyle(fontSize: 16, fontWeight: appState.lang == l[1] ? FontWeight.w700 : FontWeight.w500))),
                        Text(l[1], style: TextStyle(fontSize: 13, color: c.muted)),
                        const SizedBox(width: 12),
                        _Radio(on: appState.lang == l[1]),
                      ]),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 70),
            PrimaryButton('Davom etish', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PhoneScreen()))),
          ]),
        ),
      ),
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.on});
  final bool on;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: on ? kYellow : null,
          border: on ? null : Border.all(color: context.c.faint, width: 1.5),
        ),
        child: on ? const Icon(Icons.check_rounded, size: 16, color: kInk) : null,
      );
}

// ─── Telefon raqam: Kirish / Ro'yxatdan o'tish ──────

class PhoneScreen extends StatefulWidget {
  const PhoneScreen({super.key});

  @override
  State<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends State<PhoneScreen> {
  int mode = 1; // 0 = Kirish, 1 = Ro'yxatdan o'tish
  String digits = '';

  String get formatted {
    final d = digits;
    final parts = <String>[];
    if (d.isNotEmpty) parts.add(d.substring(0, d.length.clamp(0, 2)));
    if (d.length > 2) parts.add(d.substring(2, d.length.clamp(2, 5)));
    if (d.length > 5) parts.add(d.substring(5, d.length.clamp(5, 7)));
    if (d.length > 7) parts.add(d.substring(7));
    return parts.join(' ');
  }

  bool loading = false;

  String get e164 => '+998$digits';

  void _openOtp({required bool isNew, String? challengeId, int resendIn = 60}) {
    appState.phone = digits;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => OtpScreen(phone: formatted, e164: e164, isNew: isNew, challengeId: challengeId, resendIn: resendIn),
    ));
  }

  /// SMS so'rash. API'da: register + raqam bor → 409 PHONE_EXISTS, login + raqam yo'q → 404 PHONE_NOT_REGISTERED.
  Future<void> _request(int forMode) async {
    if (!apiEnabled) {
      final exists = digits == demoExistingPhone;
      if (forMode == 1 && exists) return _showExists();
      if (forMode == 0 && !exists) return _notRegistered();
      return _openOtp(isNew: forMode == 1);
    }
    setState(() => loading = true);
    try {
      final ch = await api.phoneStart(e164, forMode == 0 ? 'login' : 'register');
      if (!mounted) return;
      _openOtp(isNew: forMode == 1, challengeId: ch.challengeId, resendIn: ch.resendIn);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'PHONE_EXISTS') {
        _showExists();
      } else if (e.code == 'PHONE_NOT_REGISTERED') {
        _notRegistered();
      } else {
        toast(context, e.message);
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _notRegistered() {
    setState(() => mode = 1);
    toast(context, "Bu raqam ro'yxatdan o'tmagan — ro'yxatdan o'ting");
  }

  void _submit() {
    if (digits.length != 9 || loading) return;
    _request(mode);
  }

  void _showExists() {
    final c = context.c;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.card,
      barrierColor: Colors.black54,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 34),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 5, decoration: BoxDecoration(color: c.line, borderRadius: BorderRadius.circular(3))),
          const SizedBox(height: 22),
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(color: c.warnBg, borderRadius: BorderRadius.circular(26)),
            child: Icon(Icons.how_to_reg_outlined, size: 34, color: c.warn),
          ),
          const SizedBox(height: 16),
          const Text("Raqam ro'yxatdan o'tgan", style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -.6)),
          const SizedBox(height: 6),
          Text('+998 $formatted · hisobingizga kiring', style: TextStyle(fontSize: 15, color: c.muted)),
          const SizedBox(height: 20),
          PrimaryButton('Kirish', onTap: () {
            Navigator.of(ctx).pop();
            setState(() => mode = 0);
            _request(0);
          }),
          const SizedBox(height: 6),
          GhostButton('Boshqa raqam', onTap: () {
            Navigator.of(ctx).pop();
            setState(() => digits = '');
          }),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 6, 24, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  CircleBtn(Icons.arrow_back_ios_new_rounded, tooltip: 'Orqaga', onTap: () => Navigator.of(context).maybePop()),
                  const Spacer(),
                  const BeesMark(height: 34),
                  const Spacer(),
                  Container(
                    width: 44,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(10)),
                    child: Text(appState.lang, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  ),
                ]),
                const SizedBox(height: 18),
                Seg(items: const ['Kirish', "Ro'yxatdan o'tish"], value: mode, onChanged: (v) => setState(() => mode = v)),
                const SizedBox(height: 24),
                const Text('Telefon raqamingiz', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -1)),
                const SizedBox(height: 6),
                Text('SMS orqali kod yuboramiz', style: TextStyle(fontSize: 15, color: c.muted)),
                const SizedBox(height: 18),
                Container(
                  height: 60,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(18), border: Border.all(color: kYellow, width: 2)),
                  child: Row(children: [
                    const _UzFlag(),
                    const SizedBox(width: 12),
                    Text('+998', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w600, color: c.muted)),
                    const SizedBox(width: 12),
                    Text(formatted, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w600, letterSpacing: .4)),
                    Container(width: 2, height: 24, margin: const EdgeInsets.only(left: 2), color: kYellow),
                  ]),
                ),
                if (!apiEnabled) ...[
                  const SizedBox(height: 12),
                  Text("Demo: 90 123 45 67 — ro'yxatdan o'tgan raqam", style: TextStyle(fontSize: 12.5, color: c.muted)),
                ],
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
            child: PrimaryButton(loading ? 'Yuborilmoqda…' : 'Kod olish', onTap: digits.length == 9 && !loading ? _submit : null),
          ),
          Keypad(
            onKey: (k) => setState(() {
              if (digits.length < 9) digits += k;
            }),
            onDelete: () => setState(() {
              if (digits.isNotEmpty) digits = digits.substring(0, digits.length - 1);
            }),
          ),
        ]),
      ),
    );
  }
}

class _UzFlag extends StatelessWidget {
  const _UzFlag();

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: SizedBox(
          width: 26,
          height: 18,
          child: Column(children: [
            Expanded(child: Container(color: const Color(0xFF1EB5E6))),
            Container(height: 1, color: const Color(0xFFCE1126)),
            Expanded(child: Container(color: Colors.white)),
            Container(height: 1, color: const Color(0xFFCE1126)),
            Expanded(child: Container(color: const Color(0xFF1EB53A))),
          ]),
        ),
      );
}

// ─── SMS kod ────────────────────────────────────────

class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key, required this.phone, required this.e164, required this.isNew, this.challengeId, this.resendIn = 60});
  final String phone; // ko'rsatish uchun: "90 123 45 67"
  final String e164; // "+998901234567"
  final bool isNew;
  final String? challengeId; // API rejimida
  final int resendIn;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  String code = '';
  int seconds = 60;
  Timer? _t;
  String? challengeId;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    challengeId = widget.challengeId;
    _start(widget.resendIn);
  }

  Future<void> _resend() async {
    if (!apiEnabled) return setState(() => _start(60));
    setState(() => busy = true);
    try {
      final ch = await api.phoneStart(widget.e164, widget.isNew ? 'register' : 'login');
      if (!mounted) return;
      setState(() {
        challengeId = ch.challengeId;
        code = '';
        _start(ch.resendIn);
      });
      toast(context, 'Yangi kod yuborildi');
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _verify() async {
    if (!apiEnabled) {
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      if (widget.isNew) {
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfileSetupScreen()));
      } else {
        enterApp(context);
      }
      return;
    }
    setState(() => busy = true);
    try {
      final r = await api.phoneVerify(challengeId!, code);
      if (!mounted) return;
      if (r.needsProfile) {
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProfileSetupScreen(registrationToken: r.registrationToken)));
      } else {
        appState.signIn(r.accessToken!, r.user);
        enterApp(context);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => code = '');
      toast(context, e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _start(int from) {
    _t?.cancel();
    seconds = from;
    _t = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => seconds = seconds > 0 ? seconds - 1 : 0);
      if (seconds == 0) t.cancel();
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  void _onKey(String k) {
    if (code.length >= 6 || busy) return;
    setState(() => code += k);
    if (code.length == 6) _verify();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 6, 24, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                CircleBtn(Icons.arrow_back_ios_new_rounded, tooltip: 'Orqaga', onTap: () => Navigator.of(context).maybePop()),
                const SizedBox(height: 24),
                const Text('Kodni kiriting', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -1)),
                const SizedBox(height: 6),
                Row(children: [
                  Text('+998 ${widget.phone} · ', style: TextStyle(fontSize: 15, color: c.muted)),
                  GestureDetector(onTap: () => Navigator.of(context).maybePop(), child: const Text("O'zgartirish", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
                ]),
                const SizedBox(height: 24),
                Row(children: [
                  for (var i = 0; i < 6; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        height: 60,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: c.surf,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: i == code.length ? kYellow : Colors.transparent, width: 2),
                        ),
                        child: Text(i < code.length ? code[i] : '', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ]),
                const SizedBox(height: 20),
                Center(
                  child: busy
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: kYellow))
                      : seconds > 0
                          ? Text('Qayta yuborish · ${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}', style: TextStyle(fontSize: 14, color: c.muted))
                          : GestureDetector(onTap: _resend, child: const Text('Kodni qayta yuborish', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
                ),
                if (!apiEnabled) ...[
                  const SizedBox(height: 10),
                  Center(child: Text('Demo: istalgan 6 ta raqam', style: TextStyle(fontSize: 12.5, color: c.faint))),
                ],
              ]),
            ),
          ),
          Keypad(onKey: _onKey, onDelete: () => setState(() => code = code.isEmpty ? '' : code.substring(0, code.length - 1))),
        ]),
      ),
    );
  }
}

// ─── Profil yaratish (yangi raqam) ──────────────────

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key, this.registrationToken});
  final String? registrationToken; // API rejimida phone/verify bergan token

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final first = TextEditingController();
  final last = TextEditingController();
  final birth = TextEditingController();
  int gender = 0;
  bool busy = false;

  Future<void> _done() async {
    final firstName = first.text.trim();
    final lastName = last.text.trim();
    String? birthDate;
    if (birth.text.trim().isNotEmpty) {
      birthDate = parseBirthDate(birth.text);
      if (birthDate == null) return toast(context, "Tug'ilgan sanani kk.oo.yyyy ko'rinishida yozing");
    }
    if (!apiEnabled || widget.registrationToken == null) {
      appState.firstName = firstName;
      appState.lastName = lastName;
      return enterApp(context);
    }
    setState(() => busy = true);
    try {
      final r = await api.phoneRegister(
        registrationToken: widget.registrationToken!,
        firstName: firstName,
        lastName: lastName,
        birthDate: birthDate,
        gender: gender == 0 ? 'MALE' : 'FEMALE',
        language: appState.lang == 'RU' ? 'RU' : 'UZ',
      );
      if (!mounted) return;
      appState.signIn(r.accessToken!, r.user);
      enterApp(context);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    first.dispose();
    last.dispose();
    birth.dispose();
    super.dispose();
  }

  Widget _field(String label, TextEditingController ctrl, String hint, {TextInputType? type}) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(fontSize: 12.5, color: c.muted)),
        TextField(
          controller: ctrl,
          keyboardType: type,
          onChanged: (_) => setState(() {}),
          cursorColor: kYellow,
          style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w500),
          decoration: InputDecoration(isDense: true, border: InputBorder.none, hintText: hint, hintStyle: TextStyle(color: c.faint), contentPadding: const EdgeInsets.only(top: 4)),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 6, 24, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              CircleBtn(Icons.arrow_back_ios_new_rounded, tooltip: 'Orqaga', onTap: () => Navigator.of(context).maybePop()),
              const Spacer(),
              Text('3 / 3', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.muted)),
            ]),
            const SizedBox(height: 20),
            const Text('Tanishib olaylik', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -1)),
            const SizedBox(height: 16),
            Center(
              child: SizedBox(
                width: 96,
                height: 96,
                child: Stack(children: [
                  Container(decoration: BoxDecoration(color: c.surf, shape: BoxShape.circle), child: Center(child: Icon(Icons.photo_camera_outlined, size: 30, color: c.muted))),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(width: 30, height: 30, decoration: BoxDecoration(color: kYellow, shape: BoxShape.circle, border: Border.all(color: c.bg, width: 3)), child: const Icon(Icons.add, size: 16, color: kInk)),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            Section(children: [
              _field('Ism', first, 'Ismingiz'),
              _field('Familiya', last, 'Familiyangiz'),
              _field("Tug'ilgan sana", birth, 'kk.oo.yyyy', type: TextInputType.datetime),
            ]),
            const SizedBox(height: 16),
            Seg(items: const ['Erkak', 'Ayol'], value: gender, onChanged: (v) => setState(() => gender = v)),
            const Spacer(),
            PrimaryButton(busy ? 'Saqlanmoqda…' : 'Tayyor', onTap: first.text.trim().isEmpty || busy ? null : _done),
          ]),
        ),
      ),
    );
  }
}

void enterApp(BuildContext context) {
  Navigator.of(context).pushAndRemoveUntil(
    PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (_, __, ___) => const HomeShell(),
      transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
    ),
    (_) => false,
  );
}
