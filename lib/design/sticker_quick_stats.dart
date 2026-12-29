import 'package:material_ui/material_ui.dart';

import '../data/ledger_database.dart';
import '../data/money.dart';
import 'palette.dart';
import 'sticker_budget_jar.dart';

class StickerQuickStats extends StatelessWidget {
  const StickerQuickStats({
    required this.lastSevenDays,
    required this.byCategory,
    required this.animate,
    required this.onOpenInsights,
    super.key,
  });

  final List<int> lastSevenDays;
  final Map<String, int> byCategory;
  final bool animate;
  final VoidCallback onOpenInsights;

  @override
  Widget build(BuildContext context) {
    assert(lastSevenDays.length == 7);
    final noSpendDays = lastSevenDays.where((amount) => amount == 0).length;
    final ranked = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top = ranked.isEmpty ? null : ranked.first;
    final items = [
      (
        'today',
        formatPaise(lastSevenDays.last),
        const Color(0xFFFFE14D),
        '${formatPaise(lastSevenDays.last)} spent today',
        () =>
            _message(context, '${formatPaise(lastSevenDays.last)} spent today'),
      ),
      (
        'no-spend days',
        '$noSpendDays / 7',
        const Color(0xFF5BE8B0),
        '$noSpendDays no-spend days in the last seven days',
        () => _message(
          context,
          '$noSpendDays no-spend days in the last seven days',
        ),
      ),
      (
        'top category',
        top == null ? '—' : categories[top.key] ?? top.key,
        const Color(0xFFFF8AC4),
        top == null
            ? 'No spending this month'
            : '${categories[top.key] ?? top.key} is your top category this month',
        onOpenInsights,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked =
            constraints.maxWidth < 355 ||
            MediaQuery.textScalerOf(context).scale(14) > 18;
        final tileHeight = stacked
            ? (MediaQuery.textScalerOf(context).scale(14) > 18 ? 126.0 : 92.0)
            : 96.0;
        final tiles = [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 0, 7, 6),
                child: StickerPressable(
                  enabled: true,
                  animate: animate,
                  child: Semantics(
                    button: true,
                    label: items[i].$4,
                    child: InkWell(
                      onTap: items[i].$5,
                      borderRadius: BorderRadius.circular(15),
                      child: Container(
                        height: tileHeight,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: items[i].$3,
                          border: Border.all(color: ink, width: 2.5),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              items[i].$1,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: ink,
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const Spacer(),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                items[i].$2,
                                maxLines: 1,
                                style: TextStyle(
                                  color: ink,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ];
        if (!stacked) return Row(children: tiles);
        return Column(
          children: [
            for (var i = 0; i < tiles.length; i++)
              SizedBox(
                height: tileHeight + 5,
                child: Row(children: [tiles[i]]),
              ),
          ],
        );
      },
    );
  }

  void _message(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
