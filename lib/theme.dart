import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const kYellow = Color(0xFFF5B800);
const kInk = Color(0xFF141414);
const kLiveGreen = Color(0xFF2FB36A);
const kGold = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFFFFE58A), kYellow, Color(0xFFC98F00)],
  stops: [0, .52, 1],
);

/// Dizayn tokenlari (canvas'dagi LIGHT / DARK bilan bir xil).
class BC extends ThemeExtension<BC> {
  const BC({
    required this.bg,
    required this.surf,
    required this.card,
    required this.line,
    required this.text,
    required this.muted,
    required this.faint,
    required this.pri,
    required this.priText,
    required this.hero,
    required this.heroMuted,
    required this.ok,
    required this.okBg,
    required this.live,
    required this.warn,
    required this.warnBg,
    required this.pad,
    required this.key,
    required this.segOn,
    required this.danger,
    required this.navBg,
  });

  final Color bg, surf, card, line, text, muted, faint, pri, priText, hero, heroMuted;
  final Color ok, okBg, live, warn, warnBg, pad, key, segOn, danger, navBg;

  static const light = BC(
    bg: Color(0xFFFFFFFF), surf: Color(0xFFF4F4F1), card: Color(0xFFFFFFFF), line: Color(0xFFEBEBE6),
    text: kInk, muted: Color(0xFF7A7A72), faint: Color(0xFFB4B4AC), pri: kInk, priText: Color(0xFFFFFFFF),
    hero: kInk, heroMuted: Color(0xFF9C9C95), ok: Color(0xFF0F7A52), okBg: Color(0xFFE5F4EC), live: Color(0xFF14995A),
    warn: Color(0xFF7A5A00), warnBg: Color(0xFFFFF3CC), pad: Color(0xFFECECE7), key: Color(0xFFFFFFFF),
    segOn: Color(0xFFFFFFFF), danger: Color(0xFFD9363E), navBg: Color(0xF5FFFFFF),
  );

  static const dark = BC(
    bg: Color(0xFF0B0B0D), surf: Color(0xFF17181C), card: Color(0xFF121316), line: Color(0xFF24262B),
    text: Color(0xFFF4F4F0), muted: Color(0xFF9A9B94), faint: Color(0xFF5D5F66), pri: Color(0xFFF4F4F0), priText: kInk,
    hero: Color(0xFF1C1D22), heroMuted: Color(0xFF9A9B94), ok: Color(0xFF6FDCAE), okBg: Color(0xFF11302A), live: Color(0xFF5FD08F),
    warn: Color(0xFFF5C84A), warnBg: Color(0xFF2F2708), pad: Color(0xFF141518), key: Color(0xFF26282E),
    segOn: Color(0xFF2A2C32), danger: Color(0xFFFF6B70), navBg: Color(0xF50B0B0D),
  );

  @override
  BC copyWith() => this;

  @override
  BC lerp(covariant ThemeExtension<BC>? other, double t) => t < .5 ? this : (other as BC? ?? this);
}

extension BeesContext on BuildContext {
  BC get c => Theme.of(this).extension<BC>()!;
}

ThemeData buildTheme(Brightness brightness) {
  final c = brightness == Brightness.light ? BC.light : BC.dark;
  final base = ThemeData(useMaterial3: true, brightness: brightness);
  return base.copyWith(
    scaffoldBackgroundColor: c.bg,
    colorScheme: ColorScheme.fromSeed(seedColor: kYellow, brightness: brightness).copyWith(
      primary: c.pri,
      onPrimary: c.priText,
      surface: c.bg,
      onSurface: c.text,
    ),
    textTheme: GoogleFonts.interTextTheme(base.textTheme).apply(bodyColor: c.text, displayColor: c.text),
    splashFactory: InkRipple.splashFactory,
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.pri,
      contentTextStyle: TextStyle(color: c.priText, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    extensions: [c],
  );
}

String money(int v) {
  final s = v.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
    b.write(s[i]);
  }
  return b.toString();
}
