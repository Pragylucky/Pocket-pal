import 'package:material_ui/material_ui.dart';

import '../data/ledger_database.dart';
import '../data/money.dart';
import 'palette.dart';

class StickerCategoryMeters extends StatelessWidget {
  const StickerCategoryMeters({
    required this.spent,
    required this.limits,
    required this.animate,
    required this.onOpen,
    super.key,
  });

  final Map<String, int> spent;
  final Map<String, int> limits;
  final bool animate;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final planned = limits.keys.toList()
      ..sort((a, b) {
        final aRatio = (spent[a] ?? 0) / limits[a]!;
        final bRatio = (spent[b] ?? 0) / limits[b]!;
        return bRatio.compareTo(aRatio);
      });
    final visible = planned.take(4);
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 14, 15, 13),
      decoration: themedCardDecoration(surface, themedRadius(22)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              const Text(
                'where it went',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
              TextButton(onPressed: onOpen, child: const Text('set limits')),
            ],
          ),
          if (planned.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 5),
              child: Text(
                'Give a category a monthly limit to see its progress here.',
                style: TextStyle(color: muted, fontSize: 13),
              ),
            )
          else
            for (final id in visible) ...[
              const SizedBox(height: 10),
              InkWell(
                onTap: onOpen,
                borderRadius: BorderRadius.circular(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      categories[id] ?? id,
                      style: TextStyle(color: ink, fontWeight: FontWeight.w900),
                    ),
                    Text(
                      '${formatPaise(spent[id] ?? 0)} / ${formatPaise(limits[id]!)}',
                      style: TextStyle(
                        color: muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final ratio = ((spent[id] ?? 0) / limits[id]!).clamp(
                          0.0,
                          1.0,
                        );
                        final over = (spent[id] ?? 0) > limits[id]!;
                        return Container(
                          height: 16,
                          decoration: BoxDecoration(
                            color: lavender,
                            border: Border.all(color: ink, width: 2),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(end: ratio),
                              duration: animate
                                  ? const Duration(milliseconds: 560)
                                  : Duration.zero,
                              curve: Curves.easeOutCubic,
                              builder: (_, value, _) => Container(
                                width: (constraints.maxWidth - 4) * value,
                                decoration: BoxDecoration(
                                  color: over
                                      ? const Color(0xFFFF8A8A)
                                      : const Color(0xFF5BE8B0),
                                  borderRadius: BorderRadius.circular(30),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    if ((spent[id] ?? 0) > limits[id]!)
                      Text(
                        '${formatPaise((spent[id] ?? 0) - limits[id]!)} over limit',
                        style: const TextStyle(
                          color: Color(0xFFC43D5B),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          if (planned.length > 4)
            Padding(
              padding: const EdgeInsets.only(top: 9),
              child: TextButton(
                onPressed: onOpen,
                child: Text('Show all ${planned.length} category limits'),
              ),
            ),
        ],
      ),
    );
  }
}
