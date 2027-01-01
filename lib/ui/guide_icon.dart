import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/wheels.dart';
import '../theme/colors.dart';
import '../theme/palette.dart';

/// The picture on the "Kaip naudotis" button: an open book with the wheel
/// rising out of it like a sun, in the wheel's own colours and order.
class GuideIcon extends StatelessWidget {
  const GuideIcon({super.key, this.size = 38});

  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _GuidePainter(AppColors.of(context)),
  );
}

class _GuidePainter extends CustomPainter {
  const _GuidePainter(this.c);

  final AppColors c;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 32 × 32 grid.
    canvas.scale(size.width / 32, size.height / 32);
    _wheel(canvas);
    _book(canvas);
  }

  /// The upper half of the wheel: one slice per family, left to right.
  void _wheel(Canvas canvas) {
    const gap = 0.1;
    final families = appWheel.families;
    final inner = Rect.fromCircle(center: const Offset(16, 16.6), radius: 3.2);
    final outer = Rect.fromCircle(center: const Offset(16, 16.6), radius: 14);
    final sweep = math.pi / families.length;
    for (var i = 0; i < families.length; i++) {
      var colour = Palette.light[families[i].hue]!.strong;
      // The wheel's evening tints are too dark this small: the day ones,
      // with a little of the evening mixed in.
      if (c.brightness == Brightness.dark) {
        colour = Color.lerp(colour, c.surface, 0.18)!;
      }
      final start = math.pi + sweep * i + gap / 2;
      canvas.drawPath(
        Path()
          ..arcTo(outer, start, sweep - gap, true)
          ..arcTo(inner, start + sweep - gap, gap - sweep, false)
          ..close(),
        Paint()..color = colour,
      );
    }
  }

  void _book(Canvas canvas) {
    final ink = Paint()
      ..color = c.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // Two pages that meet at the spine.
    for (final side in const [-1.0, 1.0]) {
      double x(double fromSpine) => 16 + side * fromSpine;
      canvas.drawPath(
        Path()
          ..moveTo(16, 20.9)
          ..cubicTo(x(3), 18.9, x(8), 17.9, x(12.5), 18.5)
          ..lineTo(x(12.5), 27)
          ..cubicTo(x(8), 26.4, x(3), 27.4, 16, 29.4)
          ..close(),
        ink,
      );
    }
  }

  @override
  bool shouldRepaint(_GuidePainter oldDelegate) => oldDelegate.c != c;
}
