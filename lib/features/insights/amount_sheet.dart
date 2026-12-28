import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/ledger_database.dart';
import '../../data/money.dart';
import '../../design/palette.dart';
import '../../design/sticker_amount_pad.dart';
import '../../design/theme_spec.dart';

class IncomeSheet extends StatelessWidget {
  const IncomeSheet({this.entry, super.key});
  final ActivityEntry? entry;
  @override
  Widget build(BuildContext context) => _AmountSheet(
    kind: _AmountKind.income,
    income: entry,
    currentPaise: entry?.amount,
  );
}

class BudgetSheet extends StatelessWidget {
  const BudgetSheet({this.currentPaise, this.month, super.key});
  final int? currentPaise;
  final DateTime? month;
  @override
  Widget build(BuildContext context) => _AmountSheet(
    kind: _AmountKind.budget,
    currentPaise: currentPaise,
    month: month ?? DateTime.now(),
  );
}

enum _AmountKind { income, budget }

class _AmountSheet extends StatefulWidget {
  const _AmountSheet({
    required this.kind,
    this.currentPaise,
    this.income,
    this.month,
  });
  final ActivityEntry? income;
  final _AmountKind kind;
  final int? currentPaise;
  final DateTime? month;
  @override
  State<_AmountSheet> createState() => _AmountSheetState();
}

class _AmountSheetState extends State<_AmountSheet> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  DateTime _date = DateTime.now();
  String _method = 'UPI';
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.income case final entry?) {
      _note.text = entry.note ?? '';
      _method = entry.method;
      _date = entry.date;
    }
    if (widget.currentPaise case final paise?) {
      final rupees = paise ~/ 100;
      final remainder = paise % 100;
      _amount.text = remainder == 0
          ? rupees.toString()
          : '$rupees.${remainder.toString().padLeft(2, '0')}';
    }
  }

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(today) ? today : _date,
      firstDate: DateTime(1900),
      lastDate: today,
    );
    if (picked != null && mounted) {
      setState(
        () => _date = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _date.hour,
          _date.minute,
          _date.second,
        ),
      );
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final paise = parsePaise(_amount.text);
    if (paise == null) {
      setState(() => _error = 'Enter a positive amount in rupees.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (widget.kind == _AmountKind.budget) {
        await LedgerDatabase.instance.setMonthlyBudget(widget.month!, paise);
      } else if (widget.income case final entry?) {
        await LedgerDatabase.instance.updateIncome(
          entry.id,
          paise,
          _method,
          _note.text,
          occurredAt: _date,
        );
      } else {
        await LedgerDatabase.instance.addIncome(
          amountPaise: paise,
          method: _method,
          note: _note.text,
          occurredAt: _date,
        );
      }
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save locally. Try again.';
        });
      }
    }
  }

  Future<void> _clearBudget() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await LedgerDatabase.instance.clearMonthlyBudget(widget.month!);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not remove the budget.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBudget = widget.kind == _AmountKind.budget;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        22,
        20,
        22,
        MediaQuery.viewInsetsOf(context).bottom + 22,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isBudget
                  ? MaterialLocalizations.of(context)
                        .formatMonthYear(widget.month!)
                        .toUpperCase()
                  : 'MONEY IN',
              style: TextStyle(
                color: violet,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isBudget
                  ? 'Set your budget'
                  : widget.income == null
                  ? 'What came in?'
                  : 'Edit income',
              style: const TextStyle(
                fontSize: 31,
                fontWeight: FontWeight.w900,
                letterSpacing: -1.3,
              ),
            ),
            const SizedBox(height: 12),
            if (stickerStyle)
              StickerAmountPad(
                controller: _amount,
                enabled: !_saving,
                animate:
                    !MediaQuery.disableAnimationsOf(context) &&
                    PocketThemeStore.instance.active.value.motionScale > 0,
              )
            else
              TextField(
                controller: _amount,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
                ],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _save(),
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                ),
                decoration: InputDecoration(
                  prefixText: '₹ ',
                  hintText: '0',
                  filled: true,
                  fillColor: lavender,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(themedRadius(20)),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            if (!isBudget) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today_outlined, size: 17),
                label: Text(
                  DateUtils.isSameDay(_date, DateTime.now())
                      ? 'Today'
                      : MaterialLocalizations.of(context)
                            .formatMediumDate(_date),
                ),
              ),
              const SizedBox(height: 17),
              const Text(
                'Received through',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              Wrap(
                spacing: 6,
                children: ['UPI', 'Card', 'Cash', 'Other']
                    .map(
                      (method) => ChoiceChip(
                        label: Text(method),
                        selected: _method == method,
                        onSelected: (_) => setState(() => _method = method),
                      ),
                    )
                    .toList(),
              ),
              TextField(
                controller: _note,
                maxLength: 120,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  hintText: 'e.g. Monthly allowance',
                ),
              ),
            ],
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  backgroundColor: violet,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: Text(
                  _saving
                      ? 'Saving…'
                      : isBudget
                      ? 'Save budget'
                      : 'Save income',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
            if (isBudget && widget.currentPaise != null)
              Center(
                child: TextButton(
                  onPressed: _saving ? null : _clearBudget,
                  child: const Text('Remove monthly budget'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
