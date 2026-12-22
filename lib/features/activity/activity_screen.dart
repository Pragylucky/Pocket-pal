part of '../../main.dart';

class _ActivityScreen extends StatefulWidget {
  const _ActivityScreen();
  @override
  State<_ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<_ActivityScreen> {
  final _entries = <ActivityEntry>[];
  String _filter = 'all';
  String _search = '';
  DateTime? _month;
  int _request = 0;
  Timer? _timer;
  bool _more = false;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool append = false}) async {
    if (!mounted) return;
    _timer?.cancel();
    final request = ++_request;
    setState(() {
      _loading = true;
      _failed = false;
      if (!append) _entries.clear();
    });
    try {
      final rows = await LedgerDatabase.instance.activity(
        filter: _filter,
        search: _search,
        month: _month,
        offset: _entries.length,
        limit: 51,
      );
      if (!mounted || request != _request) return;
      setState(() {
        _entries.addAll(rows.take(50));
        _more = rows.length > 50;
        _loading = false;
      });
    } catch (_) {
      if (mounted && request == _request) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  Future<void> _pickMonth() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _month ?? now,
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: 'Choose any day in the month',
    );
    if (!mounted || picked == null) return;
    _month = DateTime(picked.year, picked.month);
    await _load();
  }

  Future<void> _change(ActivityEntry entry, String action) async {
    final expense = entry.expense;
    if (action == 'delete' || action == 'restore') {
      final delete = action == 'delete';
      try {
        final db = LedgerDatabase.instance;
        if (expense == null) {
          await db.setIncomeDeleted(entry.id, delete);
        } else if (delete) {
          await db.deleteExpense(entry.id);
        } else {
          await db.restoreExpense(entry.id);
        }
        if (mounted && delete) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Entry removed'),
              action: SnackBarAction(
                label: 'Undo',
                onPressed: () => _change(entry, 'restore'),
              ),
            ),
          );
        }
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not update this entry.')),
          );
        }
      }
    } else if (action == 'rate' && expense != null) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: surface,
        builder: (_) => ReflectionSheet(
          transactionId: entry.id,
          existingReasonTag: expense.reasonTag,
          isEditing: true,
        ),
      );
    } else if (expense?.splitBillId != null) {
      await Navigator.push<void>(
        context,
        MaterialPageRoute(builder: (_) => const SplitsScreen()),
      );
    } else {
      await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: surface,
        builder: (_) => expense == null
            ? _AmountSheet(
                kind: _AmountKind.income,
                currentPaise: entry.amount,
                income: entry,
              )
            : AddExpenseSheet(existing: expense),
      );
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('All activity')),
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search notes, categories or UPI',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: surface,
                border: OutlineInputBorder(
                  borderSide: BorderSide.none,
                  borderRadius: BorderRadius.circular(themedRadius(18)),
                ),
              ),
              onChanged: (value) {
                _timer?.cancel();
                _request++;
                _search = value;
                _timer = Timer(
                  const Duration(milliseconds: 200),
                  () => _load(),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _pickMonth,
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: Text(
                    _month == null
                        ? 'All months'
                        : MaterialLocalizations.of(context)
                              .formatMonthYear(_month!),
                  ),
                ),
                if (_month != null)
                  IconButton(
                    tooltip: 'Clear month filter',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _month = null;
                      _load();
                    },
                  ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                for (final f in const {
                  'all': 'All',
                  'expense': 'Expenses',
                  'income': 'Income',
                  'split': 'Splits',
                  'regret': 'Regret',
                }.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(f.value),
                      selected: _filter == f.key,
                      onSelected: (_) {
                        _filter = f.key;
                        _load();
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
              itemCount: _entries.length + 1,
              itemBuilder: (context, index) {
                if (index == _entries.length) {
                  if (_loading) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (_failed) {
                    return TextButton(
                      onPressed: () => _load(),
                      child: const Text('Could not load activity. Retry'),
                    );
                  }
                  if (_more) {
                    return TextButton(
                      onPressed: () => _load(append: true),
                      child: const Text('Show older entries'),
                    );
                  }
                  if (_entries.isEmpty) {
                    return const Center(child: Text('No entries here yet.'));
                  }
                  return const SizedBox.shrink();
                }
                final entry = _entries[index];
                final expense = entry.expense;
                final split = expense?.splitBillId != null;
                final label = expense == null
                    ? 'Income'
                    : categories[expense.categoryId] ?? 'Expense';
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (index == 0 ||
                        !DateUtils.isSameDay(
                          entry.date,
                          _entries[index - 1].date,
                        ))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Text(
                          '${MaterialLocalizations.of(context).formatMediumDate(entry.date)} · ${entry.date.year}',
                          style: TextStyle(
                            color: muted,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    Card(
                      elevation: 0,
                      color: surface,
                      margin: const EdgeInsets.only(bottom: 7),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 2, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    entry.note ?? label,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    [
                                      label,
                                      entry.method,
                                      if (split) 'Your share',
                                      if (expense?.rating != null)
                                        switch (expense!.rating) {
                                          'worth' => 'Worth it',
                                          'neutral' => 'Neutral',
                                          _ => 'Regret',
                                        },
                                    ].join(' · '),
                                    style: TextStyle(
                                      color: muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Text(
                                    '${expense == null ? '+' : '−'}${formatPaise(entry.amount)}',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                      color: expense == null ? violet : ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuButton<String>(
                              tooltip: 'Entry options',
                              onSelected: (action) => _change(entry, action),
                              itemBuilder: (_) => [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text(split ? 'Open splits' : 'Edit'),
                                ),
                                if (expense != null)
                                  const PopupMenuItem(
                                    value: 'rate',
                                    child: Text('Rate this purchase'),
                                  ),
                                if (!split)
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Delete'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}
