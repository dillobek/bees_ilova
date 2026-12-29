import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'theme.dart';

// ─── Logo ───────────────────────────────────────────

/// Bee's Medical belgisi: sariq yuqori va qora (dark rejimda oq) pastki bo'lak.
class BeesMark extends StatelessWidget {
  const BeesMark({super.key, this.height = 32, this.dark});
  final double height;
  final Color? dark;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size(height * 142 / 280, height),
        painter: _MarkPainter(dark ?? context.c.text),
      );
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.dark);
  final Color dark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.height / 280);
    final top = Path()
      ..moveTo(0, 58)
      ..arcToPoint(const Offset(116, 58), radius: const Radius.circular(58))
      ..arcToPoint(const Offset(58, 117), radius: const Radius.circular(58))
      ..lineTo(0, 117)
      ..close();
    final bottom = Path()
      ..moveTo(0, 137)
      ..lineTo(70, 137)
      ..arcToPoint(const Offset(70, 280), radius: const Radius.circular(71.5))
      ..arcToPoint(const Offset(0, 210), radius: const Radius.circular(70))
      ..close();
    canvas.drawPath(top, Paint()..color = kYellow);
    canvas.drawPath(bottom, Paint()..color = dark);
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.dark != dark;
}

class BeesLogo extends StatelessWidget {
  const BeesLogo({super.key, this.height = 96});
  final double height;

  @override
  Widget build(BuildContext context) {
    final s = height * .55;
    return Semantics(
      label: "Bee's Medical",
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        BeesMark(height: height),
        SizedBox(width: height * .28),
        Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text.rich(
            TextSpan(children: [
              const TextSpan(text: 'Bee'),
              const TextSpan(text: '’', style: TextStyle(color: kYellow)),
              const TextSpan(text: 's'),
            ]),
            style: TextStyle(fontSize: s, fontWeight: FontWeight.w800, letterSpacing: -s * .045, height: 1),
          ),
          Text('medical', style: TextStyle(fontSize: s * .42, fontWeight: FontWeight.w400, height: 1.3)),
        ]),
      ]),
    );
  }
}

// ─── Tugmalar (iOS: bosilganda xiralashadi, to'lqin yo'q) ───

class Tap extends StatefulWidget {
  const Tap({super.key, required this.child, this.onTap, this.radius = 14, this.color, this.gradient, this.border});
  final Widget child;
  final VoidCallback? onTap;
  final double radius;
  final Color? color;
  final Gradient? gradient;
  final BoxBorder? border;

  @override
  State<Tap> createState() => _TapState();
}

class _TapState extends State<Tap> {
  bool down = false;

  void _set(bool v) {
    if (widget.onTap != null && v != down) setState(() => down = v);
  }

  @override
  Widget build(BuildContext context) => Semantics(
        button: widget.onTap != null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onTapDown: (_) => _set(true),
          onTapUp: (_) => _set(false),
          onTapCancel: () => _set(false),
          child: AnimatedOpacity(
            duration: Duration(milliseconds: down ? 0 : 160),
            opacity: down ? .55 : 1,
            child: DecoratedBox(
              decoration: BoxDecoration(color: widget.color, gradient: widget.gradient, borderRadius: BorderRadius.circular(widget.radius), border: widget.border),
              child: widget.child,
            ),
          ),
        ),
      );
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton(this.label, {super.key, this.onTap, this.gold = false, this.icon, this.loading = false});
  final String label;
  final VoidCallback? onTap;
  final bool gold;
  final IconData? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final fg = gold ? kInk : c.priText;
    final enabled = onTap != null && !loading;
    return SizedBox(
      height: 50,
      child: Opacity(
        opacity: enabled || loading ? 1 : .4,
        child: Tap(
          onTap: enabled ? onTap : null,
          color: gold ? kYellow : c.pri,
          child: Center(
            child: loading
                ? CupertinoActivityIndicator(color: fg)
                : Row(mainAxisSize: MainAxisSize.min, children: [
                    if (icon != null) ...[Icon(icon, size: 19, color: fg), const SizedBox(width: 8)],
                    Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: -.2, color: fg))),
                  ]),
          ),
        ),
      ),
    );
  }
}

class GhostButton extends StatelessWidget {
  const GhostButton(this.label, {super.key, this.onTap, this.color});
  final String label;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 50,
        child: Tap(onTap: onTap, child: Center(child: Text(label, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: color ?? context.c.tint)))),
      );
}

/// Kulrang to'ldirilgan ikkinchi darajali tugma (iOS "tinted/gray" uslubi).
class SoftButton extends StatelessWidget {
  const SoftButton(this.label, {super.key, this.onTap, this.icon, this.color});
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final fg = color ?? c.text;
    return SizedBox(
      height: 50,
      child: Tap(
        onTap: onTap,
        color: c.surf,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (icon != null) ...[Icon(icon, size: 18, color: fg), const SizedBox(width: 7)],
          Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: fg))),
        ]),
      ),
    );
  }
}

class CircleBtn extends StatelessWidget {
  const CircleBtn(this.icon, {super.key, this.onTap, this.dot = false, this.tooltip});
  final IconData icon;
  final VoidCallback? onTap;
  final bool dot;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Semantics(
      label: tooltip,
      child: SizedBox(
        width: 38,
        height: 38,
        child: Stack(children: [
          Positioned.fill(child: Tap(radius: 19, color: c.surf, onTap: onTap, child: Icon(icon, size: 20, color: c.text))),
          if (dot)
            Positioned(
              top: 7,
              right: 8,
              child: Container(width: 9, height: 9, decoration: BoxDecoration(color: c.danger, shape: BoxShape.circle, border: Border.all(color: c.surf, width: 1.5))),
            ),
        ]),
      ),
    );
  }
}

/// iOS navigatsiya paneli: "‹ Orqaga", markazda sarlavha, o'ngda amal.
class TopBar extends StatelessWidget {
  const TopBar({super.key, this.title = '', this.trailing, this.backLabel});
  final String title;
  final Widget? trailing;
  final String? backLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SizedBox(
      height: 44,
      child: Stack(alignment: Alignment.center, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 96),
          child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: -.3)),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: Tap(
            onTap: () => Navigator.of(context).maybePop(),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 8, 8, 8),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(CupertinoIcons.chevron_back, size: 26, color: c.tint),
                Text(backLabel ?? appBack(), style: TextStyle(fontSize: 17, color: c.tint)),
              ]),
            ),
          ),
        ),
        if (trailing != null) Align(alignment: Alignment.centerRight, child: trailing!),
      ]),
    );
  }
}

/// "Orqaga" matni joriy tilda (widgets.dart app_state'ga bog'lanmasligi uchun sozlanadi).
String Function() appBack = () => 'Orqaga';

/// iOS katta sarlavhasi (Large Title).
class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Expanded(child: Text(title, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: -.9, height: 1.15))),
          if (trailing != null) trailing!,
        ]),
      );
}

/// Guruh sarlavhasi (iOS ro'yxat bo'limlari ustidagi kichik matn).
class GroupLabel extends StatelessWidget {
  const GroupLabel(this.text, {super.key, this.action, this.onAction});
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: Text(text, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -.5))),
        if (action != null) Tap(onTap: onAction, child: Text(action!, style: TextStyle(fontSize: 16, color: c.tint))),
      ]),
    );
  }
}

/// iOS yuklanish belgisi.
class IosLoader extends StatelessWidget {
  const IosLoader({super.key});

  @override
  Widget build(BuildContext context) => const Padding(padding: EdgeInsets.symmetric(vertical: 32), child: Center(child: CupertinoActivityIndicator(radius: 12)));
}

/// Bo'sh yoki xato holat: belgi, matn va (ixtiyoriy) tugma.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.action, this.onAction});
  final IconData icon;
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      child: Column(children: [
        Icon(icon, size: 48, color: c.faint),
        const SizedBox(height: 12),
        Text(title, textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: c.muted)),
        if (action != null) ...[
          const SizedBox(height: 10),
          Tap(onTap: onAction, child: Padding(padding: const EdgeInsets.all(6), child: Text(action!, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.tint)))),
        ],
      ]),
    );
  }
}

/// iOS ogohlantirish oynasi. [destructive] — tasdiqlash tugmasi qizil.
Future<bool> iosConfirm(BuildContext context, {required String title, String? message, required String confirm, required String cancel, bool destructive = false}) async {
  final ok = await showCupertinoDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => CupertinoAlertDialog(
      title: Text(title),
      content: message == null ? null : Padding(padding: const EdgeInsets.only(top: 4), child: Text(message)),
      actions: [
        CupertinoDialogAction(onPressed: () => Navigator.pop(ctx, false), child: Text(cancel)),
        CupertinoDialogAction(isDefaultAction: !destructive, isDestructiveAction: destructive, onPressed: () => Navigator.pop(ctx, true), child: Text(confirm)),
      ],
    ),
  );
  return ok == true;
}

Future<void> iosInfo(BuildContext context, {required String title, String? message, required String ok}) => showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(title),
        content: message == null ? null : Padding(padding: const EdgeInsets.only(top: 4), child: Text(message)),
        actions: [CupertinoDialogAction(isDefaultAction: true, onPressed: () => Navigator.pop(ctx), child: Text(ok))],
      ),
    );

// ─── Kiritish ───────────────────────────────────────

class SearchBox extends StatelessWidget {
  const SearchBox({super.key, required this.hint, this.onChanged, this.onTap, this.onFilter, this.controller, this.readOnly = false});
  final String hint;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final VoidCallback? onFilter;
  final TextEditingController? controller;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Row(children: [
      Expanded(
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          decoration: BoxDecoration(color: c.fill, borderRadius: BorderRadius.circular(10)),
          child: Row(children: [
            Icon(CupertinoIcons.search, color: c.muted, size: 19),
            const SizedBox(width: 6),
            Expanded(
              child: TextField(
                controller: controller,
                readOnly: readOnly,
                onTap: onTap,
                onChanged: onChanged,
                style: TextStyle(fontSize: 17, color: c.text, letterSpacing: -.3),
                cursorColor: c.tint,
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: hint,
                  hintStyle: TextStyle(fontSize: 17, color: c.muted, letterSpacing: -.3),
                ),
              ),
            ),
          ]),
        ),
      ),
      if (onFilter != null) ...[
        const SizedBox(width: 10),
        Tap(onTap: onFilter, child: Icon(CupertinoIcons.slider_horizontal_3, color: c.tint, size: 24)),
      ],
    ]);
  }
}

/// iOS segment boshqaruvi (UISegmentedControl).
class Seg extends StatelessWidget {
  const Seg({super.key, required this.items, required this.value, required this.onChanged, this.bg});
  final List<String> items;
  final int value;
  final ValueChanged<int> onChanged;
  final Color? bg;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(color: bg ?? c.fill, borderRadius: BorderRadius.circular(9)),
      child: Row(children: [
        for (var i = 0; i < items.length; i++)
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                height: 30,
                alignment: Alignment.center,
                decoration: i == value
                    ? BoxDecoration(color: c.segOn, borderRadius: BorderRadius.circular(7), boxShadow: const [BoxShadow(color: Color(0x1F000000), blurRadius: 8, offset: Offset(0, 3)), BoxShadow(color: Color(0x0A000000), blurRadius: 1, offset: Offset(0, 1))])
                    : const BoxDecoration(),
                child: Text(items[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: i == value ? FontWeight.w600 : FontWeight.w500, color: c.text)),
              ),
            ),
          ),
      ]),
    );
  }
}

/// iOS kaliti (UISwitch).
class Toggle extends StatelessWidget {
  const Toggle({super.key, required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => CupertinoSwitch(value: value, onChanged: onChanged, activeTrackColor: context.c.live);
}

class Chip2 extends StatelessWidget {
  const Chip2(this.label, {super.key, this.selected = false, this.onTap, this.outlined = false});
  final String label;
  final bool selected, outlined;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Tap(
      radius: 100,
      onTap: onTap,
      color: selected ? c.pri : (outlined ? null : c.surf),
      border: outlined ? Border.all(color: c.line) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: selected ? c.priText : c.text)),
      ),
    );
  }
}

// ─── Kichik elementlar ──────────────────────────────

class Avatar extends StatelessWidget {
  const Avatar(this.initials, {super.key, this.size = 54, this.color = kYellow, this.live = false, this.photo, this.radius, this.ring});
  final String initials;
  final double size;

  /// Burchak radiusi (yo'q bo'lsa — doira). Jonli nuqta hoshiyasi rangi.
  final double? radius;
  final Color? ring;
  final Color color;
  final bool live;
  final String? photo;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(radius ?? size / 2)),
            child: photo == null ? _initials() : ClipRRect(
              borderRadius: BorderRadius.circular(radius ?? size / 2),
              child: Image.network(photo!, width: size, height: size, fit: BoxFit.cover,
                  webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                  errorBuilder: (_, __, ___) => _initials()),
            ),
          ),
          if (live)
            Positioned(
              right: radius == null ? -2 : -3,
              bottom: radius == null ? -2 : -3,
              child: Container(width: radius == null ? 14 : 17, height: radius == null ? 14 : 17, decoration: BoxDecoration(color: kLiveGreen, shape: BoxShape.circle, border: Border.all(color: ring ?? context.c.bg, width: 3))),
            ),
        ]),
      );
  Widget _initials() => Center(child: Text(initials,
      style: TextStyle(fontSize: size * .34, fontWeight: FontWeight.w700, color: kInk)));
}

/// Pulslanib turadigan "jonli" nuqta.
class LiveDot extends StatefulWidget {
  const LiveDot({super.key, this.size = 7});
  final double size;

  @override
  State<LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<LiveDot> with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox(
      width: s * 2.4,
      height: s * 2.4,
      child: AnimatedBuilder(
        animation: _a,
        builder: (context, _) => Stack(alignment: Alignment.center, children: [
          Container(
            width: s * (1 + 1.4 * _a.value),
            height: s * (1 + 1.4 * _a.value),
            decoration: BoxDecoration(shape: BoxShape.circle, color: kLiveGreen.withValues(alpha: .35 * (1 - _a.value))),
          ),
          Container(width: s, height: s, decoration: const BoxDecoration(shape: BoxShape.circle, color: kLiveGreen)),
        ]),
      ),
    );
  }
}

class PlusBadge extends StatelessWidget {
  const PlusBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(color: c.warnBg, borderRadius: BorderRadius.circular(8)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(CupertinoIcons.sparkles, size: 12, color: c.warn),
        const SizedBox(width: 4),
        Text('Plus', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.warn)),
      ]),
    );
  }
}

class PlusTag extends StatelessWidget {
  const PlusTag({super.key, this.onDark = false});
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final fg = onDark ? const Color(0xFFF5C84A) : c.warn;
    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(color: onDark ? kYellow.withValues(alpha: .14) : c.warnBg, borderRadius: BorderRadius.circular(13)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(CupertinoIcons.sparkles, size: 13, color: fg),
        const SizedBox(width: 6),
        Text("BEE'S PLUS", style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: .9, color: fg)),
      ]),
    );
  }
}

class GoldText extends StatelessWidget {
  const GoldText(this.text, {super.key, required this.style});
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => ShaderMask(
        shaderCallback: (r) => kGold.createShader(r),
        child: Text(text, style: style.copyWith(color: Colors.white)),
      );
}

/// iOS "inset grouped" ro'yxat: oq karta, ichida chiziq bilan ajratilgan qatorlar.
class Section extends StatelessWidget {
  const Section({super.key, required this.children, this.padding = const EdgeInsets.symmetric(horizontal: 16)});
  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        clipBehavior: Clip.antiAlias,
        padding: padding,
        decoration: BoxDecoration(color: context.c.surf, borderRadius: BorderRadius.circular(12)),
        child: Column(children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1) Divider(height: .6, thickness: .6, indent: children[i] is MenuRow && (children[i] as MenuRow).icon != null ? 42 : 0, color: context.c.line),
          ],
        ]),
      );
}

/// iOS Sozlamalar uslubidagi qator: rangli kvadrat belgi, matn, qiymat va ›.
class MenuRow extends StatelessWidget {
  const MenuRow(this.icon, this.label, {super.key, this.value, this.onTap, this.color, this.tile, this.chevron = true});
  final IconData? icon;
  final String label;
  final String? value;
  final VoidCallback? onTap;
  final Color? color;
  final Color? tile;
  final bool chevron;

  static const _palette = [Color(0xFF007AFF), Color(0xFF34C759), Color(0xFFFF9500), Color(0xFFFF2D55), Color(0xFF5856D6), Color(0xFF30B0C7), Color(0xFFAF52DE)];

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final bg = tile ?? (color != null ? color! : _palette[(icon?.codePoint ?? 0) % _palette.length]);
    return Tap(
      radius: 0,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 46),
        child: Row(children: [
          if (icon != null) ...[
            Container(width: 30, height: 30, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(7)), child: Icon(icon, size: 18, color: Colors.white)),
            const SizedBox(width: 12),
          ],
          Expanded(child: Padding(padding: const EdgeInsets.symmetric(vertical: 11), child: Text(label, style: TextStyle(fontSize: 16.5, letterSpacing: -.3, color: color ?? c.text)))),
          if (value != null) ConstrainedBox(constraints: const BoxConstraints(maxWidth: 150), child: Text(value!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, color: c.muted))),
          if (chevron && onTap != null) ...[const SizedBox(width: 6), Icon(CupertinoIcons.chevron_forward, size: 17, color: c.faint)],
        ]),
      ),
    );
  }
}

// ─── Raqamli klaviatura (Telegram uslubida) ─────────

class Keypad extends StatelessWidget {
  const Keypad({super.key, required this.onKey, required this.onDelete});
  final ValueChanged<String> onKey;
  final VoidCallback onDelete;

  static const _keys = [['1', ''], ['2', 'ABC'], ['3', 'DEF'], ['4', 'GHI'], ['5', 'JKL'], ['6', 'MNO'], ['7', 'PQRS'], ['8', 'TUV'], ['9', 'WXYZ'], ['', ''], ['0', ''], ['<', '']];

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      color: c.pad,
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 28),
      child: GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 3,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        childAspectRatio: 2.4,
        children: [
          for (final k in _keys)
            if (k[0].isEmpty)
              const SizedBox()
            else if (k[0] == '<')
              Tap(radius: 12, onTap: onDelete, child: Icon(CupertinoIcons.delete_left, color: c.text, size: 22))
            else
              Container(
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), boxShadow: const [BoxShadow(color: Color(0x1F000000), offset: Offset(0, 1))]),
                child: Tap(
                  radius: 12,
                  color: c.key,
                  onTap: () => onKey(k[0]),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(k[0], style: const TextStyle(fontSize: 24, height: 1.1)),
                    if (k[1].isNotEmpty) Text(k[1], style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: 1.2, color: c.muted)),
                  ]),
                ),
              ),
        ],
      ),
    );
  }
}

void toast(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 2)));
}
