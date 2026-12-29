import 'package:flutter/widgets.dart';

/// Pastki navbar uchun o'z chizilgan ikonkalar: 24 birlikli to'r, bir xil
/// chiziq qalinligi, yumaloq uchlar. Faol holatda shakl to'ladi.
enum NavGlyph { home, doctors, services, profile }

class NavIcon extends StatelessWidget {
  const NavIcon(this.glyph, {super.key, required this.active, required this.color, required this.cutout, this.size = 26});
  final NavGlyph glyph;
  final bool active;
  final Color color;

  /// To'lgan shakl ichidagi detallar rangi (navbar foni).
  final Color cutout;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _NavPainter(glyph, active, color, cutout)),
      );
}

class _NavPainter extends CustomPainter {
  _NavPainter(this.glyph, this.active, this.color, this.cutout);
  final NavGlyph glyph;
  final bool active;
  final Color color, cutout;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;
    final cut = Paint()
      ..color = cutout
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round;

    switch (glyph) {
      case NavGlyph.home:
        // Yumaloq uy, o'rtasida kichik tibbiy xoch.
        final house = Path()
          ..moveTo(4, 10.2)
          ..quadraticBezierTo(4, 9.4, 4.7, 8.9)
          ..lineTo(11, 4.1)
          ..quadraticBezierTo(12, 3.4, 13, 4.1)
          ..lineTo(19.3, 8.9)
          ..quadraticBezierTo(20, 9.4, 20, 10.2)
          ..lineTo(20, 18)
          ..quadraticBezierTo(20, 20, 18, 20)
          ..lineTo(6, 20)
          ..quadraticBezierTo(4, 20, 4, 18)
          ..close();
        if (active) {
          canvas.drawPath(house, fill);
          canvas.drawPath(house, stroke);
        } else {
          canvas.drawPath(house, stroke);
        }
        final cross = active ? cut : stroke;
        canvas.drawLine(const Offset(12, 11), const Offset(12, 16), cross);
        canvas.drawLine(const Offset(9.5, 13.5), const Offset(14.5, 13.5), cross);
      case NavGlyph.doctors:
        // Stetoskop.
        final tube = Path()
          ..moveTo(5.5, 3.5)
          ..lineTo(5.5, 8.5)
          ..arcToPoint(const Offset(14.5, 8.5), radius: const Radius.circular(4.5), clockwise: false)
          ..lineTo(14.5, 3.5)
          ..moveTo(10, 13)
          ..lineTo(10, 15.5)
          ..arcToPoint(const Offset(18, 15.5), radius: const Radius.circular(4), clockwise: false)
          ..lineTo(18, 13.2);
        canvas.drawPath(tube, active ? (Paint.from(stroke)..strokeWidth = 2.1) : stroke);
        canvas.drawLine(const Offset(4.3, 3.5), const Offset(6.7, 3.5), stroke);
        canvas.drawLine(const Offset(13.3, 3.5), const Offset(15.7, 3.5), stroke);
        if (active) {
          canvas.drawCircle(const Offset(18, 10.8), 2.6, fill);
          canvas.drawCircle(const Offset(18, 10.8), .9, Paint()..color = cutout);
        } else {
          canvas.drawCircle(const Offset(18, 10.8), 2.4, stroke);
        }
      case NavGlyph.services:
        // 3 ta yumaloq kvadrat + tibbiy xoch.
        const r = Radius.circular(2.4);
        for (final o in const [Offset(4, 4), Offset(4, 13.5), Offset(13.5, 13.5)]) {
          final rect = RRect.fromRectAndRadius(Rect.fromLTWH(o.dx, o.dy, 6.5, 6.5), r);
          canvas.drawRRect(rect, active ? fill : stroke);
          if (active) canvas.drawRRect(rect, stroke);
        }
        final p = active ? (Paint.from(stroke)..strokeWidth = 2.3) : stroke;
        canvas.drawLine(const Offset(16.75, 4), const Offset(16.75, 10.5), p);
        canvas.drawLine(const Offset(13.5, 7.25), const Offset(20, 7.25), p);
      case NavGlyph.profile:
        // Bosh va yelkalar.
        final shoulders = Path()
          ..moveTo(4.5, 20)
          ..quadraticBezierTo(4.5, 14, 12, 14)
          ..quadraticBezierTo(19.5, 14, 19.5, 20)
          ..close();
        if (active) {
          canvas.drawCircle(const Offset(12, 8), 4, fill);
          canvas.drawCircle(const Offset(12, 8), 4, stroke);
          canvas.drawPath(shoulders, fill);
          canvas.drawPath(shoulders, stroke);
        } else {
          canvas.drawCircle(const Offset(12, 8), 3.8, stroke);
          canvas.drawPath(
              Path()
                ..moveTo(4.5, 20)
                ..quadraticBezierTo(4.5, 14, 12, 14)
                ..quadraticBezierTo(19.5, 14, 19.5, 20),
              stroke);
        }
    }
  }

  @override
  bool shouldRepaint(_NavPainter o) => o.glyph != glyph || o.active != active || o.color != color || o.cutout != cutout;
}
