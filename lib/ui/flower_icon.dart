import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/colors.dart';

/// The app's own mark: eight soft petals in the feeling colours, the same
/// flower as the launcher icon (design/generate.mjs). Used as the button that
/// opens the choice of wheels.
class FlowerIcon extends StatelessWidget {
  const FlowerIcon({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return CustomPaint(size: Size.square(size), painter: _FlowerPainter(c));
  }
}

class _FlowerPainter extends CustomPainter {
  _FlowerPainter(this.c);

  final AppColors c;

  /// The launcher icon's colours, Plutchik's order clockwise from 12: the
  /// wheel's tints, a little brighter (design/generate.mjs).
  static const _petals = [
    Color(0xFFF2B700),
    Color(0xFF98C660),
    Color(0xFF58B68C),
    Color(0xFF61C2DA),
    Color(0xFF7EA6E4),
    Color(0xFFBA91D7),
    Color(0xFFF17353),
    Color(0xFFFD9400),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final dark = c.brightness == Brightness.dark;
    // The launcher icon's petal on a 1024 canvas; its tip reaches r 442.
    final s = size.shortestSide / 2 / 442;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(s);
    canvas.translate(-512, -512);
    final petal = Path()
      ..moveTo(512, 418)
      ..cubicTo(488, 380, 430, 300, 414, 236)
      ..cubicTo(396, 160, 446, 74, 512, 70)
      ..cubicTo(578, 74, 628, 160, 610, 236)
      ..cubicTo(594, 300, 536, 380, 512, 418)
      ..close();
    // Thin gaps in the button's own colour.
    final edge = Paint()
      ..color = c.surface
      ..style = PaintingStyle.stroke
      ..strokeWidth = 24
      ..strokeJoin = StrokeJoin.round;
    for (var i = 0; i < _petals.length; i++) {
      var colour = _petals[i];
      // At night the petals stay soft: a little of the evening mixed in.
      if (dark) colour = Color.lerp(colour, c.surface, 0.18)!;
      canvas.save();
      canvas.translate(512, 512);
      canvas.rotate(i * math.pi / 4);
      canvas.translate(-512, -512);
      canvas.drawPath(petal, Paint()..color = colour);
      canvas.drawPath(petal, edge);
      canvas.restore();
    }
    canvas.drawCircle(const Offset(512, 512), 96, Paint()..color = c.surface);
    canvas.drawCircle(
      const Offset(512, 512),
      96,
      Paint()
        ..color = c.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 20,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FlowerPainter oldDelegate) => oldDelegate.c != c;
}
