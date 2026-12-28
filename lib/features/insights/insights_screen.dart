import 'package:material_ui/material_ui.dart';

import '../../data/ledger_database.dart';
import '../../data/money.dart';
import '../../design/palette.dart';
import '../perks/perks_screen.dart';
import 'amount_sheet.dart';
import 'category_limits_screen.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});
  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  InsightsSnapshot? _snapshot;
  int _income = 0;
  int? _budget;
  Map<String, int> _categoryLimits = const {};
  int _previousSpent = 0;
  Set<String> _dealCategories = const {};
  List<RegretPattern> _repeatReasons = const [];
  int _request = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final request = ++_request;
    final month = _month;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final db = LedgerDatabase.instance;
      final snapshot = await db.insightsForMonth(month);
      final income = await db.monthIncome(month);
      final budget = await db.monthlyBudget(month);
      final categoryLimits = await db.categoryBudgets(month);
      final previousSpent = await db.monthSpent(
        DateTime(month.year, month.month - 1),
      );
      final deals = await db.studentDeals();
      final repeatReasons = await db.regretPatterns(month);
      if (mounted && request == _request) {
        setState(() {
          _snapshot = snapshot;
          _income = income;
          _budget = budget;
          _categoryLimits = categoryLimits;
          _previousSpent = previousSpent;
          _dealCategories = deals.map((deal) => deal.categoryId).toSet();
          _repeatReasons = repeatReasons;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted && request == _request) {
        setState(() {
          _error = 'Could not calculate local insights.';
          _loading = false;
        });
      }
    }
  }

  void _changeMonth(int offset) {
    final next = DateTime(_month.year, _month.month + offset);
    final now = DateTime.now();
    if (next.isBefore(DateTime(1900)) ||
        next.isAfter(DateTime(now.year, now.month))) {
      return;
    }
    setState(() => _month = next);
    _load();
  }

  Future<void> _editBudget() async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: surface,
      builder: (_) => BudgetSheet(month: _month, currentPaise: _budget),
    );
    if (mounted && saved == true) await _load();
  }

  String get _monthLabel {
    const names = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${names[_month.month - 1]} ${_month.year}';
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _snapshot;
    final categoriesSorted = snapshot?.spentByCategory.entries.toList() ?? [];
    categoriesSorted.sort((a, b) => b.value.compareTo(a.value));
    final maxCategory = categoriesSorted.isEmpty
        ? 1
        : categoriesSorted.first.value.clamp(1, 1 << 60);
    final isCurrentMonth =
        _month.year == DateTime.now().year &&
        _month.month == DateTime.now().month;
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 17, 22, 55),
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_rounded),
                    tooltip: 'Back',
                  ),
                  const SizedBox(width: 4),
                  const Expanded(
                    child: Text(
                      'pocket pal',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 29),
              Text(
                'A CLEARER PICTURE',
                style: TextStyle(
                  color: violet,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                'Notice your\npatterns.',
                style: TextStyle(
                  color: ink,
                  fontSize: 42,
                  height: 1.02,
                  letterSpacing: -2,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  IconButton(
                    onPressed: _month.isAfter(DateTime(1900))
                        ? () => _changeMonth(-1)
                        : null,
                    icon: const Icon(Icons.chevron_left_rounded),
                    tooltip: 'Previous month',
                  ),
                  Expanded(
                    child: Text(
                      _monthLabel,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: isCurrentMonth ? null : () => _changeMonth(1),
                    icon: const Icon(Icons.chevron_right_rounded),
                    tooltip: 'Next month',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_error != null)
                Text(_error!, style: const TextStyle(color: Colors.red))
              else if (_loading)
                const Center(child: CircularProgressIndicator())
              else if (snapshot != null) ...[
                _monthlySummary(snapshot, isCurrentMonth),
                const SizedBox(height: 16),
                Container(
                  padding: EdgeInsets.all(themedSpacing(23)),
                  decoration: BoxDecoration(
                    color: heroCard,
                    borderRadius: BorderRadius.circular(themedRadius(28)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'REFLECTION CHECK-IN',
                        style: TextStyle(
                          color: Color(0xFFD6C6EC),
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.4,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${snapshot.ratedEntries} of ${snapshot.expenseEntries}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 31,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'purchases rated this month',
                        style: TextStyle(color: Color(0xFFE1D7ED)),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Unrated purchases are never counted as regret.',
                        style: TextStyle(
                          color: Color(0xFFCDBEDC),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 23),
                const Text(
                  'Where it went',
                  style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () async {
                      await Navigator.push<void>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CategoryLimitsScreen(month: _month),
                        ),
                      );
                      if (mounted) await _load();
                    },
                    icon: const Icon(Icons.tune_rounded, size: 18),
                    label: const Text('Set category limits'),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: EdgeInsets.all(themedSpacing(20)),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(themedRadius(24)),
                  ),
                  child: categoriesSorted.isEmpty
                      ? Text(
                          'No spending here yet.',
                          style: TextStyle(color: muted),
                        )
                      : Column(
                          children: [
                            for (final entry in categoriesSorted)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: Column(
                                  children: [
                                    _detailRow(
                                      Text(
                                        categories[entry.key] ?? entry.key,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Text(
                                        formatPaise(entry.value),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 7),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(100),
                                      child: LinearProgressIndicator(
                                        value: entry.value / maxCategory,
                                        minHeight: 8,
                                        color: violet,
                                        backgroundColor: lavender,
                                      ),
                                    ),
                                    if (_categoryLimits[entry.key]
                                        case final limit?)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 7),
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            entry.value > limit
                                                ? '${formatPaise(entry.value - limit)} over ${formatPaise(limit)} limit'
                                                : '${formatPaise(limit - entry.value)} left of ${formatPaise(limit)} limit',
                                            style: TextStyle(
                                              color: entry.value > limit
                                                  ? const Color(0xFFD95074)
                                                  : muted,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                    if (_dealCategories.contains(entry.key))
                                      Align(
                                        alignment: Alignment.centerLeft,
                                        child: TextButton.icon(
                                          onPressed: () => Navigator.push<void>(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => PerksScreen(
                                                initialCategory: entry.key,
                                              ),
                                            ),
                                          ),
                                          icon: const Icon(
                                            Icons.local_offer_outlined,
                                            size: 16,
                                          ),
                                          label: const Text(
                                            'Browse student offers',
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: 23),
                const Text(
                  'How it felt',
                  style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: EdgeInsets.all(themedSpacing(20)),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(themedRadius(24)),
                  ),
                  child: snapshot.ratedEntries == 0
                      ? Text(
                          'Rate a purchase to see this view.',
                          style: TextStyle(color: muted),
                        )
                      : Column(
                          children: [
                            _ratingRow(
                              'Worth it',
                              snapshot.ratings['worth'] ?? 0,
                              snapshot.spentByRating['worth'] ?? 0,
                              const Color(0xFF4C9D82),
                            ),
                            _ratingRow(
                              'Neutral',
                              snapshot.ratings['neutral'] ?? 0,
                              snapshot.spentByRating['neutral'] ?? 0,
                              const Color(0xFF9B8BB3),
                            ),
                            _ratingRow(
                              'Regret / impulse',
                              snapshot.ratings['regret'] ?? 0,
                              snapshot.spentByRating['regret'] ?? 0,
                              const Color(0xFFE39C84),
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 23),
                const Text(
                  'Repeat regret triggers',
                  style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                Text(
                  'Patterns from this month and the previous two. At least two rated regrets must share a reason.',
                  style: TextStyle(color: muted, fontSize: 13),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: EdgeInsets.all(themedSpacing(20)),
                  decoration: BoxDecoration(
                    color: lavender,
                    borderRadius: BorderRadius.circular(themedRadius(24)),
                  ),
                  child: _repeatReasons.isEmpty
                      ? Text(
                          'No repeat trigger yet. One purchase is not a pattern.',
                          style: TextStyle(color: ink),
                        )
                      : Column(
                          children: [
                            for (final entry in _repeatReasons)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _detailRow(
                                  Text(
                                    _reasonLabel(entry.reason),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        formatPaise(entry.amountPaise),
                                        style: TextStyle(
                                          color: violet,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      Text(
                                        '${entry.count} rated regrets',
                                        style: TextStyle(
                                          color: ink,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _monthlySummary(InsightsSnapshot snapshot, bool isCurrentMonth) {
    final spent = snapshot.totalSpent;
    final budget = _budget;
    final difference = spent - _previousSpent;
    return Container(
      padding: EdgeInsets.all(themedSpacing(20)),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(themedRadius(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Spent this month',
            style: TextStyle(color: muted, fontWeight: FontWeight.w800),
          ),
          Text(
            formatPaise(spent),
            style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          _summaryRow('Money in', _income),
          _summaryRow('Income minus spending', _income - spent),
          if (budget != null) ...[
            _summaryRow('Monthly budget', budget),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: LinearProgressIndicator(
                value: (spent / budget).clamp(0.0, 1.0),
                minHeight: 8,
                color: violet,
                backgroundColor: lavender,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${formatPaise((budget - spent).abs())} ${spent > budget ? 'over budget' : 'left in budget'}',
              style: TextStyle(color: muted),
            ),
          ],
          TextButton.icon(
            onPressed: _editBudget,
            icon: const Icon(Icons.tune_rounded, size: 17),
            label: Text(
              budget == null
                  ? 'Set budget for this month'
                  : 'Edit this month’s budget',
            ),
          ),
          const SizedBox(height: 12),
          if (isCurrentMonth)
            _summaryRow('Last month (full month)', _previousSpent)
          else
            Text(
              difference == 0
                  ? 'Same spending as the previous month.'
                  : '${formatPaise(difference.abs())} ${difference > 0 ? 'more' : 'less'} than the previous month.',
              style: TextStyle(color: muted),
            ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, int amount) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: _detailRow(
      Text(label, style: TextStyle(color: muted)),
      Text(
        formatPaise(amount),
        style: const TextStyle(fontWeight: FontWeight.w900),
      ),
    ),
  );

  Widget _ratingRow(String label, int count, int amount, Color color) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: _detailRow(
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatPaise(amount),
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
              Text(
                '$count ${count == 1 ? 'purchase' : 'purchases'}',
                style: TextStyle(color: muted, fontSize: 12),
              ),
            ],
          ),
        ),
      );

  Widget _detailRow(Widget label, Widget detail) {
    if (MediaQuery.sizeOf(context).width < 370 ||
        MediaQuery.textScalerOf(context).scale(14) > 17) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [label, const SizedBox(height: 4), detail],
      );
    }
    return Row(
      children: [
        Expanded(child: label),
        const SizedBox(width: 8),
        Flexible(
          child: Align(alignment: Alignment.centerRight, child: detail),
        ),
      ],
    );
  }

  String _reasonLabel(String tag) =>
      const {
        'impulse': 'Impulse',
        'stress': 'Stress',
        'friends': 'Friends',
        'needed': 'Needed it',
        'value': 'Good value',
      }[tag] ??
      tag;
}
