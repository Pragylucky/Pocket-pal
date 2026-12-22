import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Corner illustrations leave the text and transaction totals unobstructed.
class SceneArt extends CustomPainter {
  const SceneArt(this.name, this.color);
  final String name;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    if (name == 'Moonlit Academy') {
      final moon = Offset(size.width - 33, 32);
      final disc = Path()..addOval(Rect.fromCircle(center: moon, radius: 14));
      final cutout = Path()
        ..addOval(
          Rect.fromCircle(center: moon + const Offset(6, -5), radius: 12),
        );
      canvas.drawPath(
        Path.combine(PathOperation.difference, disc, cutout),
        paint,
      );
      for (final star in const [
        (62.0, 24.0, 5.0),
        (17.0, 50.0, 3.0),
        (52.0, 47.0, 2.5),
        (81.0, 33.0, 2.0),
      ]) {
        final center = Offset(size.width - star.$1, star.$2);
        final path = Path();
        for (var i = 0; i < 8; i++) {
          final angle = math.pi * i / 4;
          final r = star.$3 * (i.isEven ? 1 : .3);
          final point =
              center + Offset(math.cos(angle) * r, math.sin(angle) * r * 1.35);
          if (i == 0) {
            path.moveTo(point.dx, point.dy);
          } else {
            path.lineTo(point.dx, point.dy);
          }
        }
        canvas.drawPath(path..close(), paint);
      }
    } else if (name == 'Ink Pop') {
      for (var row = 0; row < 6; row++) {
        for (var col = 0; col < 9 - row; col++) {
          canvas.drawCircle(
            Offset(size.width - 12 - col * 8, 12 + row * 8),
            2.6 - (row + col) * .24,
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(SceneArt oldDelegate) =>
      name != oldDelegate.name || color != oldDelegate.color;
}
