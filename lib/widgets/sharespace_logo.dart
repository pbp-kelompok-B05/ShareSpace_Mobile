import 'package:flutter/material.dart';

/// Logo ShareSpace: kotak hijau tua dengan dua panah melingkar (berbagi),
/// sama dengan logo di desain Figma dan situs web.
class ShareSpaceLogo extends StatelessWidget {
  const ShareSpaceLogo({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Logo ShareSpace',
      child: SizedBox.square(
        dimension: size,
        child: const CustomPaint(painter: _LogoPainter()),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter();

  static const _background = Color(0xFF123D29);
  static const _light = Color(0xFFF6F7F1);
  static const _lime = Color(0xFFC6EF9F);

  /// Jalur panah dalam koordinat 160 × 160 (dari SVG desain).
  static Path _arrow() => Path()
    ..moveTo(72, 72)
    ..cubicTo(56, 68, 42, 62, 42, 51)
    ..cubicTo(42, 37, 61, 28, 81, 30)
    ..cubicTo(101, 32, 117, 44, 121, 62)
    ..moveTo(105, 54)
    ..lineTo(121, 62)
    ..lineTo(129, 46);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 160, size.height / 160);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 160, 160),
        const Radius.circular(35),
      ),
      Paint()..color = _background,
    );
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final arrow = _arrow();
    canvas.drawPath(arrow, stroke..color = _light);
    canvas.save();
    canvas.translate(160, 160);
    canvas.rotate(3.141592653589793);
    canvas.drawPath(arrow, stroke..color = _lime);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
