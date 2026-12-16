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

// ─── Tugmalar ───────────────────────────────────────

class Tap extends StatelessWidget {
  const Tap({super.key, required this.child, this.onTap, this.radius = 18, this.color, this.gradient, this.border});
  final Widget child;
  final VoidCallback? onTap;
  final double radius;
  final Color? color;
  final Gradient? gradient;
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(color: color, gradient: gradient, borderRadius: r, border: border),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(borderRadius: r, onTap: onTap, child: child),
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton(this.label, {super.key, this.onTap, this.gold = false, this.icon});
  final String label;
  final VoidCallback? onTap;
  final bool gold;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final fg = gold ? kInk : c.priText;
    return Container(
      height: 56,
      decoration: gold
          ? BoxDecoration(borderRadius: BorderRadius.circular(18), boxShadow: const [BoxShadow(color: Color(0x66D6A000), blurRadius: 24, offset: Offset(0, 12), spreadRadius: -10)])
          : null,
      child: Tap(
        onTap: onTap,
        color: gold ? null : (onTap == null ? c.pri.withValues(alpha: .35) : c.pri),
        gradient: gold ? kGold : null,
        child: Center(
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[Icon(icon, size: 19, color: fg), const SizedBox(width: 8)],
            Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, fontWeight: gold ? FontWeight.w800 : FontWeight.w700, color: fg))),
          ]),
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
        height: 52,
        child: Tap(onTap: onTap, child: Center(child: Text(label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: color ?? context.c.text)))),
      );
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
    return Tooltip(
      message: tooltip ?? '',
      child: SizedBox(
        width: 44,
        height: 44,
        child: Stack(children: [
          Positioned.fill(child: Tap(radius: 22, color: c.surf, onTap: onTap, child: Icon(icon, size: 21, color: c.text))),
          if (dot)
            Positioned(
              top: 11,
              right: 12,
              child: Container(width: 8, height: 8, decoration: BoxDecoration(color: kYellow, shape: BoxShape.circle, border: Border.all(color: c.surf, width: 2))),
            ),
        ]),
      ),
    );
  }
}

class TopBar extends StatelessWidget {
  const TopBar({super.key, this.title = '', this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(children: [
        CircleBtn(Icons.arrow_back_ios_new_rounded, tooltip: 'Orqaga', onTap: () => Navigator.of(context).maybePop()),
        Expanded(child: Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
        trailing ?? const SizedBox(width: 44),
      ]);
}

class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: Text(title, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -1))),
        if (trailing != null) trailing!,
      ]);
}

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
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(color: c.surf, borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            Icon(Icons.search_rounded, color: c.muted, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: controller,
                readOnly: readOnly,
                onTap: onTap,
                onChanged: onChanged,
                style: TextStyle(fontSize: 15.5, color: c.text),
                cursorColor: kYellow,
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: hint,
                  hintStyle: TextStyle(fontSize: 15.5, color: c.muted),
                ),
              ),
            ),
          ]),
        ),
      ),
      if (onFilter != null) ...[
        const SizedBox(width: 8),
        SizedBox(width: 52, height: 52, child: Tap(radius: 16, color: c.pri, onTap: onFilter, child: Icon(Icons.tune_rounded, color: c.priText))),
      ],
    ]);
  }
}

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
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: bg ?? c.surf, borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        for (var i = 0; i < items.length; i++)
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 38,
                alignment: Alignment.center,
                decoration: i == value
                    ? BoxDecoration(color: c.segOn, borderRadius: BorderRadius.circular(11), boxShadow: const [BoxShadow(color: Color(0x1F000000), blurRadius: 3, offset: Offset(0, 1))])
                    : const BoxDecoration(),
                child: Text(items[i], style: TextStyle(fontSize: 14, fontWeight: i == value ? FontWeight.w700 : FontWeight.w500, color: i == value ? c.text : c.muted)),
              ),
            ),
          ),
      ]),
    );
  }
}

class Toggle extends StatelessWidget {
  const Toggle({super.key, required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => onChanged(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 46,
          height: 28,
          padding: const EdgeInsets.all(3),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          decoration: BoxDecoration(color: value ? kYellow : context.c.line, borderRadius: BorderRadius.circular(14)),
          child: Container(width: 22, height: 22, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Color(0x40000000), blurRadius: 2, offset: Offset(0, 1))])),
        ),
      );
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
      radius: 12,
      onTap: onTap,
      color: selected ? c.pri : (outlined ? null : c.surf),
      border: outlined ? Border.all(color: c.line, width: 1.5) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        child: Text(label, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: selected ? c.priText : c.text)),
      ),
    );
  }
}

// ─── Kichik elementlar ──────────────────────────────

class Avatar extends StatelessWidget {
  const Avatar(this.initials, {super.key, this.size = 54, this.color = kYellow, this.live = false});
  final String initials;
  final double size;
  final Color color;
  final bool live;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(size * .36)),
            child: Text(initials, style: TextStyle(fontSize: size * .34, fontWeight: FontWeight.w700, color: kInk)),
          ),
          if (live)
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(width: 14, height: 14, decoration: BoxDecoration(color: kLiveGreen, shape: BoxShape.circle, border: Border.all(color: context.c.bg, width: 3))),
            ),
        ]),
      );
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
        Icon(Icons.auto_awesome, size: 12, color: c.warn),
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
        Icon(Icons.auto_awesome, size: 13, color: fg),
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

class Section extends StatelessWidget {
  const Section({super.key, required this.children, this.padding = const EdgeInsets.symmetric(horizontal: 16)});
  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(color: context.c.surf, borderRadius: BorderRadius.circular(20)),
        child: Column(children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1) Divider(height: 1, thickness: 1, color: context.c.line),
          ],
        ]),
      );
}

class MenuRow extends StatelessWidget {
  const MenuRow(this.icon, this.label, {super.key, this.value, this.onTap, this.color});
  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 54,
        child: Row(children: [
          Icon(icon, size: 21, color: color ?? c.text),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w500, color: color ?? c.text))),
          if (value != null) Text(value!, style: TextStyle(fontSize: 13.5, color: c.muted)),
          const SizedBox(width: 6),
          Icon(Icons.chevron_right_rounded, size: 20, color: c.faint),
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
              Tap(radius: 12, onTap: onDelete, child: Icon(Icons.backspace_outlined, color: c.text, size: 22))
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
