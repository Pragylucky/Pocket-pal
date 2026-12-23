import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// A small, local-only budget illustration for the Sticker Zine theme.
class StickerBudgetJar extends StatefulWidget {
  const StickerBudgetJar({
    super.key,
    required this.remaining,
    required this.animate,
  });

  final double remaining;
  final bool animate;

  @override
  State<StickerBudgetJar> createState() => _StickerBudgetJarState();
}

class _StickerBudgetJarState extends State<StickerBudgetJar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _tap = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
  );

  @override
  void dispose() {
    _tap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final level = widget.remaining.clamp(0.0, 1.0);
    return Semantics(
      button: true,
      label:
          'Money jar, ${(level * 100).round()} percent of budget left. Tap to wiggle.',
      child: GestureDetector(
        onTap: () {
          if (!widget.animate) return;
          HapticFeedback.selectionClick();
          _tap.forward(from: 0);
        },
        child: AnimatedBuilder(
          animation: _tap,
          builder: (context, child) {
            final t = _tap.value;
            return Transform.rotate(
              angle: widget.animate
                  ? math.sin(t * math.pi * 5) * (1 - t) * .11
                  : 0,
              child: child,
            );
          },
          child: SizedBox(
            width: 91,
            height: 115,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: level),
              duration: widget.animate
                  ? const Duration(milliseconds: 850)
                  : Duration.zero,
              curve: Curves.easeOutBack,
              builder: (context, value, _) => CustomPaint(
                painter: _JarPainter(value.clamp(0.0, 1.0)),
                child: Align(
                  alignment: const Alignment(.8, .08),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8ED),
                      border: Border.all(
                        color: const Color(0xFF17121F),
                        width: 1.8,
                      ),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      '${(level * 100).round()}%',
                      style: const TextStyle(
                        color: Color(0xFF17121F),
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        height: 1,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _JarPainter extends CustomPainter {
  const _JarPainter(this.level);
  final double level;

  @override
  void paint(Canvas canvas, Size size) {
    const outline = Color(0xFF17121F);
    final glass = Path()
      ..moveTo(24, 17)
      ..lineTo(66, 17)
      ..lineTo(66, 27)
      ..quadraticBezierTo(76, 31, 76, 44)
      ..lineTo(76, 96)
      ..quadraticBezierTo(76, 107, 65, 107)
      ..lineTo(25, 107)
      ..quadraticBezierTo(14, 107, 14, 96)
      ..lineTo(14, 44)
      ..quadraticBezierTo(14, 31, 24, 27)
      ..close();
    canvas.drawPath(glass, Paint()..color = const Color(0xFFFFF8ED));
    canvas.save();
    canvas.clipPath(glass);
    final waterline = 105 - 74 * level;
    final liquid = Path()
      ..moveTo(10, waterline)
      ..quadraticBezierTo(30, waterline - 5, 46, waterline)
      ..quadraticBezierTo(64, waterline + 5, 80, waterline - 1)
      ..lineTo(80, 112)
      ..lineTo(10, 112)
      ..close();
    canvas.drawPath(liquid, Paint()..color = const Color(0xFFFF4FA3));
    canvas.drawCircle(
      Offset(30, waterline + 22),
      3.5,
      Paint()..color = Colors.white70,
    );
    canvas.drawCircle(
      Offset(58, waterline + 40),
      2.4,
      Paint()..color = Colors.white70,
    );
    canvas.restore();
    canvas.drawPath(
      glass,
      Paint()
        ..color = outline
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(20, 9, 50, 16),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFF8D65E8),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(20, 9, 50, 16),
        const Radius.circular(5),
      ),
      Paint()
        ..color = outline
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke,
    );
    canvas.drawLine(
      const Offset(23, 46),
      const Offset(23, 80),
      Paint()
        ..color = Colors.white.withValues(alpha: .85)
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_JarPainter oldDelegate) => oldDelegate.level != level;
}

/// Quiet dots add the paper-zine texture without an image or network request.
class StickerDotPainter extends CustomPainter {
  const StickerDotPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final dot = Paint()..color = const Color(0xFF17121F).withValues(alpha: .12);
    for (var y = 14.0; y < size.height; y += 24) {
      for (var x = 12.0; x < size.width; x += 24) {
        canvas.drawCircle(Offset(x, y), 1.25, dot);
      }
    }
  }

  @override
  bool shouldRepaint(StickerDotPainter oldDelegate) => false;
}
