import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../api.dart';
import '../app_state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'live_catalog.dart' show tr;

/// Click orqali ilova ichida karta bilan to'lov — Click saytiga yo'naltirilmaydi.
///
/// Oqim (API: /click/card/*):
///   1) karta raqami + amal muddati → Click kartaga bog'langan raqamga SMS yuboradi
///   2) SMS kod → karta tasdiqlanadi
///   3) to'lov → summa serverda hisoblanadi (navbat, obuna, Bee's Plus yoki BeCoin to'ldirish)
/// Karta ma'lumoti qurilmada saqlanmaydi; token bir martalik.
///
/// [target]: 'appointment' | 'doctor-subscription' | 'insurance' | 'topup'.
/// Muvaffaqiyatli to'lansa true qaytaradi.
Future<bool> payWithClickCard(
  BuildContext context, {
  required String target,
  String? id,
  int? topupAmount,
  required int amount,
  required String title,
}) async {
  final paid = await showModalBottomSheet<bool>(context: context, useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    isDismissible: false,
    builder: (_) => ClickCardSheet(target: target, id: id, topupAmount: topupAmount, amount: amount, title: title),
  );
  return paid == true;
}

enum _Step { card, sms, done }

class ClickCardSheet extends StatefulWidget {
  const ClickCardSheet({super.key, required this.target, this.id, this.topupAmount, required this.amount, required this.title});
  final String target, title;
  final String? id;
  final int? topupAmount;
  final int amount;

  @override
  State<ClickCardSheet> createState() => _ClickCardSheetState();
}

class _ClickCardSheetState extends State<ClickCardSheet> {
  final number = TextEditingController();
  final expiry = TextEditingController();
  final code = TextEditingController();
  _Step step = _Step.card;
  bool busy = false;
  String? error, cardToken, phone, maskedCard;

  @override
  void initState() {
    super.initState();
    number.addListener(_refresh);
    expiry.addListener(_refresh);
    code.addListener(_refresh);
  }

  void _refresh() => setState(() => error = null);

  @override
  void dispose() {
    number.dispose();
    expiry.dispose();
    code.dispose();
    super.dispose();
  }

  String get _digits => number.text.replaceAll(RegExp(r'\D'), '');
  String get _mmyy => expiry.text.replaceAll(RegExp(r'\D'), '');
  bool get _cardOk => _digits.length == 16 && RegExp(r'^(0[1-9]|1[0-2])\d{2}$').hasMatch(_mmyy);
  bool get _codeOk => RegExp(r'^\d{5,6}$').hasMatch(code.text);

  static String brand(String digits) {
    if (digits.startsWith('8600') || digits.startsWith('5614')) return 'UZCARD';
    if (digits.startsWith('9860')) return 'HUMO';
    return '';
  }

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body) async {
    if (!apiEnabled) {
      // Demo rejim: Click so'rovlari taqlid qilinadi (SMS kod: 111111).
      await Future<void>.delayed(const Duration(milliseconds: 500));
      return switch (path) {
        '/click/card/request' => {'cardToken': 'demo-token', 'phoneNumber': '+998 ** *** ** 67'},
        '/click/card/verify' when body['smsCode'] != '111111' => throw Exception(tr('SMS kod noto‘g‘ri', 'Неверный СМС-код', 'Wrong SMS code')),
        '/click/card/verify' => {'cardNumber': '${_digits.substring(0, 4)} ${_digits.substring(4, 6)}** **** ${_digits.substring(12)}'},
        _ => {'data': {'paymentId': 1}},
      };
    }
    return api.post(path, body, token: appState.accessToken);
  }

  Future<void> _run(Future<void> Function() action) async {
    if (busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _requestCode() => _run(() async {
        final res = await _post('/click/card/request', {'cardNumber': _digits, 'expireDate': _mmyy});
        cardToken = res['cardToken']?.toString();
        phone = res['phoneNumber']?.toString();
        code.clear();
        if (mounted) setState(() => step = _Step.sms);
      });

  Future<void> _confirmAndPay() => _run(() async {
        final token = cardToken;
        if (token == null) return;
        final Map<String, dynamic> verified;
        try {
          verified = await _post('/click/card/verify', {'cardToken': token, 'smsCode': code.text});
        } on ApiException catch (e) {
          // Click tasdiqlash xatosi (eski server "Click: ..." inglizcha matn qaytaradi, yangisi — kod).
          if (e.code == 'CLICK_SMS_CODE_INVALID' || e.message.startsWith('Click:')) {
            throw Exception(tr('SMS kod mos tushmadi. Tekshirib, qayta kiriting', 'Код из СМС не совпадает. Проверьте и введите снова', 'The SMS code doesn’t match. Check it and try again'));
          }
          rethrow;
        }
        maskedCard = verified['cardNumber']?.toString();
        await _post('/click/card/pay', {
          'cardToken': token,
          'target': widget.target,
          if (widget.id != null) 'id': widget.id,
          if (widget.topupAmount != null) 'amount': widget.topupAmount,
        });
        HapticFeedback.mediumImpact();
        if (mounted) setState(() => step = _Step.done);
      });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(color: const Color(0xFF0A84FF), borderRadius: BorderRadius.circular(8)),
              child: const Text('click', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15, letterSpacing: -.3)),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, color: c.muted))),
            if (step != _Step.done)
              Tap(
                radius: 16,
                onTap: busy ? null : () => Navigator.pop(context, false),
                child: Padding(padding: const EdgeInsets.all(4), child: Icon(CupertinoIcons.xmark_circle_fill, color: c.faint, size: 26)),
              ),
          ]),
          const SizedBox(height: 14),
          Text(_som(widget.amount), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, letterSpacing: -1)),
          const SizedBox(height: 18),
          ...switch (step) {
            _Step.card => _cardStep(c),
            _Step.sms => _smsStep(c),
            _Step.done => _doneStep(c),
          },
        ]),
      ),
    );
  }

  List<Widget> _cardStep(BC c) => [
        _CardPreview(digits: _digits, expiry: expiry.text, brand: brand(_digits)),
        const SizedBox(height: 16),
        _field(c, number, tr('Karta raqami', 'Номер карты', 'Card number'), '8600 0000 0000 0000', [_CardNumberFormatter()], autofocus: true,
            hints: const [AutofillHints.creditCardNumber]),
        const SizedBox(height: 10),
        _field(c, expiry, tr('Amal qilish muddati', 'Срок действия', 'Expiry'), 'MM/YY', [_ExpiryFormatter()],
            hints: const [AutofillHints.creditCardExpirationDate]),
        _errorText(c),
        const SizedBox(height: 16),
        PrimaryButton(tr('SMS kod olish', 'Получить СМС-код', 'Get SMS code'), gold: _cardOk, loading: busy, onTap: _cardOk ? _requestCode : null),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(CupertinoIcons.lock_fill, size: 13, color: c.muted),
          const SizedBox(width: 5),
          Flexible(
            child: Text(tr('Uzcard va Humo · karta ma’lumoti saqlanmaydi', 'Uzcard и Humo · данные карты не сохраняются', 'Uzcard and Humo · card details are not stored'),
                textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: c.muted)),
          ),
        ]),
      ];

  List<Widget> _smsStep(BC c) => [
        Text(
          phone == null
              ? tr('Kod kartangizga bog‘langan raqamga yuborildi', 'Код отправлен на номер карты', 'Code sent to the card’s phone')
              : tr('Kod $phone raqamiga yuborildi', 'Код отправлен на $phone', 'Code sent to $phone'),
          style: TextStyle(fontSize: 15, color: c.muted),
        ),
        const SizedBox(height: 12),
        _field(c, code, tr('SMS kod', 'СМС-код', 'SMS code'), '••••••', [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
            autofocus: true, big: true, hints: const [AutofillHints.oneTimeCode]),
        _errorText(c),
        const SizedBox(height: 16),
        PrimaryButton(tr('To‘lash · ${_som(widget.amount)}', 'Оплатить · ${_som(widget.amount)}', 'Pay · ${_som(widget.amount)}'),
            gold: _codeOk, loading: busy, onTap: _codeOk ? _confirmAndPay : null),
        const SizedBox(height: 6),
        CupertinoButton(
          onPressed: busy
              ? null
              : () => setState(() {
                    // Yangi karta — eski token va kod yaroqsiz.
                    cardToken = null;
                    phone = null;
                    code.clear();
                    error = null;
                    step = _Step.card;
                  }),
          child: Text(tr('Boshqa karta', 'Другая карта', 'Use another card'), style: const TextStyle(fontSize: 15)),
        ),
      ];

  List<Widget> _doneStep(BC c) => [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: .4, end: 1),
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutBack,
          builder: (_, v, child) => Transform.scale(scale: v, child: child),
          child: Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(color: c.okBg, shape: BoxShape.circle),
              child: Icon(CupertinoIcons.checkmark_alt, size: 40, color: c.ok),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(tr('To‘lov qabul qilindi', 'Оплата принята', 'Payment accepted'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        if (maskedCard != null) ...[
          const SizedBox(height: 4),
          Text(maskedCard!, textAlign: TextAlign.center, style: TextStyle(fontSize: 14.5, color: c.muted)),
        ],
        const SizedBox(height: 20),
        PrimaryButton(tr('Tayyor', 'Готово', 'Done'), onTap: () => Navigator.pop(context, true)),
      ];

  Widget _errorText(BC c) => error == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(error!, style: const TextStyle(fontSize: 14, color: Color(0xFFFF3B30))),
        );

  Widget _field(BC c, TextEditingController ctrl, String label, String placeholder, List<TextInputFormatter> formatters,
      {bool autofocus = false, bool big = false, Iterable<String>? hints}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.only(left: 4, bottom: 6), child: Text(label, style: TextStyle(fontSize: 13, color: c.muted))),
      CupertinoTextField(
        // Har bir maydon alohida: karta → SMS bosqichida eski maydon qayta ishlatilmasin.
        key: ValueKey(label),
        controller: ctrl,
        placeholder: placeholder,
        autofocus: autofocus,
        autofillHints: hints,
        keyboardType: TextInputType.number,
        inputFormatters: formatters,
        textAlign: big ? TextAlign.center : TextAlign.start,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        style: TextStyle(fontSize: big ? 26 : 17, letterSpacing: big ? 8 : 1, color: c.text, fontFeatures: const [FontFeature.tabularFigures()]),
        decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(12)),
      ),
    ]);
  }
}

String _som(int v) {
  final s = v.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ' ');
  return tr('$s so‘m', '$s сум', '$s UZS');
}

/// Karta ko'rinishi: kiritilayotgan raqam jonli ko'rinadi.
class _CardPreview extends StatelessWidget {
  const _CardPreview({required this.digits, required this.expiry, required this.brand});
  final String digits, expiry, brand;

  @override
  Widget build(BuildContext context) {
    final shown = List.generate(16, (i) => i < digits.length ? digits[i] : '•').join();
    final groups = [for (var i = 0; i < 16; i += 4) shown.substring(i, i + 4)].join('  ');
    return AspectRatio(
      aspectRatio: 1.9,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1C1C1E), Color(0xFF3A3A3C)]),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 18, offset: Offset(0, 8))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 34,
              height: 25,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(5), gradient: kGold),
            ),
            const Spacer(),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(brand, key: ValueKey(brand), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15, letterSpacing: 1)),
            ),
          ]),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(groups,
                style: const TextStyle(color: Colors.white, fontSize: 21, letterSpacing: 1.5, fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()])),
          ),
          const SizedBox(height: 10),
          Text(expiry.isEmpty ? 'MM/YY' : expiry, style: const TextStyle(color: Color(0xFFB0B0B5), fontSize: 14, letterSpacing: 1)),
        ]),
      ),
    );
  }
}

/// "8600123412341234" → "8600 1234 1234 1234"
class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final d = newValue.text.replaceAll(RegExp(r'\D'), '');
    final digits = d.length > 16 ? d.substring(0, 16) : d;
    final out = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && i % 4 == 0) out.write(' ');
      out.write(digits[i]);
    }
    final text = out.toString();
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

/// "0528" → "05/28"
class _ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final d = newValue.text.replaceAll(RegExp(r'\D'), '');
    final digits = d.length > 4 ? d.substring(0, 4) : d;
    final text = digits.length > 2 ? '${digits.substring(0, 2)}/${digits.substring(2)}' : digits;
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}
