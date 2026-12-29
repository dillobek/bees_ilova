import 'package:flutter/cupertino.dart';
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

/// Dizayn tokenlari — iOS tizim ranglari asosida (systemGroupedBackground, separator, label…).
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
    required this.fill,
    required this.tint,
  });

  /// bg — guruhlangan fon, surf/card — oq "inset grouped" kartalar, fill — qidiruv/segment foni,
  /// tint — havola va "Orqaga" rangi.
  final Color bg, surf, card, line, text, muted, faint, pri, priText, hero, heroMuted;
  final Color ok, okBg, live, warn, warnBg, pad, key, segOn, danger, navBg, fill, tint;

  static const light = BC(
    bg: Color(0xFFF2F2F7), surf: Color(0xFFFFFFFF), card: Color(0xFFFFFFFF), line: Color(0xFFE3E3E8),
    text: Color(0xFF000000), muted: Color(0xFF8A8A8E), faint: Color(0xFFC4C4C7), pri: kInk, priText: Color(0xFFFFFFFF),
    hero: kInk, heroMuted: Color(0xFF9C9C95), ok: Color(0xFF248A3D), okBg: Color(0xFFE3F5E8), live: Color(0xFF34C759),
    warn: Color(0xFF8A6100), warnBg: Color(0xFFFFF4CC), pad: Color(0xFFD1D4DB), key: Color(0xFFFFFFFF),
    segOn: Color(0xFFFFFFFF), danger: Color(0xFFFF3B30), navBg: Color(0xE6F7F7F9), fill: Color(0xFFE5E5EA),
    tint: Color(0xFFB07D00),
  );

  static const dark = BC(
    bg: Color(0xFF000000), surf: Color(0xFF1C1C1E), card: Color(0xFF1C1C1E), line: Color(0xFF38383A),
    text: Color(0xFFFFFFFF), muted: Color(0xFF98989F), faint: Color(0xFF48484A), pri: Color(0xFFFFFFFF), priText: kInk,
    hero: Color(0xFF1C1C1E), heroMuted: Color(0xFF98989F), ok: Color(0xFF30D158), okBg: Color(0xFF0E2E19), live: Color(0xFF30D158),
    warn: Color(0xFFFFD60A), warnBg: Color(0xFF2E2706), pad: Color(0xFF2C2C2E), key: Color(0xFF4A4A4D),
    segOn: Color(0xFF636366), danger: Color(0xFFFF453A), navBg: Color(0xE0161618), fill: Color(0xFF1C1C1E),
    tint: kYellow,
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
  final text = GoogleFonts.interTextTheme(base.textTheme).apply(bodyColor: c.text, displayColor: c.text);
  return themeFrom(base, c, text);
}

/// iOS xatti-harakati: Cupertino o'tishlari (chetdan surib orqaga), bouncing skroll, to'lqinsiz bosish.
ThemeData themeFrom(ThemeData base, BC c, TextTheme text) => base.copyWith(
      platform: TargetPlatform.iOS,
      pageTransitionsTheme: PageTransitionsTheme(builders: {
        for (final p in TargetPlatform.values) p: const CupertinoPageTransitionsBuilder(),
      }),
      scaffoldBackgroundColor: c.bg,
      canvasColor: c.bg,
      colorScheme: ColorScheme.fromSeed(seedColor: kYellow, brightness: base.brightness).copyWith(
        primary: c.pri,
        onPrimary: c.priText,
        surface: c.surf,
        onSurface: c.text,
      ),
      textTheme: text,
      splashFactory: NoSplash.splashFactory,
      highlightColor: c.text.withValues(alpha: .05),
      dividerTheme: DividerThemeData(color: c.line, thickness: .6, space: .6),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: c.tint, textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.bg,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: c.faint,
        dragHandleSize: const Size(36, 5),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(14))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surf,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.pri.withValues(alpha: .92),
        elevation: 0,
        contentTextStyle: TextStyle(color: c.priText, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
      ),
      extensions: [c],
    );

String money(int v) {
  final s = v.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
    b.write(s[i]);
  }
  return b.toString();
}
