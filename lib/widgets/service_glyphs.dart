import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Duotone service-category glyphs: navy line work with one teal accent,
/// drawn natively so every module shares the same icon family.
enum ServiceGlyphKind {
  electrician,
  plumber,
  mechanic,
  carpenter,
  painter,
  cleaner,
  ac,
  other
}

ServiceGlyphKind glyphFor(String category) {
  final value = category.toLowerCase();
  if (value.contains('electric')) return ServiceGlyphKind.electrician;
  if (value.contains('plumb')) return ServiceGlyphKind.plumber;
  if (value.contains('mechanic')) return ServiceGlyphKind.mechanic;
  if (value.contains('carpent')) return ServiceGlyphKind.carpenter;
  if (value.contains('paint')) return ServiceGlyphKind.painter;
  if (value.contains('clean')) return ServiceGlyphKind.cleaner;
  if (value.contains('ac ') ||
      value.startsWith('ac') ||
      value.contains('hvac')) {
    return ServiceGlyphKind.ac;
  }
  return ServiceGlyphKind.other;
}

class ServiceGlyph extends StatelessWidget {
  final String category;
  final double size;
  const ServiceGlyph({super.key, required this.category, this.size = 28});
  @override
  Widget build(BuildContext context) => Semantics(
      label: category,
      child: CustomPaint(
          size: Size.square(size), painter: _GlyphPainter(glyphFor(category))));
}

/// A tinted square holding a category glyph, as used on job and proposal cards.
class ServiceGlyphBox extends StatelessWidget {
  final String category;
  final double size;
  final bool selected;
  const ServiceGlyphBox(
      {super.key,
      required this.category,
      this.size = 56,
      this.selected = false});
  @override
  Widget build(BuildContext context) => Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
          color: selected
              ? AppColors.cyan500.withValues(alpha: .12)
              : AppColors.navy50,
          borderRadius: BorderRadius.circular(size * .24)),
      child: ServiceGlyph(category: category, size: size * .58));
}

class _GlyphPainter extends CustomPainter {
  final ServiceGlyphKind kind;
  _GlyphPainter(this.kind);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final line = Paint()
      ..color = AppColors.navy600
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final accent = Paint()..color = AppColors.cyan500;
    final white = Paint()..color = Colors.white;
    switch (kind) {
      case ServiceGlyphKind.electrician:
        final bolt = Path()
          ..moveTo(13.5, 2)
          ..lineTo(4.5, 13.5)
          ..lineTo(11, 13.5)
          ..lineTo(10, 22)
          ..lineTo(19.5, 9.5)
          ..lineTo(13, 9.5)
          ..close();
        canvas.drawPath(bolt, accent);
        canvas.drawPath(bolt, line);
      case ServiceGlyphKind.plumber:
        canvas.drawLine(const Offset(6.5, 3.5), const Offset(12.5, 3.5), line);
        canvas.drawLine(const Offset(9.5, 3.5), const Offset(9.5, 7.5), line);
        final body = Path()
          ..moveTo(2.5, 7.5)
          ..lineTo(15, 7.5)
          ..quadraticBezierTo(20, 7.5, 20, 12.5)
          ..lineTo(20, 13.5)
          ..lineTo(16, 13.5)
          ..lineTo(16, 12.5)
          ..quadraticBezierTo(16, 11.5, 15, 11.5)
          ..lineTo(2.5, 11.5)
          ..close();
        canvas.drawPath(body, white);
        canvas.drawPath(body, line);
        final drop = Path()
          ..moveTo(18, 15.5)
          ..quadraticBezierTo(20.6, 19, 18, 21)
          ..quadraticBezierTo(15.4, 19, 18, 15.5)
          ..close();
        canvas.drawPath(drop, accent);
        canvas.drawPath(drop, line..strokeWidth = 1.3);
      case ServiceGlyphKind.mechanic:
        final gear = Path();
        for (var i = 0; i < 16; i++) {
          final r = i.isEven ? 9.5 : 7.4;
          final a1 = (i - .5) * math.pi / 8, a2 = (i + .5) * math.pi / 8;
          final p1 = Offset(12 + r * math.cos(a1), 12 + r * math.sin(a1));
          final p2 = Offset(12 + r * math.cos(a2), 12 + r * math.sin(a2));
          if (i == 0) {
            gear.moveTo(p1.dx, p1.dy);
          } else {
            gear.lineTo(p1.dx, p1.dy);
          }
          gear.lineTo(p2.dx, p2.dy);
        }
        gear.close();
        canvas.drawPath(gear, white);
        canvas.drawPath(gear, line);
        canvas.drawCircle(const Offset(12, 12), 3.2, accent);
        canvas.drawCircle(const Offset(12, 12), 3.2, line);
      case ServiceGlyphKind.carpenter:
        canvas.save();
        canvas.translate(12, 12);
        canvas.rotate(-math.pi / 4);
        final handle = RRect.fromRectAndRadius(
            const Rect.fromLTWH(-1.6, -3, 3.2, 13.5),
            const Radius.circular(1.6));
        canvas.drawRRect(handle, accent);
        canvas.drawRRect(handle, line);
        final head = Path()
          ..moveTo(-6, -8)
          ..lineTo(4.5, -8)
          ..lineTo(6.5, -6)
          ..lineTo(4.5, -4)
          ..lineTo(-6, -4)
          ..close();
        canvas.drawPath(head, white);
        canvas.drawPath(head, line);
        canvas.restore();
      case ServiceGlyphKind.painter:
        final roller = RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 3, 14, 5.5), const Radius.circular(1.8));
        canvas.drawRRect(roller, accent);
        canvas.drawRRect(roller, line);
        final frame = Path()
          ..moveTo(17, 5.75)
          ..lineTo(20, 5.75)
          ..lineTo(20, 11)
          ..lineTo(11, 11)
          ..lineTo(11, 14);
        canvas.drawPath(frame, line);
        final grip = RRect.fromRectAndRadius(
            const Rect.fromLTWH(9.3, 14, 3.4, 7.5), const Radius.circular(1.4));
        canvas.drawRRect(grip, white);
        canvas.drawRRect(grip, line);
      case ServiceGlyphKind.cleaner:
        for (final bubble in const [
          Offset(8.5, 9),
          Offset(12.5, 7.4),
          Offset(16, 9.3)
        ]) {
          canvas.drawCircle(bubble, 2.4, accent);
          canvas.drawCircle(bubble, 2.4, line);
        }
        final bucket = Path()
          ..moveTo(4.5, 11)
          ..lineTo(19.5, 11)
          ..lineTo(17.8, 20)
          ..quadraticBezierTo(17.6, 21, 16.6, 21)
          ..lineTo(7.4, 21)
          ..quadraticBezierTo(6.4, 21, 6.2, 20)
          ..close();
        canvas.drawPath(bucket, white);
        canvas.drawPath(bucket, line);
        canvas.drawLine(const Offset(19.5, 3), const Offset(19.5, 6), line);
        canvas.drawLine(const Offset(18, 4.5), const Offset(21, 4.5), line);
      case ServiceGlyphKind.ac:
        final unit = RRect.fromRectAndRadius(
            const Rect.fromLTWH(2.5, 4, 19, 8.5), const Radius.circular(2));
        canvas.drawRRect(unit, white);
        canvas.drawRRect(unit, line);
        canvas.drawLine(const Offset(5.5, 10), const Offset(18.5, 10), line);
        final flow = Paint()
          ..color = AppColors.cyan700
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round;
        for (final x in const [8.0, 12.0, 16.0]) {
          canvas.drawPath(
              Path()
                ..moveTo(x, 15)
                ..quadraticBezierTo(x - 1.4, 17, x, 18.5)
                ..quadraticBezierTo(x + 1.4, 20, x, 21.5),
              flow);
        }
      case ServiceGlyphKind.other:
        for (final origin in const [
          Offset(3.5, 3.5),
          Offset(13.5, 3.5),
          Offset(3.5, 13.5),
          Offset(13.5, 13.5)
        ]) {
          final tile = RRect.fromRectAndRadius(
              origin & const Size(7, 7), const Radius.circular(2));
          if (origin == const Offset(13.5, 13.5)) {
            canvas.drawRRect(tile, accent);
          }
          canvas.drawRRect(tile, line);
        }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GlyphPainter oldDelegate) =>
      oldDelegate.kind != kind;
}
