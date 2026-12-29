import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'data/ledger_database.dart';
import 'data/money.dart';
import 'design/palette.dart';
import 'design/scene_art.dart';
import 'design/sticker_budget_jar.dart';
import 'design/sticker_amount_pad.dart';
import 'design/sticker_week_bars.dart';
import 'design/sticker_category_meters.dart';
import 'design/sticker_quick_stats.dart';
import 'design/theme_spec.dart';
import 'features/insights/insights_screen.dart';
import 'features/insights/category_limits_screen.dart';
import 'features/insights/amount_sheet.dart';
import 'features/backup/backup_screen.dart';
import 'features/pip/pip_screen.dart';
import 'features/perks/perks_screen.dart';
import 'features/splits/splits_screen.dart';
import 'features/goals/goals_screen.dart';
import 'features/themes/theme_studio_screen.dart';

part 'features/activity/activity_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PocketPalApp());
}

const _sharedTextChannel = MethodChannel('pocket_pal/shared_text');

Future<int?> _choosePaymentAmount(BuildContext context, List<int> amounts) =>
    showDialog<int>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: const Text('Choose payment amount'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Check the amount against your receipt before saving.'),
            for (final amount in amounts)
              ListTile(
                title: Text(formatPaise(amount)),
                trailing: const Icon(Icons.arrow_forward_rounded),
                onTap: () => Navigator.pop(dialog, amount),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );

class PocketPalApp extends StatefulWidget {
  const PocketPalApp({super.key});

  @override
  State<PocketPalApp> createState() => _PocketPalAppState();
}

class _PocketPalAppState extends State<PocketPalApp> {
  @override
  void initState() {
    super.initState();
    PocketThemeStore.instance.load();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<PocketThemeSpec>(
    valueListenable: PocketThemeStore.instance.active,
    builder: (_, spec, _) {
      final base = ThemeData(
        useMaterial3: true,
        fontFamily: spec.isSticker ? 'Bricolage Grotesque' : null,
        brightness: spec.isDark ? Brightness.dark : Brightness.light,
        scaffoldBackgroundColor: spec.background,
        colorScheme:
            ColorScheme.fromSeed(
              seedColor: spec.accent,
              brightness: spec.isDark ? Brightness.dark : Brightness.light,
              surface: spec.surface,
            ).copyWith(
              primary: spec.accent,
              onSurface: spec.ink,
              onPrimary: spec.accent.computeLuminance() > .18
                  ? Colors.black
                  : Colors.white,
            ),
      );
      return MaterialApp(
        title: 'Pocket Pal',
        debugShowCheckedModeBanner: false,
        theme: base.copyWith(
          visualDensity: VisualDensity(vertical: (spec.spacingDensity - 1) * 6),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(spec.cornerRadius * .7),
                side: spec.isSticker
                    ? BorderSide(color: spec.ink, width: 2.5)
                    : BorderSide.none,
              ),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              backgroundColor: spec.isSticker ? spec.surface : null,
              foregroundColor: spec.isSticker ? spec.ink : null,
              side: spec.isSticker
                  ? BorderSide(color: spec.ink, width: 2.5)
                  : null,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(spec.cornerRadius * .7),
              ),
            ),
          ),
          floatingActionButtonTheme: FloatingActionButtonThemeData(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(spec.cornerRadius),
            ),
          ),
          cardTheme: CardThemeData(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(spec.cornerRadius),
            ),
          ),
        ),
        builder: (context, child) {
          final media = MediaQuery.of(context);
          return MediaQuery(
            data: media.copyWith(
              textScaler: _PocketTextScaler(media.textScaler, spec.fontScale),
            ),
            child: child!,
          );
        },
        home: const TodayScreen(),
      );
    },
  );
}

class _PocketTextScaler extends TextScaler {
  const _PocketTextScaler(this.system, this.factor);
  final TextScaler system;
  final double factor;

  @override
  double scale(double fontSize) => system.scale(fontSize) * factor;

  @override
  double get textScaleFactor => scale(14) / 14;

  @override
  bool operator ==(Object other) =>
      other is _PocketTextScaler &&
      other.system == system &&
      other.factor == factor;

  @override
  int get hashCode => Object.hash(system, factor);
}

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});
  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  List<ExpenseRecord> _expenses = const [];
  int _monthSpent = 0;
  int _monthIncome = 0;
  List<int> _weekSpending = List.filled(7, 0);
  Map<String, int> _categorySpending = const {};
  Map<String, int> _categoryLimits = const {};
  List<SavingsGoal> _goals = const [];
  int? _monthlyBudget;
  bool _loading = true;
  String? _error;
  int _reaction = 0;
  PipScene _pipScene = PipScene.study;
  bool _showPipOnToday = true;
  bool _handlingSharedText = false;
  int _refreshGeneration = 0;

  @override
  void initState() {
    super.initState();
    _refresh();
    _sharedTextChannel.setMethodCallHandler((call) async {
      if (call.method == 'sharedTextAvailable') {
        await _consumeSharedText();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _consumeSharedText());
  }

  @override
  void dispose() {
    _sharedTextChannel.setMethodCallHandler(null);
    super.dispose();
  }

  Future<void> _consumeSharedText() async {
    if (!mounted || _handlingSharedText) return;
    _handlingSharedText = true;
    try {
      while (mounted) {
        final raw = await _sharedTextChannel.invokeMethod<String>(
          'takePendingShare',
        );
        if (raw == null) break;
        final amounts = receiptAmounts(raw);
        if (!mounted) break;
        if (amounts.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No rupee amount found. Enter it manually.'),
            ),
          );
          await _add();
        } else {
          final selected = await _choosePaymentAmount(context, amounts);
          if (!mounted) break;
          if (selected != null) await _add(null, selected);
        }
      }
    } on MissingPluginException {
      // Android is the only platform with an incoming text share target.
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not open shared text. Enter the amount manually.',
            ),
          ),
        );
      }
    } finally {
      _handlingSharedText = false;
    }
  }

  PocketThemeSpec get spec => PocketThemeStore.instance.active.value;
  Duration _duration(int ms) => MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : Duration(milliseconds: (ms * spec.motionScale).round());

  String _budgetMessage() {
    final budget = _monthlyBudget;
    if (budget == null) return 'Set a budget to see your daily allowance.';
    final left = budget - _monthSpent;
    if (left < 0) return '${formatPaise(-left)} over your monthly plan';
    if (left == 0) return 'You’ve reached this month’s budget.';
    final today = DateTime.now();
    final days = DateTime(today.year, today.month + 1, 0).day - today.day + 1;
    return '${formatPaise(left ~/ days)} a day for ${days == 1 ? "today" : "the next $days days"}';
  }

  Future<void> _refresh() async {
    final generation = ++_refreshGeneration;
    final month = DateTime.now();
    try {
      final results = await Future.wait<Object?>([
        LedgerDatabase.instance.expenses(limit: 30),
        LedgerDatabase.instance.monthSpent(month),
        LedgerDatabase.instance.monthIncome(month),
        LedgerDatabase.instance.spendingLast7Days(month),
        LedgerDatabase.instance.monthSpentByCategory(month),
        LedgerDatabase.instance.categoryBudgets(month),
        LedgerDatabase.instance.monthlyBudget(month),
        LedgerDatabase.instance.setting(pipOnTodaySetting),
        LedgerDatabase.instance.savingsGoals(),
      ]);
      if (!mounted || generation != _refreshGeneration) {
        return;
      }
      setState(() {
        _expenses = results[0] as List<ExpenseRecord>;
        _monthSpent = results[1] as int;
        _monthIncome = results[2] as int;
        _weekSpending = results[3] as List<int>;
        _categorySpending = results[4] as Map<String, int>;
        _categoryLimits = results[5] as Map<String, int>;
        _monthlyBudget = results[6] as int?;
        _showPipOnToday = results[7] != 'false';
        _goals = results[8] as List<SavingsGoal>;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted || generation != _refreshGeneration) {
        return;
      }
      setState(() {
        _loading = false;
        _error = 'Could not open local data. Pull down to retry.';
      });
    }
  }

  Future<void> _repeat() async {
    final options = _expenses.where((e) => e.splitBillId == null).take(8);
    final selected = await showModalBottomSheet<ExpenseRecord>(
      context: context,
      backgroundColor: surface,
      builder: (dialog) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'Repeat a purchase',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
              ),
            ),
            for (final entry in options)
              ListTile(
                title: Text(
                  entry.note ?? categories[entry.categoryId] ?? 'Expense',
                ),
                subtitle: Text(
                  '${entry.method} · ${MaterialLocalizations.of(dialog).formatMediumDate(entry.occurredAt)}',
                ),
                trailing: Text(formatPaise(entry.amountPaise)),
                onTap: () => Navigator.pop(dialog, entry),
              ),
          ],
        ),
      ),
    );
    if (mounted && selected != null) await _add(selected);
  }

  Future<void> _add([ExpenseRecord? template, int? initialAmountPaise]) async {
    final saved = await showModalBottomSheet<(String, int)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => AddExpenseSheet(
        template: template,
        initialAmountPaise: initialAmountPaise,
      ),
    );
    if (!mounted || saved == null) {
      return;
    }
    final (id, amountPaise) = saved;
    await _refresh();
    if (!mounted) return;
    HapticFeedback.lightImpact();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => ReflectionSheet(transactionId: id),
    );
    await _refresh();
    if (mounted) {
      setState(() {
        _reaction++;
        _pipScene = amountPaise >= 100000
            ? PipScene.bigPayment
            : PipScene.purchase;
      });
    }
  }

  Future<void> _openSplits() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => const SplitsScreen()),
    );
    await _refresh();
  }

  Future<void> _openInsights() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => const InsightsScreen()),
    );
    await _refresh();
  }

  Future<void> _openGoals() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => const GoalsScreen()),
    );
    if (mounted) await _refresh();
  }

  Future<void> _openPip() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => PipScreen(initialScene: _pipScene)),
    );
    await _refresh();
  }

  Future<void> _openThemes() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => const ThemeStudioScreen()),
    );
  }

  Future<void> _openBackup() async {
    final restored = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const BackupScreen()),
    );
    if (restored == true) {
      await _refresh();
    }
  }

  Future<void> _openPerks() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => const PerksScreen()),
    );
  }

  Future<void> _addIncome() async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const IncomeSheet(),
    );
    if (saved == true) {
      await _refresh();
      if (mounted) {
        setState(() {
          _reaction++;
          _pipScene = PipScene.income;
        });
      }
    }
  }

  Future<void> _setBudget() async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => BudgetSheet(currentPaise: _monthlyBudget),
    );
    if (saved == true) {
      await _refresh();
    }
  }

  Future<void> _editExpense(ExpenseRecord expense) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => AddExpenseSheet(existing: expense),
    );
    if (changed == true) {
      await _refresh();
    }
  }

  Future<void> _reflectOnExpense(ExpenseRecord expense) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => ReflectionSheet(
        transactionId: expense.id,
        existingReasonTag: expense.reasonTag,
        isEditing: true,
      ),
    );
    await _refresh();
  }

  Future<void> _deleteExpense(ExpenseRecord expense) async {
    await LedgerDatabase.instance.deleteExpense(expense.id);
    await _refresh();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Expense removed'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            await LedgerDatabase.instance.restoreExpense(expense.id);
            await _refresh();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: CustomPaint(
      painter: stickerStyle ? const StickerDotPainter() : null,
      child: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
            children: [
              Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, size: 24, color: violet),
                  const SizedBox(width: 7),
                  const Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'pocket pal',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.2,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _openPip,
                    tooltip: 'Visit Pip',
                    icon: const Icon(Icons.pets_outlined),
                  ),
                  IconButton(
                    onPressed: _openInsights,
                    tooltip: 'Insights',
                    icon: const Icon(Icons.insights_rounded),
                  ),
                  IconButton(
                    onPressed: _openThemes,
                    tooltip: 'Themes',
                    icon: const Icon(Icons.palette_outlined),
                  ),
                  if (MediaQuery.sizeOf(context).width < 375 ||
                      MediaQuery.textScalerOf(context).scale(14) > 16)
                    IconButton(
                      onPressed: _openSplits,
                      tooltip: 'Splits',
                      icon: const Icon(Icons.group_outlined),
                    )
                  else
                    TextButton.icon(
                      onPressed: _openSplits,
                      icon: const Icon(Icons.group_outlined, size: 19),
                      label: const Text('Splits'),
                    ),
                ],
              ),
              SizedBox(height: 12 * spec.spacingDensity),
              if (spec.isSticker) ...[
                StickerTicker(animate: _duration(300) != Duration.zero),
                SizedBox(height: 18 * spec.spacingDensity),
              ] else
                SizedBox(height: 4 * spec.spacingDensity),
              if (_showPipOnToday)
                InkWell(
                  onTap: _openPip,
                  borderRadius: BorderRadius.circular(spec.cornerRadius),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8 * spec.spacingDensity,
                    ),
                    decoration: BoxDecoration(
                      color: stickerStyle ? surface : lavender,
                      borderRadius: BorderRadius.circular(spec.cornerRadius),
                      border: stickerStyle
                          ? Border.all(color: ink, width: 2.5)
                          : null,
                      boxShadow: stickerStyle
                          ? [BoxShadow(color: ink, offset: const Offset(4, 4))]
                          : null,
                    ),
                    child: Row(
                      children: [
                        PipPortrait(
                          key: ValueKey((_reaction, _pipScene)),
                          scene: _pipScene,
                          onDone: () {
                            if (mounted) {
                              setState(() => _pipScene = PipScene.study);
                            }
                          },
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _pipScene == PipScene.income
                                    ? 'Pip is celebrating'
                                    : _pipScene == PipScene.bigPayment
                                    ? 'Pip saw that big bill'
                                    : _pipScene == PipScene.purchase
                                    ? 'Pip waves goodbye'
                                    : 'Pip is studying',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                'Tap to visit Pip',
                                style: TextStyle(color: muted, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.arrow_forward_rounded, color: violet),
                      ],
                    ),
                  ),
                ),
              if (_showPipOnToday) SizedBox(height: 14 * spec.spacingDensity),
              CustomPaint(
                foregroundPainter:
                    MediaQuery.sizeOf(context).width >= 370 &&
                        MediaQuery.textScalerOf(context).scale(14) <= 16
                    ? SceneArt(spec.name, spec.isDark ? spec.accent : spec.soft)
                    : null,
                child: Container(
                  padding: EdgeInsets.all(22 * spec.spacingDensity),
                  decoration: themedCardDecoration(heroCard, spec.cornerRadius),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SPENT THIS MONTH',
                        style: TextStyle(
                          color: heroSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.7,
                        ),
                      ),
                      const SizedBox(height: 13),
                      Row(
                        children: [
                          Expanded(
                            child: AnimatedSwitcher(
                              duration: _duration(260),
                              child: FittedBox(
                                key: ValueKey(_monthSpent),
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  _loading ? '…' : formatPaise(_monthSpent),
                                  style: TextStyle(
                                    color: heroForeground,
                                    fontSize: spec.isSticker ? 43 : 42,
                                    letterSpacing: -2,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (spec.isSticker &&
                              _monthlyBudget != null &&
                              _monthlyBudget! > 0 &&
                              MediaQuery.sizeOf(context).width >= 375 &&
                              MediaQuery.textScalerOf(context).scale(14) <=
                                  15.5) ...[
                            const SizedBox(width: 6),
                            StickerBudgetJar(
                              remaining:
                                  (_monthlyBudget! - _monthSpent) /
                                  _monthlyBudget!,
                              animate: _duration(560) != Duration.zero,
                              reaction: _reaction,
                              income: _pipScene == PipScene.income,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (_monthlyBudget != null) ...[
                        const SizedBox(height: 8),
                        TweenAnimationBuilder<double>(
                          tween: Tween(
                            end: (_monthSpent / _monthlyBudget!).clamp(
                              0.0,
                              1.0,
                            ),
                          ),
                          duration: _duration(420),
                          curve: Curves.easeOutCubic,
                          builder: (_, progress, _) => LinearProgressIndicator(
                            value: progress,
                            semanticsLabel: 'Monthly budget used',
                            backgroundColor: stickerStyle
                                ? ink.withValues(alpha: .22)
                                : Colors.white24,
                            color: stickerStyle
                                ? ink
                                : _monthSpent > _monthlyBudget!
                                ? const Color(0xFFFFAB98)
                                : const Color(0xFF99E5CE),
                            minHeight: 7,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      Text(
                        _budgetMessage(),
                        style: TextStyle(color: heroSecondary, fontSize: 14),
                      ),
                      const SizedBox(height: 20),
                      Divider(
                        color: stickerStyle ? ink : const Color(0xFF635873),
                      ),
                      const SizedBox(height: 9),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'MONEY IN',
                                  style: TextStyle(
                                    color: heroSecondary,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.1,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  formatPaise(_monthIncome),
                                  style: TextStyle(
                                    color: heroForeground,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _monthlyBudget == null
                                      ? 'BUDGET'
                                      : 'BUDGET LEFT',
                                  style: TextStyle(
                                    color: heroSecondary,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.1,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _monthlyBudget == null
                                      ? 'Not set'
                                      : formatPaise(
                                          _monthlyBudget! - _monthSpent,
                                        ),
                                  style: TextStyle(
                                    color: heroForeground,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              if (spec.isSticker) ...[
                StickerQuickStats(
                  lastSevenDays: _weekSpending,
                  byCategory: _categorySpending,
                  animate: _duration(250) != Duration.zero,
                  onOpenInsights: _openInsights,
                ),
                const SizedBox(height: 8),
                StickerWeekBars(
                  today: DateTime.now(),
                  spending: _weekSpending,
                  animate: _duration(450) != Duration.zero,
                ),
                const SizedBox(height: 16),
                StickerCategoryMeters(
                  spent: _categorySpending,
                  limits: _categoryLimits,
                  animate: _duration(500) != Duration.zero,
                  onOpen: () async {
                    await Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            CategoryLimitsScreen(month: DateTime.now()),
                      ),
                    );
                    if (mounted) await _refresh();
                  },
                ),
                const SizedBox(height: 16),
                _StickerGoalPreview(
                  goal: _goals.isEmpty ? null : _goals.first,
                  onOpen: _openGoals,
                ),
                const SizedBox(height: 16),
              ],
              Row(
                children: [
                  Expanded(
                    child: StickerPressable(
                      enabled: spec.isSticker,
                      animate: _duration(90) != Duration.zero,
                      child: OutlinedButton.icon(
                        onPressed: _setBudget,
                        icon: const Icon(Icons.tune_rounded, size: 17),
                        label: Text(
                          _monthlyBudget == null ? 'Set budget' : 'Edit budget',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: StickerPressable(
                      enabled: spec.isSticker,
                      animate: _duration(90) != Duration.zero,
                      child: OutlinedButton.icon(
                        onPressed: _addIncome,
                        icon: const Icon(Icons.add_rounded, size: 17),
                        label: const Text('Money in'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: _openPerks,
                    icon: const Icon(Icons.local_offer_outlined, size: 18),
                    label: const Text('Student perks'),
                  ),
                  TextButton.icon(
                    onPressed: _openBackup,
                    icon: const Icon(Icons.backup_outlined, size: 18),
                    label: const Text('Backup & CSV'),
                  ),
                  if (!spec.isSticker)
                    TextButton.icon(
                      onPressed: _openGoals,
                      icon: const Icon(Icons.savings_outlined, size: 18),
                      label: const Text('Goals'),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Recent spending',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -.7,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      await Navigator.push<void>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const _ActivityScreen(),
                        ),
                      );
                      if (mounted) await _refresh();
                    },
                    child: const Text('All activity'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_error != null)
                Text(_error!, style: const TextStyle(color: Colors.red))
              else if (_loading)
                const Center(child: CircularProgressIndicator())
              else if (_expenses.isEmpty)
                Container(
                  padding: const EdgeInsets.all(27),
                  decoration: themedCardDecoration(surface, themedRadius(25)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'A fresh start ✨',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Log your first expense. No account or bank connection needed.',
                        style: TextStyle(color: muted),
                      ),
                    ],
                  ),
                )
              else
                ..._expenses.map(
                  (expense) => _ExpenseTile(
                    expense: expense,
                    onEdit: () => _editExpense(expense),
                    onReflect: () => _reflectOnExpense(expense),
                    onDelete: () => _deleteExpense(expense),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Row(
          children: [
            if (_expenses.any((e) => e.splitBillId == null)) ...[
              IconButton.filledTonal(
                tooltip: 'Repeat a purchase',
                onPressed: _repeat,
                icon: const Icon(Icons.replay_rounded),
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(52),
                  backgroundColor: lavender,
                  foregroundColor: ink,
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: StickerPressable(
                enabled: spec.isSticker,
                animate: _duration(90) != Duration.zero,
                child: FilledButton.icon(
                  onPressed: _add,
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 54)),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text(
                    'Add expense',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _StickerGoalPreview extends StatelessWidget {
  const _StickerGoalPreview({required this.goal, required this.onOpen});
  final SavingsGoal? goal;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => StickerPressable(
    enabled: true,
    animate:
        !MediaQuery.disableAnimationsOf(context) &&
        PocketThemeStore.instance.active.value.motionScale > 0,
    child: Semantics(
      button: true,
      label: goal == null ? 'Create a savings goal' : 'Open savings goals',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onOpen,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: themedCardDecoration(
            const Color(0xFFFFE9A7),
            themedRadius(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'SAVINGS GOAL',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  const Icon(Icons.arrow_forward_rounded, size: 20),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                goal?.name ?? 'Something to save for?',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 5),
              Text(
                goal == null
                    ? 'Tap to make your first goal'
                    : '${formatPaise(goal!.savedPaise)} / ${formatPaise(goal!.targetPaise)}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              if (goal != null) ...[
                const SizedBox(height: 12),
                TweenAnimationBuilder<double>(
                  tween: Tween(end: goal!.progress),
                  duration:
                      MediaQuery.disableAnimationsOf(context) ||
                          PocketThemeStore.instance.active.value.motionScale ==
                              0
                      ? Duration.zero
                      : const Duration(milliseconds: 500),
                  builder: (_, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: 12,
                    backgroundColor: ink.withValues(alpha: .18),
                    color: const Color(0xFF50B98B),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _ExpenseTile extends StatelessWidget {
  const _ExpenseTile({
    required this.expense,
    required this.onEdit,
    required this.onReflect,
    required this.onDelete,
  });
  final ExpenseRecord expense;
  final VoidCallback onEdit;
  final VoidCallback onReflect;
  final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Container(
      padding: const EdgeInsets.all(15),
      decoration: themedCardDecoration(surface, themedRadius(21)),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: lavender,
              borderRadius: BorderRadius.circular(themedRadius(15)),
            ),
            child: Icon(
              const {
                    'food': Icons.local_cafe_rounded,
                    'mess': Icons.ramen_dining_rounded,
                    'travel': Icons.directions_bus_rounded,
                    'study': Icons.menu_book_rounded,
                    'hostel': Icons.home_rounded,
                    'fees': Icons.school_rounded,
                    'shopping': Icons.shopping_bag_rounded,
                    'bills': Icons.receipt_long_rounded,
                  }[expense.categoryId] ??
                  Icons.auto_awesome_rounded,
              size: 22,
              color: violet,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense.note?.isNotEmpty == true
                      ? expense.note!
                      : categories[expense.categoryId] ?? 'Expense',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${categories[expense.categoryId]} · ${expense.splitBillId == null ? expense.method : 'Your share'}',
                  style: TextStyle(color: muted, fontSize: 12),
                ),
                const SizedBox(height: 5),
                StickerPressable(
                  enabled: stickerStyle,
                  animate:
                      !MediaQuery.disableAnimationsOf(context) &&
                      PocketThemeStore.instance.active.value.motionScale > 0,
                  child: Semantics(
                    button: true,
                    label: 'Rate purchase',
                    child: GestureDetector(
                      onTap: onReflect,
                      behavior: HitTestBehavior.opaque,
                      child: AnimatedSwitcher(
                        duration: MediaQuery.disableAnimationsOf(context) ||
                                PocketThemeStore.instance.active.value.motionScale == 0
                            ? Duration.zero
                            : const Duration(milliseconds: 200),
                        child: Align(
                          key: ValueKey(expense.rating),
                          alignment: Alignment.centerLeft,
                          widthFactor: 1,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: stickerStyle ? 8 : 0,
                              vertical: stickerStyle ? 3 : 0,
                            ),
                            decoration: stickerStyle
                                ? BoxDecoration(
                                    color: switch (expense.rating) {
                                      'worth' => const Color(0xFF7DE6B3),
                                      'regret' => const Color(0xFFFFA0C9),
                                      'neutral' => lavender,
                                      _ => const Color(0xFFFFE14D),
                                    },
                                    border: Border.all(color: ink, width: 1.7),
                                    borderRadius: BorderRadius.circular(7),
                                  )
                                : null,
                            child: Text(
                              switch (expense.rating) {
                                'worth' => 'WORTH IT',
                                'regret' => 'REGRET',
                                'neutral' => 'NEUTRAL',
                                _ => 'RATE ME',
                              },
                              style: TextStyle(
                                color: stickerStyle ? ink : violet,
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Text(
            '-${formatPaise(expense.displayedPaise)}',
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
          ),
          PopupMenuButton<String>(
            tooltip: 'Expense options',
            onSelected: (value) {
              if (value == 'edit') onEdit();
              if (value == 'reflect') onReflect();
              if (value == 'delete') onDelete();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'reflect',
                child: Text('Rate this purchase'),
              ),
              if (expense.splitBillId == null)
                const PopupMenuItem(value: 'edit', child: Text('Edit')),
              const PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
    ),
  );
}

class AddExpenseSheet extends StatefulWidget {
  const AddExpenseSheet({
    this.existing,
    this.template,
    this.initialAmountPaise,
    super.key,
  });
  final ExpenseRecord? template;
  final ExpenseRecord? existing;
  final int? initialAmountPaise;
  @override
  State<AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<AddExpenseSheet> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  DateTime _date = DateTime.now();
  String _category = 'food';
  String _method = 'UPI';
  bool _categoryTouched = false;
  bool _methodTouched = false;
  bool _saving = false;
  String? _error;

  Future<void> _pasteAmount() async {
    try {
      final clipboard = await Clipboard.getData(Clipboard.kTextPlain);
      if (!mounted) return;
      final amounts = receiptAmounts(clipboard?.text ?? '');
      if (amounts.isEmpty) {
        setState(
          () => _error = 'No rupee amount found. Copy text containing ₹, INR or Rs and try again.',
        );
        return;
      }
      final amount = await _choosePaymentAmount(context, amounts);
      if (!mounted || amount == null) return;
      setState(() {
        _amount.text = formatPaise(amount).replaceAll(RegExp(r'[₹,]'), '');
        _amount.selection = TextSelection.collapsed(
          offset: _amount.text.length,
        );
        _error = null;
      });
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              _error = 'Could not read copied text. Enter the amount manually.',
        );
      }
    }
  }

  @override
  void initState() {
    super.initState();
    final existing = widget.existing ?? widget.template;
    if (existing != null) {
      final rupees = existing.amountPaise ~/ 100;
      final paise = existing.amountPaise % 100;
      _amount.text = paise == 0
          ? rupees.toString()
          : '$rupees.${paise.toString().padLeft(2, '0')}';
      _note.text = existing.note ?? '';
      _category = existing.categoryId;
      _method = existing.method;
      if (widget.existing != null) _date = existing.occurredAt;
    } else {
      if (widget.initialAmountPaise case final amount?) {
        final whole = amount ~/ 100;
        final fraction = amount % 100;
        _amount.text = fraction == 0
            ? whole.toString()
            : '$whole.${fraction.toString().padLeft(2, '0')}';
      }
      unawaited(_loadRecentDefaults());
    }
  }

  Future<void> _loadRecentDefaults() async {
    try {
      final recent = await LedgerDatabase.instance.expenses(limit: 12);
      if (!mounted) return;
      for (final entry in recent) {
        if (entry.splitBillId != null) continue;
        setState(() {
          if (!_categoryTouched) _category = entry.categoryId;
          if (!_methodTouched) _method = entry.method;
        });
        return;
      }
    } catch (_) {
      // Defaults remain Food and UPI if the local ledger cannot be read.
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
      setState(
        () => _error = 'Enter an amount above ₹0, up to two decimal places.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (widget.existing case final existing?) {
        await LedgerDatabase.instance.updateExpense(
          id: existing.id,
          amountPaise: paise,
          categoryId: _category,
          method: _method,
          note: _note.text,
          occurredAt: _date,
        );
        if (mounted) {
          Navigator.pop(context, true);
        }
      } else {
        final id = await LedgerDatabase.instance.addExpense(
          amountPaise: paise,
          categoryId: _category,
          method: _method,
          note: _note.text,
          occurredAt: _date,
        );
        if (mounted) {
          Navigator.pop(context, (id, paise));
        }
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
            widget.template != null
                ? 'REPEAT PURCHASE'
                : widget.existing == null
                ? 'NEW EXPENSE'
                : 'EDIT EXPENSE',
            style: TextStyle(
              color: violet,
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            widget.existing == null ? 'What went out?' : 'Make a correction',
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
              onPaste: _pasteAmount,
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
              style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900),
              decoration: InputDecoration(
                prefixText: '₹ ',
                hintText: '0',
                suffixIcon: IconButton(
                  tooltip: 'Paste payment amount from copied text',
                  onPressed: _saving ? null : _pasteAmount,
                  icon: const Icon(Icons.content_paste_rounded),
                ),
                filled: true,
                fillColor: lavender,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(themedRadius(20)),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          if (stickerStyle) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: StickerPressable(
                enabled: true,
                animate:
                    !MediaQuery.disableAnimationsOf(context) &&
                    PocketThemeStore.instance.active.value.motionScale > 0,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: violet,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  child: Text(
                    _saving
                        ? 'Saving…'
                        : widget.existing == null
                        ? 'Drop it in the jar · ${categories[_category]} · $_method'
                        : 'Save changes · ${categories[_category]} · $_method',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Change category, payment, date or note below before saving.',
              style: TextStyle(color: muted, fontSize: 12),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 9),
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              ),
          ],
          const SizedBox(height: 17),
          const Text('Category', style: TextStyle(fontWeight: FontWeight.w800)),
          Wrap(
            spacing: 6,
            children: categories.entries
                .map(
                  (entry) => ChoiceChip(
                    label: Text(entry.value),
                    selected: _category == entry.key,
                    onSelected: (_) => setState(() {
                      _category = entry.key;
                      _categoryTouched = true;
                    }),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 13),
          const Text(
            'Paid with',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          Wrap(
            spacing: 6,
            children: ['UPI', 'Card', 'Cash', 'Other']
                .map(
                  (method) => ChoiceChip(
                    label: Text(method),
                    selected: _method == method,
                    onSelected: (_) => setState(() {
                      _method = method;
                      _methodTouched = true;
                    }),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_today_outlined, size: 17),
            label: Text(
              DateUtils.isSameDay(_date, DateTime.now())
                  ? 'Today'
                  : MaterialLocalizations.of(context).formatMediumDate(_date),
            ),
          ),
          TextField(
            controller: _note,
            maxLength: 120,
            decoration: const InputDecoration(
              labelText: 'Note (optional)',
              hintText: 'e.g. Chai after class',
            ),
          ),
          if (!stickerStyle && _error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          if (!stickerStyle)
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
                      ? 'Save expense'
                      : 'Save changes',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class ReflectionSheet extends StatefulWidget {
  const ReflectionSheet({
    required this.transactionId,
    this.existingReasonTag,
    this.isEditing = false,
    super.key,
  });
  final String transactionId;
  final String? existingReasonTag;
  final bool isEditing;
  @override
  State<ReflectionSheet> createState() => _ReflectionSheetState();
}

class _ReflectionSheetState extends State<ReflectionSheet> {
  bool _saving = false;
  String? _reasonTag;
  @override
  void initState() {
    super.initState();
    _reasonTag = widget.existingReasonTag;
  }

  Future<void> _rate(String rating) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await LedgerDatabase.instance.rateExpense(
        widget.transactionId,
        rating,
        reasonTag: _reasonTag,
      );
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Rating not saved. Try again.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(22, 24, 22, 29),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.isEditing ? 'YOUR REFLECTION' : 'Saved ✨',
          style: TextStyle(color: violet, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 6),
        const Text(
          'How did that feel?',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            letterSpacing: -1,
          ),
        ),
        Text('Optional. No judgement.', style: TextStyle(color: muted)),
        const SizedBox(height: 17),
        const Text(
          'Quick reason (optional)',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 6,
          children:
              const [
                    ('Impulse', 'impulse'),
                    ('Stress', 'stress'),
                    ('Friends', 'friends'),
                    ('Needed it', 'needed'),
                    ('Good value', 'value'),
                  ]
                  .map(
                    (item) => ChoiceChip(
                      label: Text(item.$1),
                      selected: _reasonTag == item.$2,
                      onSelected: (_) => setState(
                        () =>
                            _reasonTag = _reasonTag == item.$2 ? null : item.$2,
                      ),
                    ),
                  )
                  .toList(),
        ),
        const SizedBox(height: 12),
        for (final (label, value, icon) in [
          ('Worth it', 'worth', '♡'),
          ('Neutral', 'neutral', '•'),
          ('Regret / impulse', 'regret', '↺'),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _saving ? null : () => _rate(value),
                style: OutlinedButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.all(16),
                  side: const BorderSide(color: Color(0xFFE3D8E8)),
                ),
                child: Text(
                  '$icon  $label',
                  style: TextStyle(color: ink, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ),
        Align(
          alignment: Alignment.center,
          child: TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: const Text('Skip for now'),
          ),
        ),
      ],
    ),
  );
}
