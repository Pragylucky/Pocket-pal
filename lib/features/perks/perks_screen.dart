import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/ledger_database.dart';
import '../../design/palette.dart';

class PerksScreen extends StatefulWidget {
  const PerksScreen({this.initialCategory, super.key});
  final String? initialCategory;
  @override
  State<PerksScreen> createState() => _PerksScreenState();
}

class _PerksScreenState extends State<PerksScreen> {
  List<StudentDealRecord> _deals = const [];
  String _vertical = 'All';
  String? _category;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
    _load();
  }

  Future<void> _load() async {
    try {
      final deals = await LedgerDatabase.instance.studentDeals();
      if (!mounted) return;
      setState(() {
        _deals = deals;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load the local catalog.';
      });
    }
  }

  Future<void> _open(StudentDealRecord deal) async {
    try {
      final launched = await launchUrl(
        Uri.parse(deal.sourceUrl),
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) _message('Could not open the source page.');
    } catch (_) {
      if (mounted) _message('Could not open the source page.');
    }
  }

  void _message(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final visible = _deals
        .where(
          (deal) =>
              (_vertical == 'All' || deal.vertical == _vertical) &&
              (_category == null || deal.categoryId == _category),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Student perks')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 35),
            children: [
              Text(
                'SPEND SMARTER',
                style: TextStyle(
                  color: violet,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.6,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Perks worth checking.',
                style: TextStyle(
                  color: ink,
                  fontSize: 31,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'A discount is useful only when you already need the thing.',
                style: TextStyle(color: muted, fontSize: 13),
              ),
              const SizedBox(height: 18),
              if (_category != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: InputChip(
                    label: Text(categories[_category] ?? _category!),
                    onDeleted: () => setState(() => _category = null),
                    deleteButtonTooltipMessage: 'Show all spending categories',
                  ),
                ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final vertical in [
                      'All',
                      'Food',
                      'Travel',
                      'Fashion',
                      'Tech',
                      'Subscriptions',
                    ]) ...[
                      ChoiceChip(
                        label: Text(vertical),
                        selected: _vertical == vertical,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _vertical = vertical;
                            _category = null;
                          });
                        },
                      ),
                      const SizedBox(width: 7),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (_loading)
                const Center(child: CircularProgressIndicator())
              else if (_error != null)
                Text(_error!, style: const TextStyle(color: Colors.red))
              else ...[
                if (visible.isEmpty)
                  Text(
                    'No curated offers for this selection yet.',
                    style: TextStyle(color: muted),
                  ),
                for (final deal in visible)
                  _DealCard(deal: deal, onTap: () => _open(deal)),
              ],
              const SizedBox(height: 16),
              Text(
                'Pocket Pal does not receive a commission from these links. Offers and eligibility can change; confirm details on the source page before spending.',
                style: TextStyle(color: muted, fontSize: 12, height: 1.45),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DealCard extends StatelessWidget {
  const _DealCard({required this.deal, required this.onTap});
  final StudentDealRecord deal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final daysOld = DateTime.now().difference(deal.checkedAt).inDays;
    final stale = daysOld > 90;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: surface,
        borderRadius: BorderRadius.circular(themedRadius(21)),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(themedRadius(21)),
          child: Padding(
            padding: EdgeInsets.all(themedSpacing(17)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      deal.vertical.toUpperCase(),
                      style: TextStyle(
                        color: violet,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.open_in_new_rounded, color: violet, size: 17),
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                  deal.title,
                  style: TextStyle(
                    color: ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  deal.summary,
                  style: TextStyle(color: muted, fontSize: 13, height: 1.35),
                ),
                const SizedBox(height: 10),
                Text(
                  '${deal.verification} · ${stale ? 'Recheck on site' : 'Checked ${deal.checkedAt.day}/${deal.checkedAt.month}/${deal.checkedAt.year}'}',
                  style: TextStyle(
                    color: violet,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
