import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/ledger_database.dart';
import '../../data/money.dart';
import '../../design/palette.dart';
import '../../design/sticker_amount_pad.dart';
import '../../design/theme_spec.dart';

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  List<SavingsGoal> _goals = const [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final goals = await LedgerDatabase.instance.savingsGoals();
      if (mounted) {
        setState(() {
          _goals = goals;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not load goals. Pull down to retry.');
      }
    }
  }

  Future<void> _edit([SavingsGoal? goal, bool progress = false]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: surface,
      builder: (_) => _GoalSheet(goal: goal, progress: progress),
    );
    if (saved == true) await _refresh();
  }

  Future<void> _delete(SavingsGoal goal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Remove goal?'),
        content: Text(
          'Remove “${goal.name}” and its manually tracked progress?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await LedgerDatabase.instance.deleteSavingsGoal(goal.id);
      await _refresh();
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not remove goal. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Savings goals')),
    body: RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
        children: [
          Text(
            'A little at a time',
            style: TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.w900,
              color: ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Track progress you set yourself. Goals do not move money or change your spending totals.',
            style: TextStyle(color: muted),
          ),
          const SizedBox(height: 20),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: Colors.red)),
          if (_goals.isEmpty)
            Container(
              padding: const EdgeInsets.all(22),
              decoration: themedCardDecoration(surface, themedRadius(20)),
              child: const Text(
                'What are you saving for? Give your first goal a name and target.',
              ),
            ),
          for (final goal in _goals)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _GoalCard(
                goal: goal,
                onProgress: () => _edit(goal, true),
                onEdit: () => _edit(goal),
                onDelete: () => _delete(goal),
              ),
            ),
        ],
      ),
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => _edit(),
      icon: const Icon(Icons.add_rounded),
      label: const Text('New goal'),
    ),
  );
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.goal,
    required this.onProgress,
    required this.onEdit,
    required this.onDelete,
  });
  final SavingsGoal goal;
  final VoidCallback onProgress;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final animate =
        !MediaQuery.disableAnimationsOf(context) &&
        PocketThemeStore.instance.active.value.motionScale > 0;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: themedCardDecoration(
        stickerStyle ? const Color(0xFFFFF3BB) : surface,
        themedRadius(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  goal.name,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Goal options',
                onSelected: (choice) {
                  if (choice == 'edit') onEdit();
                  if (choice == 'delete') onDelete();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit goal')),
                  PopupMenuItem(value: 'delete', child: Text('Remove goal')),
                ],
              ),
            ],
          ),
          Text(
            '${formatPaise(goal.savedPaise)} of ${formatPaise(goal.targetPaise)}',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 13),
          TweenAnimationBuilder<double>(
            tween: Tween(end: goal.progress),
            duration: animate
                ? const Duration(milliseconds: 500)
                : Duration.zero,
            curve: Curves.easeOutCubic,
            builder: (_, value, _) => LinearProgressIndicator(
              value: value,
              minHeight: stickerStyle ? 16 : 10,
              borderRadius: BorderRadius.circular(8),
              backgroundColor: ink.withValues(alpha: .14),
              color: goal.progress >= 1 ? const Color(0xFF40B788) : violet,
            ),
          ),
          const SizedBox(height: 11),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                goal.progress >= 1
                    ? 'GOAL REACHED!'
                    : '${(goal.progress * 100).round()}% there',
                style: TextStyle(fontWeight: FontWeight.w900, color: ink),
              ),
              TextButton.icon(
                onPressed: onProgress,
                icon: const Icon(Icons.edit_outlined, size: 17),
                label: const Text('Update saved'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GoalSheet extends StatefulWidget {
  const _GoalSheet({this.goal, required this.progress});
  final SavingsGoal? goal;
  final bool progress;

  @override
  State<_GoalSheet> createState() => _GoalSheetState();
}

class _GoalSheetState extends State<_GoalSheet> {
  final _name = TextEditingController();
  final _amount = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.goal case final goal?) {
      _name.text = goal.name;
      final paise = widget.progress ? goal.savedPaise : goal.targetPaise;
      _amount.text =
          '${paise ~/ 100}${paise % 100 == 0 ? '' : '.${(paise % 100).toString().padLeft(2, '0')}'}';
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final amount = widget.progress && _amount.text.trim() == '0'
        ? 0
        : parsePaise(_amount.text);
    if (amount == null || (!widget.progress && _name.text.trim().isEmpty)) {
      setState(() => _error = 'Enter a name and valid amount in rupees.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (widget.progress) {
        await LedgerDatabase.instance.setSavingsGoalProgress(
          widget.goal!.id,
          amount,
        );
      } else {
        await LedgerDatabase.instance.saveSavingsGoal(
          id: widget.goal?.id,
          name: _name.text,
          targetPaise: amount,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save goal. Check the name and amount.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSticker = stickerStyle;
    final animate =
        !MediaQuery.disableAnimationsOf(context) &&
        PocketThemeStore.instance.active.value.motionScale > 0;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          18,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.progress
                    ? 'Update saved amount'
                    : widget.goal == null
                    ? 'New savings goal'
                    : 'Edit savings goal',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Manual progress only. This does not move money.',
                style: TextStyle(color: muted),
              ),
              if (!widget.progress) ...[
                const SizedBox(height: 18),
                TextField(
                  controller: _name,
                  autofocus: !isSticker,
                  maxLength: 60,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Goal name',
                    hintText: 'e.g. New laptop',
                  ),
                ),
              ],
              const SizedBox(height: 15),
              if (isSticker)
                StickerAmountPad(
                  controller: _amount,
                  enabled: !_saving,
                  animate: animate,
                )
              else
                TextField(
                  controller: _amount,
                  autofocus: widget.progress,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
                  ],
                  decoration: InputDecoration(
                    labelText: widget.progress
                        ? 'Saved amount (₹)'
                        : 'Target (₹)',
                  ),
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Saving…' : 'Save goal'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
