import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/ledger_database.dart';
import '../../data/money.dart';
import '../../design/palette.dart';
import '../../design/sticker_amount_pad.dart';
import '../../design/theme_spec.dart';

class CategoryLimitsScreen extends StatefulWidget {
  const CategoryLimitsScreen({required this.month, super.key});
  final DateTime month;

  @override
  State<CategoryLimitsScreen> createState() => _CategoryLimitsScreenState();
}

class _CategoryLimitsScreenState extends State<CategoryLimitsScreen> {
  Map<String, int> _limits = const {};
  Map<String, int> _spent = const {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final db = LedgerDatabase.instance;
      final limits = await db.categoryBudgets(widget.month);
      final spent = (await db.insightsForMonth(widget.month)).spentByCategory;
      if (!mounted) return;
      setState(() {
        _limits = limits;
        _spent = spent;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Could not load category limits.';
        });
      }
    }
  }

  Future<void> _edit(String categoryId) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: surface,
      builder: (_) => _LimitSheet(
        month: widget.month,
        categoryId: categoryId,
        current: _limits[categoryId],
      ),
    );
    if (changed == true && mounted) await _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Category limits')),
    body: SafeArea(
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 40),
          children: [
            Text(
              MaterialLocalizations.of(context).formatMonthYear(widget.month),
              style: TextStyle(color: violet, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text(
              'Give each category room to breathe.',
              style: TextStyle(
                color: ink,
                fontSize: 28,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              'These limits help you notice a category running high. They do not change your overall monthly budget.',
              style: TextStyle(color: muted),
            ),
            const SizedBox(height: 20),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red))
            else if (_loading)
              const Center(child: CircularProgressIndicator())
            else
              for (final category in categories.entries) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 13, right: 4),
                  child: InkWell(
                    onTap: () => _edit(category.key),
                    borderRadius: BorderRadius.circular(themedRadius(20)),
                    child: Container(
                      padding: const EdgeInsets.all(15),
                      decoration: themedCardDecoration(
                        surface,
                        themedRadius(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  category.value,
                                  style: TextStyle(
                                    color: ink,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 17,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.edit_outlined,
                                color: violet,
                                size: 19,
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            _limits[category.key] != null
                                ? '${formatPaise(_spent[category.key] ?? 0)} of ${formatPaise(_limits[category.key]!)}'
                                : '${formatPaise(_spent[category.key] ?? 0)} spent · tap to set a limit',
                            style: TextStyle(color: muted, fontSize: 13),
                          ),
                          if (_limits[category.key] case final limit?) ...[
                            const SizedBox(height: 9),
                            LinearProgressIndicator(
                              value: ((_spent[category.key] ?? 0) / limit)
                                  .clamp(0.0, 1.0),
                              minHeight: 8,
                              color: (_spent[category.key] ?? 0) > limit
                                  ? const Color(0xFFD95074)
                                  : violet,
                              backgroundColor: lavender,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            if ((_spent[category.key] ?? 0) > limit)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  '${formatPaise((_spent[category.key] ?? 0) - limit)} over this limit',
                                  style: const TextStyle(
                                    color: Color(0xFFD95074),
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
          ],
        ),
      ),
    ),
  );
}

class _LimitSheet extends StatefulWidget {
  const _LimitSheet({
    required this.month,
    required this.categoryId,
    this.current,
  });
  final DateTime month;
  final String categoryId;
  final int? current;

  @override
  State<_LimitSheet> createState() => _LimitSheetState();
}

class _LimitSheetState extends State<_LimitSheet> {
  final _amount = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.current case final paise?) {
      _amount.text = (paise % 100 == 0)
          ? (paise ~/ 100).toString()
          : '${paise ~/ 100}.${(paise % 100).toString().padLeft(2, '0')}';
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final amount = parsePaise(_amount.text);
    if (amount == null) {
      setState(() => _error = 'Enter a positive limit in rupees.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await LedgerDatabase.instance.setCategoryBudget(
        widget.month,
        widget.categoryId,
        amount,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save the limit.';
        });
      }
    }
  }

  Future<void> _remove() async {
    setState(() => _saving = true);
    try {
      await LedgerDatabase.instance.clearCategoryBudget(
        widget.month,
        widget.categoryId,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not remove the limit.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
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
            categories[widget.categoryId]!,
            style: TextStyle(
              color: ink,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text('Monthly limit', style: TextStyle(color: muted)),
          const SizedBox(height: 14),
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
              onSubmitted: (_) => _save(),
              decoration: const InputDecoration(
                prefixText: '₹ ',
                labelText: 'Limit in rupees',
              ),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving…' : 'Save limit'),
            ),
          ),
          if (widget.current != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _saving ? null : _remove,
                child: const Text('Remove limit'),
              ),
            ),
        ],
      ),
    ),
  );
}
