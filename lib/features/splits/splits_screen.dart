import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/ledger_database.dart';
import '../../data/money.dart';
import '../../data/splits.dart';
import '../../design/palette.dart';

class SplitsScreen extends StatefulWidget {
  const SplitsScreen({super.key});
  @override
  State<SplitsScreen> createState() => _SplitsScreenState();
}

class _SplitsScreenState extends State<SplitsScreen> {
  List<PersonRecord> _people = const [];
  List<FriendGroup> _groups = const [];
  List<SplitBillRecord> _bills = const [];
  List<SettlementRecord> _settlements = const [];
  int _billLimit = 30;
  int _settlementLimit = 30;
  bool _moreBills = false;
  bool _moreSettlements = false;
  Map<String, int> _balances = const {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final billLimit = _billLimit;
    final settlementLimit = _settlementLimit;
    try {
      final people = await LedgerDatabase.instance.people();
      final groups = await LedgerDatabase.instance.groups();
      final bills = await LedgerDatabase.instance.splitBills(
        limit: billLimit + 1,
      );
      final settlements = await LedgerDatabase.instance.settlementHistory(
        limit: settlementLimit + 1,
      );
      final balances = await LedgerDatabase.instance.friendBalances();
      if (!mounted ||
          billLimit != _billLimit ||
          settlementLimit != _settlementLimit) {
        return;
      }
      setState(() {
        _people = people;
        _groups = groups;
        _bills = bills.take(billLimit).toList();
        _settlements = settlements.take(settlementLimit).toList();
        _moreBills = bills.length > billLimit;
        _moreSettlements = settlements.length > settlementLimit;
        _balances = balances;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Could not load splits. Pull down to retry.';
        });
      }
    }
  }

  Future<void> _addFriend() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _AddFriendDialog(),
    );
    if (name == null) return;
    try {
      await LedgerDatabase.instance.addPerson(name);
      await _refresh();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not add this friend.')),
        );
      }
    }
  }

  Future<void> _manageGroup([FriendGroup? group]) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => _GroupDialog(people: _people, group: group),
    );
    if (changed == true) await _refresh();
  }

  Future<void> _addBill([FriendGroup? group]) async {
    if (_people.isEmpty) {
      await _addFriend();
      if (_people.isEmpty) return;
    }
    if (!mounted) return;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _SplitBillSheet(people: _people, group: group),
    );
    if (saved == true) await _refresh();
  }

  Future<void> _editBill(SplitBillRecord bill) async {
    try {
      final shares = await LedgerDatabase.instance.splitShares(bill.id);
      if (!mounted) return;
      final saved = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        builder: (_) => _SplitBillSheet(
          people: _people,
          existing: bill,
          existingShares: shares,
        ),
      );
      if (saved == true) await _refresh();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open this split.')),
        );
      }
    }
  }

  String _personName(String id) => id == 'self'
      ? 'You'
      : _people.where((p) => p.id == id).map((p) => p.name).firstOrNull ??
            'Friend';

  Future<void> _viewBill(SplitBillRecord bill) async {
    try {
      final shares = await LedgerDatabase.instance.splitShares(bill.id);
      if (!mounted) return;
      final summary = [
        bill.note?.isNotEmpty == true
            ? bill.note!
            : categories[bill.categoryId] ?? 'Shared bill',
        MaterialLocalizations.of(context).formatMediumDate(bill.occurredAt),
        'Total: ${formatPaise(bill.totalPaise)}',
        'Paid by: ${_personName(bill.payerId)}',
        '',
        'Original shares:',
        for (final share in shares.entries)
          '${_personName(share.key)}: ${formatPaise(share.value)}',
      ].join('\n');
      final copy = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          scrollable: true,
          title: const Text('Bill breakdown'),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              SelectableText(summary),
              const SizedBox(height: 12),
              Text(
                'These are the original bill shares. Settlements are recorded separately.',
                style: TextStyle(color: muted, fontSize: 12),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Close'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(dialog, true),
              icon: const Icon(Icons.copy_rounded),
              label: const Text('Copy summary'),
            ),
          ],
        ),
      );
      if (!mounted || copy != true) return;
      await Clipboard.setData(ClipboardData(text: summary));
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Bill summary copied.')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the bill summary.')),
        );
      }
    }
  }

  Future<void> _settle(PersonRecord person, int balance) async {
    if (balance == 0) return;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _SettlementSheet(person: person, balance: balance),
    );
    if (saved == true) await _refresh();
  }

  Future<void> _removeBill(SplitBillRecord bill) async {
    await LedgerDatabase.instance.deleteExpense(bill.transactionId);
    await _refresh();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Split removed'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            await LedgerDatabase.instance.restoreExpense(bill.transactionId);
            await _refresh();
          },
        ),
      ),
    );
  }

  Future<void> _removeSettlement(SettlementRecord settlement) async {
    try {
      await LedgerDatabase.instance.deleteSettlement(settlement.id);
      await _refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Settlement removed'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              await LedgerDatabase.instance.restoreSettlement(settlement);
              await _refresh();
            },
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not remove this settlement.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final owedToYou = _balances.values
        .where((value) => value > 0)
        .fold<int>(0, (a, b) => a + b);
    final youOwe = _balances.values
        .where((value) => value < 0)
        .fold<int>(0, (a, b) => a - b);
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 17, 22, 105),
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
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'pocket pal',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1,
                        ),
                      ),
                    ),
                  ),
                  if (MediaQuery.sizeOf(context).width < 375 ||
                      MediaQuery.textScalerOf(context).scale(14) > 16)
                    IconButton(
                      onPressed: _addFriend,
                      tooltip: 'Add friend',
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                    )
                  else
                    TextButton.icon(
                      onPressed: _addFriend,
                      icon: const Icon(
                        Icons.person_add_alt_1_rounded,
                        size: 18,
                      ),
                      label: const Text('Friend'),
                    ),
                ],
              ),
              const SizedBox(height: 31),
              Text(
                'BETTER TOGETHER',
                style: TextStyle(
                  color: violet,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                'Keep the group\ntab clear.',
                style: TextStyle(
                  color: ink,
                  fontSize: 42,
                  height: 1.02,
                  letterSpacing: -2,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 23),
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: heroCard,
                  borderRadius: BorderRadius.circular(29),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'OWED TO YOU',
                            style: TextStyle(
                              color: Color(0xFFD6C6EC),
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.3,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            formatPaise(owedToYou),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 52,
                      color: const Color(0xFF635873),
                    ),
                    const SizedBox(width: 17),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'YOU OWE',
                            style: TextStyle(
                              color: Color(0xFFD6C6EC),
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.3,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            formatPaise(youOwe),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 29),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Friends',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Text(
                    '${_people.length} people',
                    style: TextStyle(color: muted),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_error != null)
                Text(_error!, style: const TextStyle(color: Colors.red))
              else if (_loading)
                const Center(child: CircularProgressIndicator())
              else if (_people.isEmpty)
                _emptyCard(
                  'Your shared space starts here.',
                  'Add a friend, then record a bill.',
                )
              else
                ..._people.map((person) {
                  final balance = _balances[person.id] ?? 0;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: surface,
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        onTap: balance == 0
                            ? null
                            : () => _settle(person, balance),
                        borderRadius: BorderRadius.circular(20),
                        child: Padding(
                          padding: const EdgeInsets.all(15),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: lavender,
                                child: Text(
                                  person.name.characters.first.toUpperCase(),
                                  style: TextStyle(
                                    color: violet,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 13),
                              Expanded(
                                child: Text(
                                  person.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    balance == 0
                                        ? 'All settled'
                                        : balance > 0
                                        ? 'Owes you'
                                        : 'You owe',
                                    style: TextStyle(
                                      color: muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                  if (balance != 0)
                                    Text(
                                      formatPaise(balance.abs()),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 16,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              if (_people.isNotEmpty) ...[
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Groups',
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _manageGroup(),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('New group'),
                    ),
                  ],
                ),
                Text(
                  'Tap a group to split with everyone in it. Balances stay with friends.',
                  style: TextStyle(color: muted),
                ),
                for (final group in _groups)
                  Card(
                    color: surface,
                    elevation: 0,
                    child: ListTile(
                      onTap: () => _addBill(group),
                      leading: Icon(Icons.groups_rounded, color: violet),
                      title: Text(group.name),
                      subtitle: Text(
                        ['You', ...group.members.map(_personName)].join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: IconButton(
                        tooltip: 'Edit group',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _manageGroup(group),
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 23),
              const Text(
                'Recent bills',
                style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              if (_bills.isEmpty)
                _emptyCard(
                  'No split bills yet.',
                  'Your own share and the group balance will appear here.',
                )
              else
                ..._bills.map(
                  (bill) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 43,
                            height: 43,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: lavender,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              '↗',
                              style: TextStyle(fontSize: 23, color: violet),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  bill.note?.isNotEmpty == true
                                      ? bill.note!
                                      : categories[bill.categoryId] ??
                                            'Shared bill',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  'Paid by ${_personName(bill.payerId)} · Total ${formatPaise(bill.totalPaise)}',
                                  style: TextStyle(color: muted, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                formatPaise(bill.ownSharePaise),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                'your share',
                                style: TextStyle(color: muted, fontSize: 11),
                              ),
                            ],
                          ),
                          PopupMenuButton<String>(
                            tooltip: 'Split options',
                            onSelected: (action) {
                              if (action == 'view') _viewBill(bill);
                              if (action == 'edit') _editBill(bill);
                              if (action == 'delete') _removeBill(bill);
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'view',
                                child: Text('View / copy breakdown'),
                              ),
                              PopupMenuItem(
                                value: 'edit',
                                child: Text('Edit split'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete split'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (_moreBills)
                TextButton(
                  onPressed: () {
                    _billLimit += 30;
                    _refresh();
                  },
                  child: const Text('Load older bills'),
                ),
              if (_settlements.isNotEmpty) ...[
                const SizedBox(height: 23),
                const Text(
                  'Settlements',
                  style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 12),
                ..._settlements.map(
                  (settlement) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: surface,
                      borderRadius: BorderRadius.circular(20),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: lavender,
                          child: const Icon(Icons.swap_horiz_rounded),
                        ),
                        title: Text(
                          settlement.direction == 'received'
                              ? '${_personName(settlement.personId)} paid you'
                              : 'You paid ${_personName(settlement.personId)}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(formatPaise(settlement.amountPaise)),
                        trailing: IconButton(
                          tooltip: 'Remove settlement',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => _removeSettlement(settlement),
                        ),
                      ),
                    ),
                  ),
                ),
                if (_moreSettlements)
                  TextButton(
                    onPressed: () {
                      _settlementLimit += 30;
                      _refresh();
                    },
                    child: const Text('Load older settlements'),
                  ),
              ],
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addBill,
        backgroundColor: violet,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'New split',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
    );
  }

  Widget _emptyCard(String title, String subtitle) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: surface,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: TextStyle(color: muted)),
      ],
    ),
  );
}

class _AddFriendDialog extends StatefulWidget {
  const _AddFriendDialog();
  @override
  State<_AddFriendDialog> createState() => _AddFriendDialogState();
}

class _AddFriendDialogState extends State<_AddFriendDialog> {
  final _name = TextEditingController();
  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Add a friend'),
    content: TextField(
      controller: _name,
      autofocus: true,
      maxLength: 80,
      textCapitalization: TextCapitalization.words,
      decoration: const InputDecoration(hintText: 'Their name'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          if (_name.text.trim().isNotEmpty) {
            Navigator.pop(context, _name.text.trim());
          }
        },
        child: const Text('Add friend'),
      ),
    ],
  );
}

class _SplitBillSheet extends StatefulWidget {
  const _SplitBillSheet({
    required this.people,
    this.existing,
    this.existingShares,
    this.group,
  });
  final List<PersonRecord> people;
  final FriendGroup? group;
  final SplitBillRecord? existing;
  final Map<String, int>? existingShares;
  @override
  State<_SplitBillSheet> createState() => _SplitBillSheetState();
}

class _SplitBillSheetState extends State<_SplitBillSheet> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  final _custom = <String, TextEditingController>{};
  final _selected = <String>['self'];
  String _payer = 'self';
  String _category = 'food';
  String _method = 'UPI';
  DateTime _date = DateTime.now();
  bool _customMode = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final bill = widget.existing;
    if (bill == null) {
      _selected.addAll(widget.group?.members ?? const <String>[]);
      return;
    }
    _amount.text = _amountText(bill.totalPaise);
    _date = bill.occurredAt;
    _note.text = bill.note ?? '';
    _category = bill.categoryId;
    final shares = widget.existingShares ?? const <String, int>{};
    _selected
      ..clear()
      ..addAll(shares.keys);
    _payer = bill.payerId;
    _method = bill.method;
    final equal = equalShares(bill.totalPaise, _selected);
    _customMode = shares.entries.any(
      (entry) => equal[entry.key] != entry.value,
    );
    for (final entry in shares.entries) {
      _custom[entry.key] = TextEditingController(
        text: _amountText(entry.value),
      );
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    for (final c in _custom.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _name(String id) => id == 'self'
      ? 'You'
      : widget.people.where((p) => p.id == id).map((p) => p.name).firstOrNull ??
            'Friend';
  String _amountText(int paise) => paise % 100 == 0
      ? (paise ~/ 100).toString()
      : '${paise ~/ 100}.${(paise % 100).toString().padLeft(2, '0')}';

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(now) ? now : _date,
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (mounted && picked != null) {
      setState(
        () => _date = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _date.hour,
          _date.minute,
        ),
      );
    }
  }

  void _toggleCustom(bool value) {
    if (value) {
      final total = parsePaise(_amount.text);
      final shares = total == null
          ? <String, int>{}
          : equalShares(total, _selected);
      for (final id in _selected) {
        _custom.putIfAbsent(id, TextEditingController.new).text = _amountText(
          shares[id] ?? 0,
        );
      }
    }
    setState(() => _customMode = value);
  }

  Future<void> _save() async {
    if (_saving) return;
    final total = parsePaise(_amount.text);
    if (total == null || _selected.length < 2) {
      setState(() => _error = 'Enter a bill and choose at least one friend.');
      return;
    }
    Map<String, int> shares;
    if (_customMode) {
      shares = {};
      for (final id in _selected) {
        final text = _custom[id]?.text.trim() ?? '';
        final parsed = text == '0' || text == '0.00' ? 0 : parsePaise(text);
        if (parsed == null) {
          setState(() => _error = 'Enter a valid share for ${_name(id)}.');
          return;
        }
        shares[id] = parsed;
      }
    } else {
      shares = equalShares(total, _selected);
    }
    try {
      validateShares(totalPaise: total, payerId: _payer, shares: shares);
    } catch (_) {
      setState(
        () => _error = 'Shares must add up to exactly ${formatPaise(total)}.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (widget.existing == null) {
        await LedgerDatabase.instance.addSplitBill(
          totalPaise: total,
          categoryId: _category,
          method: _method,
          payerId: _payer,
          shares: shares,
          note: _note.text,
          occurredAt: _date,
        );
      } else {
        await LedgerDatabase.instance.updateSplitBill(
          billId: widget.existing!.id,
          totalPaise: total,
          categoryId: _category,
          method: _method,
          payerId: _payer,
          shares: shares,
          note: _note.text,
          occurredAt: _date,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save the split locally.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = parsePaise(_amount.text);
    final preview = total == null
        ? <String, int>{}
        : equalShares(total, _selected);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        22,
        18,
        22,
        MediaQuery.viewInsetsOf(context).bottom + 22,
      ),
      child: FractionallySizedBox(
        heightFactor: .87,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.existing == null
                    ? 'NEW SHARED BILL'
                    : 'EDIT SHARED BILL',
                style: TextStyle(
                  color: violet,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.existing == null ? 'Split it fairly.' : 'Make it right.',
                style: TextStyle(
                  fontSize: 31,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _amount,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
                ],
                onChanged: (_) => setState(() {}),
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                ),
                decoration: InputDecoration(
                  prefixText: '₹ ',
                  hintText: 'Total bill',
                  filled: true,
                  fillColor: lavender,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(19),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _saving ? null : _pickDate,
                icon: const Icon(Icons.calendar_today_outlined, size: 17),
                label: Text(
                  DateUtils.isSameDay(_date, DateTime.now())
                      ? 'Today'
                      : MaterialLocalizations.of(context)
                            .formatMediumDate(_date),
                ),
              ),
              const SizedBox(height: 15),
              const Text(
                'Who was there?',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
              Wrap(
                spacing: 6,
                children: [
                  const Chip(label: Text('You ✓')),
                  ...widget.people.map(
                    (person) => FilterChip(
                      label: Text(person.name),
                      selected: _selected.contains(person.id),
                      onSelected: (yes) => setState(() {
                        if (yes) {
                          _selected.add(person.id);
                          if (_customMode) {
                            _custom[person.id] = TextEditingController(
                              text: '0',
                            );
                          }
                        } else {
                          _selected.remove(person.id);
                          _custom.remove(person.id)?.dispose();
                          if (_payer == person.id) _payer = 'self';
                        }
                      }),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                key: ValueKey(_payer),
                initialValue: _payer,
                decoration: const InputDecoration(labelText: 'Who paid?'),
                items: _selected
                    .map(
                      (id) =>
                          DropdownMenuItem(value: id, child: Text(_name(id))),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _payer = value ?? 'self'),
              ),
              const SizedBox(height: 11),
              const Text(
                'Category',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
              Wrap(
                spacing: 6,
                children: categories.entries
                    .map(
                      (entry) => ChoiceChip(
                        label: Text(entry.value),
                        selected: _category == entry.key,
                        onSelected: (_) =>
                            setState(() => _category = entry.key),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 8),
              const Text(
                'Paid with',
                style: TextStyle(fontWeight: FontWeight.w900),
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
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Custom shares',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: const Text(
                  'Use exact amounts instead of equal shares.',
                ),
                value: _customMode,
                onChanged: _toggleCustom,
              ),
              if (_customMode)
                ..._selected.map(
                  (id) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TextField(
                      controller: _custom.putIfAbsent(
                        id,
                        TextEditingController.new,
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: '${_name(id)}’s share',
                        prefixText: '₹ ',
                      ),
                    ),
                  ),
                )
              else if (total != null)
                Text(
                  'Your share: ${formatPaise(preview['self'] ?? 0)}',
                  style: TextStyle(color: violet, fontWeight: FontWeight.w900),
                ),
              TextField(
                controller: _note,
                maxLength: 120,
                decoration: const InputDecoration(
                  labelText: 'What was it? (optional)',
                  hintText: 'e.g. Cab after the concert',
                ),
              ),
              if (_error != null)
                Text(_error!, style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 8),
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
                        : widget.existing == null
                        ? 'Save split'
                        : 'Save changes',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettlementSheet extends StatefulWidget {
  const _SettlementSheet({required this.person, required this.balance});
  final PersonRecord person;
  final int balance;
  @override
  State<_SettlementSheet> createState() => _SettlementSheetState();
}

class _SettlementSheetState extends State<_SettlementSheet> {
  final _amount = TextEditingController();
  bool _saving = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    final paise = widget.balance.abs();
    _amount.text = paise % 100 == 0
        ? (paise ~/ 100).toString()
        : '${paise ~/ 100}.${(paise % 100).toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final paise = parsePaise(_amount.text);
    if (paise == null || paise > widget.balance.abs()) {
      setState(
        () => _error =
            'Enter an amount up to ${formatPaise(widget.balance.abs())}.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await LedgerDatabase.instance.addSettlement(
        personId: widget.person.id,
        amountPaise: paise,
        direction: widget.balance > 0 ? 'received' : 'paid',
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not record the settlement.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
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
            'SETTLE UP',
            style: TextStyle(
              color: violet,
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            widget.balance > 0
                ? '${widget.person.name} paid you?'
                : 'You paid ${widget.person.name}?',
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _amount,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
            ],
            decoration: const InputDecoration(
              prefixText: '₹ ',
              labelText: 'Amount',
            ),
          ),
          const SizedBox(height: 9),
          Text(
            'This records a settlement. Pocket Pal does not move money.',
            style: TextStyle(color: muted, fontSize: 12),
          ),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: violet,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text(
                _saving ? 'Saving…' : 'Record settlement',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _GroupDialog extends StatefulWidget {
  const _GroupDialog({required this.people, this.group});
  final List<PersonRecord> people;
  final FriendGroup? group;
  @override
  State<_GroupDialog> createState() => _GroupDialogState();
}

class _GroupDialogState extends State<_GroupDialog> {
  late final _name = TextEditingController(text: widget.group?.name);
  late final _members = {...?widget.group?.members};
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save({bool remove = false}) async {
    if (_busy) return;
    if (!remove && (_members.isEmpty || _name.text.trim().isEmpty)) {
      setState(() => _error = 'Add a name and choose at least one friend.');
      return;
    }
    setState(() => _busy = true);
    try {
      if (remove) {
        await LedgerDatabase.instance.removeGroup(widget.group!.id);
      } else {
        await LedgerDatabase.instance.saveGroup(
          _name.text,
          _members.toList(),
          id: widget.group?.id,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Could not save. Check that the group name is unique.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.group == null ? 'New group' : 'Edit group'),
    scrollable: true,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _name,
          maxLength: 60,
          decoration: const InputDecoration(
            labelText: 'Group name',
            hintText: 'Hostel room 203',
          ),
        ),
        const Text('You’re included. Changes only affect future splits.'),
        for (final person in widget.people)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(person.name),
            value: _members.contains(person.id),
            onChanged: _busy
                ? null
                : (yes) => setState(() {
                    if (yes == true) {
                      _members.add(person.id);
                    } else {
                      _members.remove(person.id);
                    }
                  }),
          ),
        if (_error != null)
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        if (widget.group != null)
          TextButton(
            onPressed: _busy
                ? null
                : () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (dialog) => AlertDialog(
                        title: const Text('Remove group?'),
                        content: const Text(
                          'Friends, bills and settlements will stay in your ledger.',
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
                    if (confirmed == true && mounted) await _save(remove: true);
                  },
            child: const Text('Remove group'),
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _busy ? null : () => _save(),
        child: const Text('Save group'),
      ),
    ],
  );
}
