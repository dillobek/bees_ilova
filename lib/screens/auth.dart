import 'dart:async';
import 'dart:math' show sin, pi;
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/services.dart';
import 'package:smart_auth/smart_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../api.dart';
import '../app_state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'shell.dart';
import 'live_catalog.dart' show tr;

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
                  ListenableBuilder(listenable: appState, builder: (_, __) => Text(
                    tr("Sog'lig'ingiz — bitta ilovada", 'Ваше здоровье в одном приложении', 'Your health in one app'),
                    style: TextStyle(fontSize: 16, color: c.muted),
                  )),
                ]),
              ),
            ),
            Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.only(left: 4, bottom: 10), child: ListenableBuilder(
              listenable: appState, builder: (_, __) => Text(tr('TIL', 'ЯЗЫК', 'LANGUAGE'),
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.muted, letterSpacing: .5)),
            ))),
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
            ListenableBuilder(listenable: appState, builder: (_, __) => PrimaryButton(
              tr('Davom etish', 'Продолжить', 'Continue'),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PhoneScreen())),
            )),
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
        child: on ? const Icon(CupertinoIcons.checkmark, size: 16, color: kInk) : null,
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
    showModalBottomSheet<void>(context: context, useRootNavigator: true,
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
            child: Icon(CupertinoIcons.person_badge_plus, size: 34, color: c.warn),
          ),
          const SizedBox(height: 16),
          Text(tr("Raqam ro'yxatdan o'tgan", 'Номер уже зарегистрирован', 'Number already registered'), style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -.6)),
          const SizedBox(height: 6),
          Text('+998 $formatted · hisobingizga kiring', style: TextStyle(fontSize: 15, color: c.muted)),
          const SizedBox(height: 20),
          PrimaryButton(tr('Kirish', 'Войти', 'Sign in'), onTap: () {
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
                  CircleBtn(CupertinoIcons.chevron_back, tooltip: 'Orqaga', onTap: () => Navigator.of(context).maybePop()),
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
                Seg(items: [tr('Kirish', 'Вход', 'Sign in'), tr("Ro'yxatdan o'tish", 'Регистрация', 'Sign up')], value: mode, onChanged: (v) => setState(() => mode = v)),
                const SizedBox(height: 24),
                Text(tr('Telefon raqamingiz', 'Ваш номер телефона', 'Your phone number'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -1)),
                const SizedBox(height: 6),
                Text(tr('SMS orqali kod yuboramiz', 'Отправим код по SMS', 'We’ll send a code by SMS'), style: TextStyle(fontSize: 15, color: c.muted)),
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
            child: PrimaryButton(loading ? tr('Yuborilmoqda…', 'Отправка…', 'Sending…') : tr('Kod olish', 'Получить код', 'Get code'), onTap: digits.length == 9 && !loading ? _submit : null),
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

/// "+998901234567" → "+9989******67".
String maskPhone(String e164) {
  final d = e164.replaceAll(RegExp(r'\D'), '');
  if (d.length < 8) return e164;
  return '+${d.substring(0, 4)}${'*' * (d.length - 6)}${d.substring(d.length - 2)}';
}

enum _OtpState { idle, checking, error, success }

class _OtpScreenState extends State<OtpScreen> with SingleTickerProviderStateMixin {
  final input = TextEditingController();
  final focus = FocusNode();
  late final AnimationController shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 480));
  int seconds = 60;
  Timer? _t;
  String? challengeId;
  bool sending = false;
  _OtpState state = _OtpState.idle;
  String? error;

  String get code => input.text;
  bool get locked => state == _OtpState.checking || state == _OtpState.success;

  /// iOS/Android ilovasida — tizim klaviaturasi: SMS kod uning ustida taklif qilinadi.
  /// Web'da ekran klaviaturasi bor-yo'qligini bilib bo'lmaydi (kompyuter, emulyator) — o'zimizning
  /// raqam klaviaturamiz doim ko'rinadi; telefonda kataklar bosilsa tizim klaviaturasi kod taklifi bilan ochiladi.
  bool get systemKeyboard => !kIsWeb && (defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.android);

  @override
  void initState() {
    super.initState();
    challengeId = widget.challengeId;
    _start(widget.resendIn);
    _listenSms();
    focus.addListener(() {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) focus.requestFocus();
    });
  }

  void _key(String k) {
    if (locked || code.length >= 6) return;
    input.text = code + k;
    _onChanged(input.text);
  }

  void _backspace() {
    if (locked || code.isEmpty) return;
    input.text = code.substring(0, code.length - 1);
    _onChanged(input.text);
  }

  /// Android: Google SMS User Consent — kod kelgan SMS'ni foydalanuvchi bir bosishda beradi
  /// (SMS matnini o'zgartirish shart emas). iOS'da kod klaviatura ustida "Xabarlardan" taklif qilinadi.
  Future<void> _listenSms() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final r = await SmartAuth.instance.getSmsWithUserConsentApi(matcher: r'\d{6}');
    final sms = r.data?.code;
    if (!mounted || sms == null || sms.length != 6 || locked) return;
    input.text = sms;
    _onChanged(sms);
  }

  void _stopSms() {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) SmartAuth.instance.removeUserConsentApiListener();
  }

  Future<void> _resend() async {
    if (!apiEnabled) {
      setState(() => _start(60));
      return;
    }
    setState(() => sending = true);
    try {
      final ch = await api.phoneStart(widget.e164, widget.isNew ? 'register' : 'login');
      if (!mounted) return;
      setState(() {
        challengeId = ch.challengeId;
        input.clear();
        state = _OtpState.idle;
        error = null;
        _start(ch.resendIn);
      });
      _listenSms();
      toast(context, tr('Yangi kod yuborildi', 'Новый код отправлен', 'New code sent'));
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> _verify() async {
    setState(() {
      state = _OtpState.checking;
      error = null;
    });
    PhoneVerifyResult? r;
    try {
      if (apiEnabled) {
        r = await api.phoneVerify(challengeId!, code);
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 350));
        // Demo: 000000 — xato kod holatini ko'rsatish uchun.
        if (code == '000000') throw ApiException(400, tr('Kod noto‘g‘ri', 'Неверный код', 'Wrong code'));
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      setState(() {
        state = _OtpState.error;
        error = e.message;
      });
      await shake.forward(from: 0);
      await Future<void>.delayed(const Duration(milliseconds: 250));
      if (!mounted) return;
      setState(() {
        input.clear();
        state = _OtpState.idle;
      });
      focus.requestFocus();
      return;
    }
    if (!mounted) return;
    HapticFeedback.lightImpact();
    _stopSms();
    setState(() => state = _OtpState.success);
    await Future<void>.delayed(const Duration(milliseconds: 750));
    if (!mounted) return;
    if (r == null) {
      if (widget.isNew) {
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfileSetupScreen()));
      } else {
        enterApp(context);
      }
    } else if (r.needsProfile) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProfileSetupScreen(registrationToken: r!.registrationToken)));
    } else {
      appState.signIn(r.accessToken!, r.user);
      enterApp(context);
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
    _stopSms();
    shake.dispose();
    input.dispose();
    focus.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    setState(() {
      if (state == _OtpState.error) state = _OtpState.idle;
      if (v.isNotEmpty) error = null;
    });
    if (v.length == 6 && !locked) _verify();
  }

  Widget _box(BC c, int i) {
    const red = Color(0xFFFF3B30);
    final filled = i < code.length;
    final ok = state == _OtpState.success;
    final bad = state == _OtpState.error;
    final active = !locked && !bad && i == code.length && (focus.hasFocus || !systemKeyboard);
    return Expanded(
      child: TweenAnimationBuilder<double>(
        // To'g'ri kodda kataklar ketma-ket "sakraydi".
        key: ValueKey('box$i-$ok'),
        tween: Tween(begin: ok ? .85 : 1, end: 1),
        duration: Duration(milliseconds: ok ? 260 + i * 45 : 1),
        curve: Curves.easeOutBack,
        builder: (_, s, child) => Transform.scale(scale: s, child: child),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 60,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: ok ? kLiveGreen : bad ? red.withValues(alpha: .08) : c.surf,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: bad ? red : active ? kYellow : Colors.transparent, width: 2),
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 120),
            transitionBuilder: (w, a) => ScaleTransition(scale: a, child: w),
            child: Text(filled ? code[i] : '', key: ValueKey('$i${filled ? code[i] : ''}'),
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: ok ? Colors.white : bad ? red : c.text)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: SafeArea(
        bottom: systemKeyboard,
        child: Column(children: [
          Expanded(
            child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 6, 24, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Align(alignment: Alignment.centerLeft, child: CircleBtn(CupertinoIcons.chevron_back, tooltip: 'Orqaga', onTap: () => Navigator.of(context).maybePop())),
            const SizedBox(height: 8),
            const Center(child: BeesLogo(height: 56)),
            const SizedBox(height: 28),
            Center(
              child: Text(tr('SMS orqali kelgan kodni kiriting', 'Введите код из SMS', 'Enter the code from SMS'),
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -.8, height: 1.2)),
            ),
            const SizedBox(height: 10),
            Center(child: Text(tr('Kod yuborildi', 'Код отправлен', 'Code sent'), style: TextStyle(fontSize: 16, color: c.muted))),
            const SizedBox(height: 10),
            // Raqam: bosilsa — raqamni o'zgartirishga qaytadi.
            Center(
              child: Tap(
                radius: 18,
                color: c.surf,
                onTap: () => Navigator.of(context).maybePop(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('+998 ${widget.phone}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    const SizedBox(width: 8),
                    Icon(CupertinoIcons.pencil, size: 18, color: c.muted, semanticLabel: tr('Raqamni o‘zgartirish', 'Изменить номер', 'Change number')),
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 22),
            AnimatedBuilder(
              animation: shake,
              builder: (_, child) {
                final t = shake.value;
                return Transform.translate(offset: Offset(sin(t * pi * 6) * 12 * (1 - t), 0), child: child);
              },
              child: Stack(children: [
                Row(children: [
                  for (var i = 0; i < 6; i++) ...[if (i > 0) const SizedBox(width: 8), _box(c, i)],
                ]),
                // Ko'rinmas maydon: tizim klaviaturasi va SMS kodni avtomatik to'ldirish (iOS/Android) shu orqali ishlaydi.
                Positioned.fill(
                  child: Opacity(
                    opacity: 0,
                    child: TextField(
                      controller: input,
                      focusNode: focus,
                      autofocus: true,
                      readOnly: locked,
                      // Jismoniy klaviatura bilan ham yozish mumkin.
                      keyboardType: systemKeyboard || kIsWeb ? TextInputType.number : TextInputType.none,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                      showCursor: false,
                      enableInteractiveSelection: false,
                      decoration: const InputDecoration(border: InputBorder.none, counterText: ''),
                      onChanged: _onChanged,
                    ),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 28,
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: switch (state) {
                    _OtpState.checking => const CupertinoActivityIndicator(key: ValueKey('chk'), color: kYellow),
                    _OtpState.success => Row(key: const ValueKey('ok'), mainAxisSize: MainAxisSize.min, children: [
                        const Icon(CupertinoIcons.checkmark_circle_fill, color: kLiveGreen, size: 20),
                        const SizedBox(width: 6),
                        Text(tr('Kod tasdiqlandi', 'Код подтверждён', 'Code confirmed'), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: kLiveGreen)),
                      ]),
                    _ when error != null => Row(key: ValueKey('err$error'), mainAxisSize: MainAxisSize.min, children: [
                        const Icon(CupertinoIcons.exclamationmark_circle_fill, color: Color(0xFFFF3B30), size: 20),
                        const SizedBox(width: 6),
                        Flexible(child: Text(error!, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: Color(0xFFFF3B30)))),
                      ]),
                    _ => sending
                        ? const CupertinoActivityIndicator(key: ValueKey('snd'), color: kYellow)
                        : seconds > 0
                            ? Text(tr('Qayta yuborish · ', 'Повторно через ', 'Resend in ') + '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
                                key: const ValueKey('timer'), style: TextStyle(fontSize: 14, color: c.muted))
                            : GestureDetector(
                                key: const ValueKey('resend'),
                                onTap: _resend,
                                child: Text(tr('Kodni qayta yuborish', 'Отправить код повторно', 'Resend code'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                              ),
                  },
                ),
              ),
            ),
            const SizedBox(height: 14),
            PrimaryButton(
              tr('Tasdiqlash', 'Подтвердить', 'Confirm'),
              gold: true,
              loading: state == _OtpState.checking,
              onTap: code.length == 6 && !locked ? _verify : null,
            ),
            if (!apiEnabled) ...[
              const SizedBox(height: 8),
              Center(child: Text('Demo: istalgan 6 ta raqam (000000 — xato kod)', style: TextStyle(fontSize: 12.5, color: c.faint))),
            ],
          ]),
            ),
          ),
          if (!systemKeyboard) Keypad(onKey: _key, onDelete: _backspace),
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
              CircleBtn(CupertinoIcons.chevron_back, tooltip: 'Orqaga', onTap: () => Navigator.of(context).maybePop()),
              const Spacer(),
              Text('3 / 3', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.muted)),
            ]),
            const SizedBox(height: 20),
            Text(tr('Tanishib olaylik', 'Давайте познакомимся', 'Tell us about yourself'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -1)),
            const SizedBox(height: 16),
            Center(
              child: SizedBox(
                width: 96,
                height: 96,
                child: Stack(children: [
                  Container(decoration: BoxDecoration(color: c.surf, shape: BoxShape.circle), child: Center(child: Icon(CupertinoIcons.camera, size: 30, color: c.muted))),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(width: 30, height: 30, decoration: BoxDecoration(color: kYellow, shape: BoxShape.circle, border: Border.all(color: c.bg, width: 3)), child: const Icon(CupertinoIcons.add, size: 16, color: kInk)),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            Section(children: [
              _field(tr('Ism', 'Имя', 'First name'), first, tr('Ismingiz', 'Ваше имя', 'Your first name')),
              _field(tr('Familiya', 'Фамилия', 'Last name'), last, tr('Familiyangiz', 'Ваша фамилия', 'Your last name')),
              _field("Tug'ilgan sana", birth, 'kk.oo.yyyy', type: TextInputType.datetime),
            ]),
            const SizedBox(height: 16),
            Seg(items: const ['Erkak', 'Ayol'], value: gender, onChanged: (v) => setState(() => gender = v)),
            const Spacer(),
            PrimaryButton(busy ? tr('Saqlanmoqda…', 'Сохраняем…', 'Saving…') : tr('Tayyor', 'Готово', 'Done'), onTap: first.text.trim().isEmpty || busy ? null : _done),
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
