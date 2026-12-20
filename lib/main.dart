import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data/ledger_database.dart';
import 'data/money.dart';

const ink = Color(0xFF30263E);
const violet = Color(0xFF7051B5);
const lavender = Color(0xFFEDE4FA);
const paper = Color(0xFFFAF6F2);
const muted = Color(0xFF766D7C);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PocketPalApp());
}

class PocketPalApp extends StatelessWidget {
  const PocketPalApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Pocket Pal',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: paper,
      colorScheme: ColorScheme.fromSeed(seedColor: violet, surface: paper),
    ),
    home: const TodayScreen(),
  );
}

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});
  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  List<ExpenseRecord> _expenses = const [];
  int _monthSpent = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final expenses = await LedgerDatabase.instance.expenses(limit: 30);
      final spent = await LedgerDatabase.instance.monthSpent(DateTime.now());
      if (!mounted) return;
      setState(() {
        _expenses = expenses;
        _monthSpent = spent;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not open local data. Pull down to retry.';
      });
    }
  }

  Future<void> _add() async {
    final id = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFFFCFA),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const AddExpenseSheet(),
    );
    if (!mounted || id == null) return;
    await _refresh();
    if (!mounted) return;
    HapticFeedback.lightImpact();
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFFFFFCFA),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => ReflectionSheet(transactionId: id),
    );
    await _refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 110),
          children: [
            const Row(children: [
              Text('✦', style: TextStyle(fontSize: 27, color: violet)),
              SizedBox(width: 7),
              Text('pocket pal', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -1.2)),
              Spacer(),
              Text('OFFLINE & YOURS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: violet, letterSpacing: 1)),
            ]),
            const SizedBox(height: 39),
            const Text('YOUR MONEY, YOUR MOOD', style: TextStyle(color: violet, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 2)),
            const SizedBox(height: 8),
            const Text('Make room for\nwhat matters.', style: TextStyle(color: ink, fontSize: 43, height: 1.02, letterSpacing: -2.4, fontWeight: FontWeight.w900)),
            const SizedBox(height: 28),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(30)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('SPENT THIS MONTH', style: TextStyle(color: Color(0xFFD6C6EC), fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.7)),
                const SizedBox(height: 13),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  child: Text(_loading ? '…' : formatPaise(_monthSpent), key: ValueKey(_monthSpent), style: const TextStyle(color: Colors.white, fontSize: 42, letterSpacing: -2, fontWeight: FontWeight.w900)),
                ),
                const SizedBox(height: 6),
                const Text('A clear view, without the guilt trip.', style: TextStyle(color: Color(0xFFE2D8EE), fontSize: 14)),
              ]),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(color: lavender, borderRadius: BorderRadius.circular(23)),
              child: const Row(children: [
                Text('◕ ᴗ ◕', style: TextStyle(color: violet, fontSize: 22, fontWeight: FontWeight.w900)),
                SizedBox(width: 15),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Pip is studying 📚', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                  Text('“Shhh… one tiny deadline!”', style: TextStyle(color: muted, fontSize: 13)),
                ])),
              ]),
            ),
            const SizedBox(height: 33),
            Row(children: [
              const Expanded(child: Text('Recent spending', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900, letterSpacing: -.7))),
              Text('${_expenses.length} entries', style: const TextStyle(color: muted, fontSize: 13)),
            ]),
            const SizedBox(height: 14),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red))
            else if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_expenses.isEmpty)
              Container(
                padding: const EdgeInsets.all(27),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(25)),
                child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('A fresh start ✨', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
                  SizedBox(height: 6),
                  Text('Log your first expense. No account or bank connection needed.', style: TextStyle(color: muted)),
                ]),
              )
            else
              ..._expenses.map((expense) => _ExpenseTile(expense: expense)),
          ],
        ),
      ),
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _add,
      backgroundColor: violet,
      foregroundColor: Colors.white,
      icon: const Icon(Icons.add_rounded),
      label: const Text('Add expense', style: TextStyle(fontWeight: FontWeight.w900)),
    ),
  );
}

class _ExpenseTile extends StatelessWidget {
  const _ExpenseTile({required this.expense});
  final ExpenseRecord expense;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(21)),
      child: Row(children: [
        Container(
          width: 46, height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: lavender, borderRadius: BorderRadius.circular(15)),
          child: Text(const {'food':'☕','travel':'🚌','study':'📚','shopping':'🛍','bills':'🧾','other':'✦'}[expense.categoryId] ?? '✦', style: const TextStyle(fontSize: 22)),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(expense.note?.isNotEmpty == true ? expense.note! : categories[expense.categoryId] ?? 'Expense', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 3),
          Text('${categories[expense.categoryId]} · ${expense.method}', style: const TextStyle(color: muted, fontSize: 12)),
        ])),
        Text('-${formatPaise(expense.amountPaise)}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
      ]),
    ),
  );
}

class AddExpenseSheet extends StatefulWidget {
  const AddExpenseSheet({super.key});
  @override
  State<AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<AddExpenseSheet> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  String _category = 'food';
  String _method = 'UPI';
  bool _saving = false;
  String? _error;

  @override
  void dispose() { _amount.dispose(); _note.dispose(); super.dispose(); }

  Future<void> _save() async {
    final paise = parsePaise(_amount.text);
    if (paise == null) { setState(() => _error = 'Enter an amount above ₹0, up to two decimal places.'); return; }
    setState(() { _saving = true; _error = null; });
    try {
      final id = await LedgerDatabase.instance.addExpense(amountPaise: paise, categoryId: _category, method: _method, note: _note.text);
      if (mounted) Navigator.pop(context, id);
    } catch (_) {
      if (mounted) setState(() { _saving = false; _error = 'Could not save locally. Try again.'; });
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(22, 20, 22, MediaQuery.viewInsetsOf(context).bottom + 22),
    child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('NEW EXPENSE', style: TextStyle(color: violet, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 2)),
      const SizedBox(height: 6),
      const Text('What went out?', style: TextStyle(fontSize: 31, fontWeight: FontWeight.w900, letterSpacing: -1.3)),
      const SizedBox(height: 12),
      TextField(
        controller: _amount, autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
        textInputAction: TextInputAction.done, onSubmitted: (_) => _save(),
        style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900),
        decoration: InputDecoration(prefixText: '₹ ', hintText: '0', filled: true, fillColor: lavender, border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none)),
      ),
      const SizedBox(height: 17),
      const Text('Category', style: TextStyle(fontWeight: FontWeight.w800)),
      Wrap(spacing: 6, children: categories.entries.map((entry) => ChoiceChip(label: Text(entry.value), selected: _category == entry.key, onSelected: (_) => setState(() => _category = entry.key))).toList()),
      const SizedBox(height: 13),
      const Text('Paid with', style: TextStyle(fontWeight: FontWeight.w800)),
      Wrap(spacing: 6, children: ['UPI','Card','Cash','Other'].map((method) => ChoiceChip(label: Text(method), selected: _method == method, onSelected: (_) => setState(() => _method = method))).toList()),
      TextField(controller: _note, maxLength: 120, decoration: const InputDecoration(labelText: 'Note (optional)', hintText: 'e.g. Chai after class')),
      if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 9), child: Text(_error!, style: const TextStyle(color: Colors.red))),
      SizedBox(width: double.infinity, child: FilledButton(
        onPressed: _saving ? null : _save,
        style: FilledButton.styleFrom(backgroundColor: violet, padding: const EdgeInsets.symmetric(vertical: 16)),
        child: Text(_saving ? 'Saving…' : 'Save expense', style: const TextStyle(fontWeight: FontWeight.w900)),
      )),
    ])),
  );
}

class ReflectionSheet extends StatefulWidget {
  const ReflectionSheet({required this.transactionId, super.key});
  final String transactionId;
  @override
  State<ReflectionSheet> createState() => _ReflectionSheetState();
}

class _ReflectionSheetState extends State<ReflectionSheet> {
  bool _saving = false;
  Future<void> _rate(String rating) async {
    setState(() => _saving = true);
    try {
      await LedgerDatabase.instance.rateExpense(widget.transactionId, rating);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) { setState(() => _saving = false); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Rating not saved. Try again.'))); }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(22, 24, 22, 29),
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Saved ✨', style: TextStyle(color: violet, fontWeight: FontWeight.w900)),
      const SizedBox(height: 6),
      const Text('How did that feel?', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: -1)),
      const Text('Optional. No judgement.', style: TextStyle(color: muted)),
      const SizedBox(height: 17),
      for (final (label, value, icon) in [('Worth it','worth','♡'),('Neutral','neutral','•'),('Regret / impulse','regret','↺')])
        Padding(padding: const EdgeInsets.only(bottom: 8), child: SizedBox(width: double.infinity, child: OutlinedButton(
          onPressed: _saving ? null : () => _rate(value),
          style: OutlinedButton.styleFrom(alignment: Alignment.centerLeft, padding: const EdgeInsets.all(16), side: const BorderSide(color: Color(0xFFE3D8E8))),
          child: Text('$icon  $label', style: const TextStyle(color: ink, fontWeight: FontWeight.w800)),
        ))),
      Align(alignment: Alignment.center, child: TextButton(onPressed: _saving ? null : () => Navigator.pop(context), child: const Text('Skip for now'))),
    ]),
  );
}
