import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// A small, local-only budget illustration for the Sticker Zine theme.
class StickerBudgetJar extends StatefulWidget {
  const StickerBudgetJar({
    super.key,
    required this.remaining,
    required this.animate,
    required this.reaction,
    required this.income,
  });

  final double remaining;
  final bool animate;
  final int reaction;
  final bool income;

  @override
  State<StickerBudgetJar> createState() => _StickerBudgetJarState();
}

class _StickerBudgetJarState extends State<StickerBudgetJar>
    with TickerProviderStateMixin {
  late final AnimationController _tap = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
  );
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3400),
  );
  late final AnimationController _coins = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 780),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _wave.repeat();
  }

  @override
  void didUpdateWidget(StickerBudgetJar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate != oldWidget.animate) {
      if (widget.animate) {
        _wave.repeat();
      } else {
        _wave.stop();
        _tap.stop();
        _coins.stop();
      }
    }
    if (widget.animate && widget.reaction != oldWidget.reaction) {
      _tap.forward(from: 0);
      _coins.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _tap.dispose();
    _wave.dispose();
    _coins.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final level = widget.remaining.clamp(0.0, 1.0);
    return Semantics(
      button: widget.animate,
      label: widget.animate
          ? 'Money jar, ${(level * 100).round()} percent of budget left. Tap to wiggle.'
          : 'Money jar, ${(level * 100).round()} percent of budget left.',
      child: GestureDetector(
        onTap: widget.animate
            ? () {
                HapticFeedback.selectionClick();
                _tap.forward(from: 0);
              }
            : null,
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
              builder: (context, value, _) => AnimatedBuilder(
                animation: Listenable.merge([_wave, _coins]),
                builder: (context, child) => RepaintBoundary(
                  child: CustomPaint(
                    painter: _JarPainter(
                      value.clamp(0.0, 1.0),
                      widget.animate ? _wave.value : 0,
                      widget.animate ? _coins.value : 1,
                      widget.income,
                    ),
                    child: child,
                  ),
                ),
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
  const _JarPainter(this.level, this.wave, this.coins, this.income);
  final double level;
  final double wave;
  final double coins;
  final bool income;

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
    for (var layer = 1; layer >= 0; layer--) {
      final liquid = Path();
      for (var x = 10.0; x <= 80; x += 4) {
        final height =
            waterline +
            math.sin(x / 12 + wave * math.pi * 2 * (layer == 0 ? 1 : -1)) *
                (layer == 0 ? 3.1 : 2.2) +
            layer * 3;
        if (x == 10) {
          liquid.moveTo(x, height);
        } else {
          liquid.lineTo(x, height);
        }
      }
      liquid
        ..lineTo(80, 112)
        ..lineTo(10, 112)
        ..close();
      canvas.drawPath(
        liquid,
        Paint()
          ..color = layer == 0
              ? const Color(0xFFFF4FA3)
              : const Color(0xFFFFA3CE),
      );
    }
    for (var i = 0; i < 3; i++) {
      final rise = ((wave + i / 3) % 1);
      final y = 103 - rise * (101 - waterline);
      canvas.drawCircle(
        Offset(28.0 + i * 15, y),
        2.0 + i * .5,
        Paint()..color = Colors.white.withValues(alpha: (1 - rise) * .72),
      );
    }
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
    if (coins < 1 && coins > 0) {
      for (var i = 0; i < 5; i++) {
        final spread = (i - 2) * (7.0 + 2 * coins);
        final x = 44 + spread;
        final y = income
            ? 65 - coins * (40 + i * 3)
            : 32 + coins * (45 + i * 4);
        final paint = Paint()
          ..color = const Color(0xFFFFD84D).withValues(alpha: 1 - coins);
        canvas.drawCircle(Offset(x, y), 4.5, paint);
        canvas.drawCircle(
          Offset(x, y),
          4.5,
          Paint()
            ..color = outline.withValues(alpha: 1 - coins)
            ..strokeWidth = 1.5
            ..style = PaintingStyle.stroke,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_JarPainter oldDelegate) =>
      oldDelegate.level != level ||
      oldDelegate.wave != wave ||
      oldDelegate.coins != coins ||
      oldDelegate.income != income;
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

/// Gives the main Sticker Zine actions the reference's pressed-paper feel.
class StickerPressable extends StatefulWidget {
  const StickerPressable({
    super.key,
    required this.child,
    required this.enabled,
    required this.animate,
  });

  final Widget child;
  final bool enabled;
  final bool animate;

  @override
  State<StickerPressable> createState() => _StickerPressableState();
}

class _StickerPressableState extends State<StickerPressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (mounted && _pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    return Listener(
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedContainer(
        duration: widget.animate
            ? const Duration(milliseconds: 90)
            : Duration.zero,
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(
          _pressed && widget.animate ? 4 : 0,
          _pressed && widget.animate ? 4 : 0,
          0,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: _pressed && widget.animate
              ? null
              : const [
                  BoxShadow(color: Color(0xFF17121F), offset: Offset(4, 4)),
                ],
        ),
        child: widget.child,
      ),
    );
  }
}

class StickerTicker extends StatefulWidget {
  const StickerTicker({super.key, required this.animate});
  final bool animate;

  @override
  State<StickerTicker> createState() => _StickerTickerState();
}

class _StickerTickerState extends State<StickerTicker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scroll = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 26),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _scroll.repeat();
  }

  @override
  void didUpdateWidget(StickerTicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate != oldWidget.animate) {
      if (widget.animate) {
        _scroll.repeat();
      } else {
        _scroll.stop();
      }
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Spend with intention. Keep it cute.',
    child: ExcludeSemantics(
      child: Transform.rotate(
        angle: -.015,
        child: Container(
          height: 38,
          decoration: BoxDecoration(
            color: const Color(0xFF17121F),
            border: Border.all(color: const Color(0xFF17121F), width: 2),
            borderRadius: BorderRadius.circular(30),
            boxShadow: const [
              BoxShadow(color: Color(0xFF17121F), offset: Offset(3, 3)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: LayoutBuilder(
              builder: (context, box) {
                const words = '✦ spend with intention  ✦ keep it cute  ';
                final text = Center(
                  child: Text(
                    words,
                    maxLines: 1,
                    style: const TextStyle(
                      color: Color(0xFFFFE14D),
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                );
                return AnimatedBuilder(
                  animation: _scroll,
                  builder: (context, _) {
                    final dx = widget.animate
                        ? -box.maxWidth * _scroll.value
                        : 0.0;
                    return Stack(
                      children: [
                        Positioned(
                          left: dx,
                          top: 0,
                          bottom: 0,
                          width: box.maxWidth,
                          child: text,
                        ),
                        if (widget.animate)
                          Positioned(
                            left: dx + box.maxWidth,
                            top: 0,
                            bottom: 0,
                            width: box.maxWidth,
                            child: text,
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}
