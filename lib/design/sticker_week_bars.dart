import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/money.dart';
import 'palette.dart';

/// A quiet, ledger-backed motion moment for the Sticker Zine home screen.
class StickerWeekBars extends StatelessWidget {
  const StickerWeekBars({
    required this.today,
    required this.spending,
    required this.animate,
    super.key,
  });

  final DateTime today;
  final List<int> spending;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    assert(spending.length == 7);
    final total = spending.fold<int>(0, (sum, amount) => sum + amount);
    final peak = spending.fold<int>(1, math.max);
    final colors = [
      const Color(0xFFFF8AC4),
      const Color(0xFF5BE8B0),
      const Color(0xFFFFD84D),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 14, 15, 12),
      decoration: themedCardDecoration(surface, themedRadius(22)),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'last 7 days',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
              ),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${formatPaise(total)} total',
                    style: TextStyle(color: ink, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 111,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final day = DateTime(
                          today.year,
                          today.month,
                          today.day - 6 + i,
                        );
                        final amount = spending[i];
                        final label = MaterialLocalizations.of(context)
                            .formatMediumDate(day);
                        return Semantics(
                          button: true,
                          label: '$label, ${formatPaise(amount)} spent',
                          child: InkWell(
                            onTap: () => ScaffoldMessenger.of(context)
                                .showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '$label · ${formatPaise(amount)} spent',
                                    ),
                                  ),
                                ),
                            borderRadius: BorderRadius.circular(8),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: TweenAnimationBuilder<double>(
                                      tween: Tween(
                                        end: amount == 0 ? .05 : amount / peak,
                                      ),
                                      duration: animate
                                          ? Duration(milliseconds: 400 + i * 55)
                                          : Duration.zero,
                                      curve: Curves.easeOutBack,
                                      builder: (_, progress, _) => Container(
                                        width: 22,
                                        height: 77 * progress.clamp(0.0, 1.0),
                                        decoration: BoxDecoration(
                                          color: colors[i % colors.length],
                                          border: Border.all(
                                            color: ink,
                                            width: 2,
                                          ),
                                          borderRadius:
                                              const BorderRadius.vertical(
                                                top: Radius.circular(6),
                                              ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  [
                                    'M',
                                    'T',
                                    'W',
                                    'T',
                                    'F',
                                    'S',
                                    'S',
                                  ][day.weekday - 1],
                                  style: TextStyle(
                                    color: muted,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
