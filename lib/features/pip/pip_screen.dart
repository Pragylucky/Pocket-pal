import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../data/ledger_database.dart';
import '../../design/theme_spec.dart';
import '../../design/palette.dart';
import 'facts.dart';

enum PipScene { study, pet, play, rest, income, purchase, bigPayment }

enum PipPersonality { cozy, cheeky, focused }

const pipOnTodaySetting = 'pip.show_on_today.v1';

bool _still(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ||
    PocketThemeStore.instance.active.value.motionScale == 0;

class PipScreen extends StatefulWidget {
  const PipScreen({super.key, this.initialScene = PipScene.study});

  final PipScene initialScene;

  @override
  State<PipScreen> createState() => _PipScreenState();
}

class _PipScreenState extends State<PipScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion;
  late PipScene _scene;
  final _deck = FactDeck();
  String? _fact;
  bool _drawing = false;
  Set<PipFactTopic> _topics = PipFactTopic.values.toSet();
  static const _factTopicsKey = 'pip.fact_topics.v1';

  Future<void> _loadFactTopics() async {
    try {
      final source = await LedgerDatabase.instance.setting(_factTopicsKey);
      if (source != null) {
        final decoded = jsonDecode(source);
        if (decoded is List) {
          final selected = PipFactTopic.values
              .where((topic) => decoded.contains(topic.name))
              .toSet();
          if (selected.isNotEmpty) _topics = selected;
        }
      }
    } catch (_) {
      // All topics remain available if a saved preference is invalid.
    }
    if (mounted) {
      setState(() {});
      await _drawFact();
    }
  }

  Future<void> _toggleFactTopic(PipFactTopic topic) async {
    if (_drawing || (_topics.length == 1 && _topics.contains(topic))) return;
    setState(() {
      if (!_topics.add(topic)) _topics.remove(topic);
    });
    await _drawFact();
    try {
      await LedgerDatabase.instance.setSetting(
        _factTopicsKey,
        jsonEncode(_topics.map((entry) => entry.name).toList()),
      );
    } catch (_) {
      // Keep the selection for this visit when storage is unavailable.
    }
  }

  Future<void> _drawFact() async {
    if (_drawing) return;
    _drawing = true;
    if (_fact == null) {
      try {
        _deck.restore(await LedgerDatabase.instance.setting(FactDeck.key));
      } catch (_) {
        // Trivia is still available when storage is unavailable.
      }
    }
    if (!mounted) return;
    setState(() => _fact = _deck.draw(topics: _topics));
    try {
      await _deck.save();
    } catch (_) {
      // Keep the current visit's history in memory.
    } finally {
      _drawing = false;
    }
  }

  PipPersonality _personality = PipPersonality.cozy;
  bool _showOnToday = true;
  bool _savingVisibility = false;

  @override
  void initState() {
    super.initState();
    _scene = widget.initialScene;
    _motion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5500),
    );
    _loadPersonality();
    _loadVisibility();
    _loadFactTopics();
  }

  Future<void> _loadVisibility() async {
    try {
      final saved = await LedgerDatabase.instance.setting(pipOnTodaySetting);
      if (mounted) setState(() => _showOnToday = saved != 'false');
    } catch (_) {
      // Keep Pip visible until a preference can be read.
    }
  }

  Future<void> _setVisibility(bool show) async {
    if (_savingVisibility) return;
    setState(() {
      _showOnToday = show;
      _savingVisibility = true;
    });
    try {
      await LedgerDatabase.instance.setSetting(pipOnTodaySetting, '$show');
    } catch (_) {
      if (mounted) {
        setState(() => _showOnToday = !show);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save Pip’s home setting.')),
        );
      }
    } finally {
      if (mounted) setState(() => _savingVisibility = false);
    }
  }

  Future<void> _loadPersonality() async {
    try {
      final saved = await LedgerDatabase.instance.setting('pip.personality.v1');
      if (!mounted || saved == null) return;
      setState(
        () => _personality = PipPersonality.values.firstWhere(
          (value) => value.name == saved,
          orElse: () => PipPersonality.cozy,
        ),
      );
    } catch (_) {
      // The default personality remains usable if local storage is unavailable.
    }
  }

  Future<void> _selectPersonality(PipPersonality personality) async {
    if (personality == _personality) return;
    final previous = _personality;
    HapticFeedback.selectionClick();
    setState(() => _personality = personality);
    try {
      await LedgerDatabase.instance.setSetting(
        'pip.personality.v1',
        personality.name,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _personality = previous);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save Pip’s personality.')),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_still(context)) {
      _motion.stop();
    } else if (!_motion.isAnimating) {
      _motion.repeat();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  void _select(PipScene scene) {
    HapticFeedback.selectionClick();
    setState(() => _scene = scene);
    _motion.reset();
    if (!_still(context)) _motion.repeat();
  }

  @override
  Widget build(BuildContext context) {
    final plum = ink;
    final rose = violet;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final motionScale = PocketThemeStore.instance.active.value.motionScale;

    return Scaffold(
      backgroundColor: paper,
      appBar: AppBar(
        backgroundColor: paper,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back to Today',
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Pip studio',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Text(
              'YOUR LITTLE ROOMMATE',
              style: TextStyle(
                color: rose,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.7,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'One little character,\nmany moods.',
              style: TextStyle(
                color: plum,
                fontSize: 30,
                fontWeight: FontWeight.w900,
                height: 1.06,
                letterSpacing: -1.2,
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: AspectRatio(
                  aspectRatio: 354 / 368,
                  child: RepaintBoundary(
                    key: const ValueKey('pip-stage'),
                    child: AnimatedBuilder(
                      animation: _motion,
                      builder: (_, _) => FittedBox(
                        fit: BoxFit.fill,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(themedRadius(26)),
                          child: _PipStage(
                            scene: _scene,
                            personality: _personality,
                            phase: reduceMotion || motionScale == 0
                                ? .7
                                : _motion.value,
                            intensity: reduceMotion ? 0 : motionScale,
                            onPet: () => _select(PipScene.pet),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 17),
            Text(
              'Tap an action to see Pip react',
              style: TextStyle(
                color: muted,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _SceneButton(
                    'Pet',
                    Icons.favorite_rounded,
                    PipScene.pet,
                    _scene,
                    _select,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: _SceneButton(
                    'Study',
                    Icons.menu_book_rounded,
                    PipScene.study,
                    _scene,
                    _select,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: _SceneButton(
                    'Play',
                    Icons.auto_awesome_rounded,
                    PipScene.play,
                    _scene,
                    _select,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: _SceneButton(
                    'Rest',
                    Icons.bedtime_rounded,
                    PipScene.rest,
                    _scene,
                    _select,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _SceneButton(
                    'Money in',
                    Icons.savings_rounded,
                    PipScene.income,
                    _scene,
                    _select,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SceneButton(
                    'Paid',
                    Icons.arrow_outward_rounded,
                    PipScene.purchase,
                    _scene,
                    _select,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SceneButton(
                    'Big bill',
                    Icons.receipt_long_rounded,
                    PipScene.bigPayment,
                    _scene,
                    _select,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              _title(_scene),
              style: TextStyle(
                color: plum,
                fontSize: 19,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              _description(_scene),
              style: TextStyle(color: muted, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 20),
            Text(
              'PIP’S PERSONALITY',
              style: TextStyle(
                color: rose,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final personality in PipPersonality.values)
                  ChoiceChip(
                    label: Text(switch (personality) {
                      PipPersonality.cozy => 'Cozy',
                      PipPersonality.cheeky => 'Cheeky',
                      PipPersonality.focused => 'Focused',
                    }),
                    selected: _personality == personality,
                    onSelected: (_) => _selectPersonality(personality),
                    selectedColor: lavender,
                    backgroundColor: surface,
                    labelStyle: TextStyle(
                      color: plum,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Show Pip on Today'),
              subtitle: const Text(
                'You can always visit Pip from the top bar.',
              ),
              value: _showOnToday,
              onChanged: _savingVisibility ? null : _setVisibility,
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'TINY FACT',
                    style: TextStyle(
                      color: rose,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 5),
                  AnimatedSwitcher(
                    duration: _still(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    child: Text(
                      _fact ?? '…',
                      key: ValueKey(_fact),
                      style: TextStyle(color: plum, fontSize: 15, height: 1.4),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _drawFact,
                    icon: const Icon(Icons.shuffle_rounded),
                    label: const Text('Another fact'),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Pick your fact topics',
                    style: TextStyle(
                      color: plum,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 2,
                    children: [
                      for (final topic in PipFactTopic.values)
                        ChoiceChip(
                          label: Text(pipFactTopicNames[topic]!),
                          selected: _topics.contains(topic),
                          onSelected: (_) => _toggleFactTopic(topic),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _title(PipScene scene) => switch (scene) {
  PipScene.study => 'Pip is studying',
  PipScene.pet => 'Pip feels loved',
  PipScene.play => 'Pip is playing',
  PipScene.rest => 'Pip is resting',
  PipScene.income => 'Pip is celebrating',
  PipScene.purchase => 'Pip waves goodbye',
  PipScene.bigPayment => 'Pip needs a second',
};

String _description(PipScene scene) => switch (scene) {
  PipScene.study => 'Eyes wander, little paws type, and the laptop glows.',
  PipScene.pet => 'A squish, a bounce, and a handful of hearts.',
  PipScene.play => 'A tiny bounce break for your tiny roommate.',
  PipScene.rest => 'Even a budget buddy needs a nap.',
  PipScene.income => 'Money came in. A little celebration is allowed.',
  PipScene.purchase =>
    'A little coin leaves the pocket. Another purchase logged.',
  PipScene.bigPayment => 'That was a big one. Breathe, then check the budget.',
};

String _pipLine(PipScene scene, PipPersonality personality) =>
    switch (personality) {
      PipPersonality.cozy => switch (scene) {
        PipScene.study => 'Shhh… I’m studying!',
        PipScene.pet => 'Okay… one more pet. ♡',
        PipScene.play => 'Five minute break? ✦',
        PipScene.rest => 'Zzz… just a little nap.',
        PipScene.income => 'Wait, we got money?!',
        PipScene.purchase => 'Bye bye, little coin. ♡',
        PipScene.bigPayment => 'Oh, that was a lot. Breathe.',
      },
      PipPersonality.cheeky => switch (scene) {
        PipScene.study => 'Quiet! Genius at work. 📚',
        PipScene.pet => 'I suppose you can pet me. ♡',
        PipScene.play => 'Catch me if you can! ✦',
        PipScene.rest => 'Wake me at snack time.',
        PipScene.income => 'We’re rich! For five minutes. ✨',
        PipScene.purchase => 'Farewell, money. It was nice knowing you!',
        PipScene.bigPayment => 'OMGGG—that’s a lot! 😵',
      },
      PipPersonality.focused => switch (scene) {
        PipScene.study => 'Focus time. One step at a time.',
        PipScene.pet => 'Nice break. Back to it?',
        PipScene.play => 'A short break helps.',
        PipScene.rest => 'Rest is part of the plan.',
        PipScene.income => 'Income logged. Nice.',
        PipScene.purchase => 'Purchase logged. Nice and tidy.',
        PipScene.bigPayment => 'Big expense. Let’s review it.',
      },
    };

class _SceneButton extends StatelessWidget {
  const _SceneButton(
    this.label,
    this.icon,
    this.scene,
    this.selected,
    this.onTap,
  );
  final String label;
  final IconData icon;
  final PipScene scene;
  final PipScene selected;
  final ValueChanged<PipScene> onTap;

  @override
  Widget build(BuildContext context) {
    final active = scene == selected;
    return Semantics(
      selected: active,
      button: true,
      child: GestureDetector(
        onTap: () => onTap(scene),
        child: AnimatedContainer(
          duration: _still(context)
              ? Duration.zero
              : const Duration(milliseconds: 190),
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minHeight: 48),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 10),
          decoration: BoxDecoration(
            color: active ? violet : surface,
            borderRadius: BorderRadius.circular(themedRadius(13)),
            border: Border.all(color: lavender),
            boxShadow: const [
              BoxShadow(color: Color(0x408D4570), offset: Offset(2, 4)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 19, color: active ? Colors.white : violet),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.fade,
                softWrap: false,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: active
                      ? (violet.computeLuminance() > .18
                            ? Colors.black
                            : Colors.white)
                      : ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PipStage extends StatelessWidget {
  const _PipStage({
    required this.scene,
    required this.personality,
    required this.phase,
    required this.intensity,
    required this.onPet,
  });
  final PipScene scene;
  final PipPersonality personality;
  final double phase;
  final double intensity;
  final VoidCallback onPet;

  @override
  Widget build(BuildContext context) {
    final rhythm = math.sin(phase * math.pi * 4);
    final study = scene == PipScene.study;
    final rest = scene == PipScene.rest;
    final income = scene == PipScene.income;
    final purchase = scene == PipScene.purchase;
    final big = scene == PipScene.bigPayment;
    final pet = scene == PipScene.pet;
    final lively = pet || scene == PipScene.play || income;
    final bounce = lively
        ? math.sin(phase * math.pi * 4).abs() *
              (personality == PipPersonality.cheeky ? -14 : -10) *
              intensity
        : 0.0;
    final incomeJump = income
        ? -36 * intensity * _motionBump(phase, .17, .32, .52)
        : 0.0;
    final petSquish =
        (pet || big || income ? intensity : 0.0) *
        _motionBump(phase, .10, .22, .32);
    final petStretch =
        (pet || big || income ? intensity : 0.0) *
        _motionBump(phase, .28, .37, .51);
    final fall = big
        ? intensity * (_ease(phase, .30, .53) - _ease(phase, .56, .79))
        : 0.0;
    final tumble =
        fall * 1.59 -
        (big ? .23 * intensity * _motionBump(phase, .22, .30, .38) : 0.0);
    final entrance = intensity * (1 - _ease(phase, .12, .31));
    final bubble = intensity == 0 || !study || (phase > .55 && phase < .92);
    final reveal = intensity == 0
        ? 1.0
        : study
        ? _ease(phase, .55, .61) - _ease(phase, .86, .92)
        : _ease(phase, .18, .29);
    final speech = _pipLine(scene, personality);
    return SizedBox(
      width: 354,
      height: 368,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: lavender,
                borderRadius: BorderRadius.circular(themedRadius(26)),
              ),
            ),
          ),
          Positioned(
            left: 30,
            top: 274,
            width: 324,
            height: 48,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Color.lerp(lavender, ink, .10),
                borderRadius: BorderRadius.circular(themedRadius(24)),
              ),
            ),
          ),
          Positioned(
            left: study ? 90 : 120,
            top: study ? 238 : 269,
            child: Transform.scale(
              scaleX: 1 + incomeJump / 90,
              child: Container(
                width: 103,
                height: 14,
                decoration: BoxDecoration(
                  color: ink.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
            ),
          ),
          if (study) ...[
            Transform.translate(
              offset: Offset(92 * entrance, -117 * entrance),
              child: const _Books(),
            ),
          ],
          if (income) ...[
            for (var i = 0; i < 5; i++)
              Positioned(
                left: 40.0 + i * 60,
                top: ((phase * 360 + i * 71) % 360) - 25,
                child: Transform.rotate(
                  angle: phase * 4 + i.toDouble(),
                  child: const Text(
                    '₹',
                    style: TextStyle(
                      color: Color(0xFFC98B4C),
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            for (var i = 0; i < 4; i++)
              Positioned(
                left: 65.0 + i * 70,
                top: 116.0 + (i.isEven ? -30 : 45),
                child: Transform.rotate(
                  angle: phase * (i.isEven ? 3 : -4),
                  child: Opacity(
                    opacity: intensity * _motionBump(phase, .12, .35, .78),
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      size: i.isEven ? 20 : 14,
                      color: i.isEven
                          ? const Color(0xFFE8A858)
                          : const Color(0xFF9F5D8A),
                    ),
                  ),
                ),
              ),
          ],
          if (purchase)
            Positioned(
              left: 227 + 68 * _ease(phase, .20, .78) * intensity,
              top: 190 - 30 * _motionBump(phase, .18, .43, .76) * intensity,
              child: Opacity(
                opacity: 1 - _ease(phase, .65, .90) * intensity,
                child: _PaymentCoin(phase: phase, intensity: intensity),
              ),
            ),
          if (big)
            Positioned(
              left: 265 + 40 * (1 - _ease(phase, .08, .29)) * intensity,
              top: 172 + 16 * math.sin(phase * math.pi * 2) * intensity,
              child: Transform.rotate(
                angle: -.16 + .17 * math.sin(phase * math.pi * 4) * intensity,
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: Color(0xFF9F5D8A),
                  size: 54,
                ),
              ),
            ),
          if (scene == PipScene.play)
            Positioned(
              left: 252 - 95 * phase,
              top: 250 - 72 * math.sin(phase * math.pi * 3).abs(),
              child: Transform.rotate(
                angle: phase * math.pi * 5,
                child: Container(
                  width: 35,
                  height: 35,
                  decoration: BoxDecoration(
                    color: const Color(0xFF77C4B1),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF5F477D),
                      width: 2,
                    ),
                  ),
                  child: const Icon(
                    Icons.star_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
          if (big && phase > .12 && phase < .65)
            Positioned(
              left: 87,
              top: 65,
              child: Transform.rotate(
                angle: -.2,
                child: const Text(
                  '!!',
                  style: TextStyle(
                    color: Color(0xFFB65488),
                    fontSize: 37,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          Positioned(
            left: (study ? 49.0 : 82.0) + fall * 40,
            top:
                (study ? 97.0 : 128.0) +
                fall * 68 +
                rhythm * (rest ? 1.5 : 3) * intensity +
                bounce +
                incomeJump,
            child: GestureDetector(
              onTap: onPet,
              child: Transform.rotate(
                angle: tumble,
                child: Transform.scale(
                  scaleX: 1 + .13 * petSquish - .07 * petStretch,
                  scaleY: 1 - .23 * petSquish + .14 * petStretch,
                  alignment: Alignment.bottomCenter,
                  child: _PipRig(phase: phase, scene: scene),
                ),
              ),
            ),
          ),
          if (study)
            Transform.translate(
              offset: Offset(
                -9,
                13 +
                    intensity *
                        (150 * (1 - _ease(phase, .21, .38)) -
                            10 * _motionBump(phase, .34, .38, .44)),
              ),
              child: IgnorePointer(child: _Laptop(phase: phase)),
            ),
          if (pet)
            for (var i = 0; i < 3; i++)
              Positioned(
                left: 95.0 + i * 43,
                top: 90 - phase * 40 - i * 12,
                child: Opacity(
                  opacity: (1 - phase).clamp(0, 1),
                  child: const Icon(
                    Icons.favorite_rounded,
                    color: Color(0xFFE47DA8),
                    size: 23,
                  ),
                ),
              ),
          if (rest)
            Positioned(
              left: 198,
              top: 74 - rhythm * 3,
              child: const Text(
                'z z z',
                style: TextStyle(
                  color: Color(0xFF9F73A7),
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          if (bubble)
            Positioned(
              left: 157,
              top: 28 + 12 * (1 - reveal),
              width: 170,
              height: 72,
              child: Opacity(
                opacity: reveal.clamp(0.0, 1.0),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(themedRadius(17)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x179F5D8A),
                        blurRadius: 12,
                        offset: Offset(0, 5),
                      ),
                    ],
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: 142,
                      child: Text(
                        speech,
                        style: TextStyle(
                          color: ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

double _ease(double t, double start, double end) {
  final u = ((t - start) / (end - start)).clamp(0.0, 1.0);
  return u * u * (3 - 2 * u);
}

double _motionBump(double t, double start, double peak, double end) {
  if (t <= start || t >= end) return 0;
  if (t < peak) return (t - start) / (peak - start);
  return (end - t) / (end - peak);
}

class _PaymentCoin extends StatelessWidget {
  const _PaymentCoin({required this.phase, required this.intensity});
  final double phase;
  final double intensity;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: phase * math.pi * intensity,
    child: Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFFFD668),
        border: Border.all(color: const Color(0xFFC98B4C), width: 3),
      ),
      child: const Text(
        '₹',
        style: TextStyle(color: Color(0xFF764B22), fontWeight: FontWeight.w900),
      ),
    ),
  );
}

class _PipRig extends StatelessWidget {
  const _PipRig({required this.phase, required this.scene});
  final double phase;
  final PipScene scene;

  @override
  Widget build(BuildContext context) {
    final study = scene == PipScene.study;
    final rest = scene == PipScene.rest;
    final roll = _ease(phase, .48, .68);
    final glance = study ? 4 * math.sin(roll * 2 * math.pi) : 0.0;
    final gazeY = study ? -5 * math.sin(roll * math.pi) : 0.0;
    final hush = study ? _ease(phase, .59, .67) - _ease(phase, .78, .87) : 0.0;
    final cheer = scene == PipScene.income
        ? _motionBump(phase, .12, .32, .57)
        : 0.0;
    final wave = scene == PipScene.purchase
        ? _motionBump(phase, .10, .34, .72)
        : 0.0;
    final paws = study && phase > .38 && phase < .59
        ? math.sin(phase * math.pi * 28) * 5
        : 0.0;
    final shh = study && phase > .61 && phase < .79;
    final happyEyes = scene == PipScene.pet && phase > .16 && phase < .72;
    final blink =
        !rest &&
        !happyEyes &&
        ((phase > .455 && phase < .485) || (phase > .865 && phase < .887));
    final shocked = scene == PipScene.bigPayment && phase > .15 && phase < .65;
    return SizedBox(
      width: 180,
      height: 180,
      child: Stack(
        children: [
          _part('feet', 57.7, 128, 64.6, 19.1),
          _part('body', 39.2, 31.5, 101.6, 110.6),
          _part(
            'ears',
            53.9,
            45,
            72.2,
            20,
            rotation:
                math.sin(phase * math.pi * 4) * .025 +
                (scene == PipScene.pet
                    ? .12 * _motionBump(phase, .12, .27, .51)
                    : 0),
          ),
          _part(
            'paw_left',
            44,
            99,
            17.7,
            21.8,
            dy: paws - 28 * cheer,
            rotation: -cheer,
          ),
          _part(
            'paw_right',
            118.3,
            99,
            17.7,
            21.8,
            dx: -31 * hush,
            dy: -9 * hush - paws - 28 * cheer - 22 * wave,
            rotation:
                -.8 * hush +
                cheer +
                wave * (0.7 + 0.3 * math.sin(phase * math.pi * 18)),
          ),
          if (!shh && cheer == 0 && wave == 0)
            _part('paw_line', 65.7, 107, 66, 12),
          _part('cheek', 54, 91, 16, 10),
          _part('cheek', 110, 91, 16, 10),
          if (rest || happyEyes || blink) ...[
            Positioned(left: 69, top: 85, child: const _ClosedEye()),
            Positioned(left: 104, top: 85, child: const _ClosedEye()),
          ] else ...[
            _part(
              'eye_left',
              68.7,
              79.5,
              8.6,
              shocked ? 15 : 11,
              dx: glance,
              dy: gazeY,
            ),
            _part(
              'eye_right',
              102.7,
              79.5,
              8.6,
              shocked ? 15 : 11,
              dx: glance,
              dy: gazeY,
            ),
            _part(
              'highlight_left',
              70.3,
              81.8,
              2.8,
              2.8,
              dx: glance,
              dy: gazeY,
            ),
            _part(
              'highlight_right',
              104.3,
              81.8,
              2.8,
              2.8,
              dx: glance,
              dy: gazeY,
            ),
          ],
          if (shocked || (shh && hush < .7))
            Positioned(
              left: 86,
              top: 95,
              child: Container(
                width: 8,
                height: shocked ? 12 : 7,
                decoration: BoxDecoration(
                  color: const Color(0xFF5F477D),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            )
          else if (!shh)
            _part('mouth', 83.9, 97, 13, 4),
        ],
      ),
    );
  }
}

class _ClosedEye extends StatelessWidget {
  const _ClosedEye();

  @override
  Widget build(BuildContext context) => Container(
    width: 11,
    height: 4,
    decoration: BoxDecoration(
      color: const Color(0xFF5F477D),
      borderRadius: BorderRadius.circular(4),
    ),
  );
}

class _Books extends StatelessWidget {
  const _Books();
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      _part('lavender_book', 265, 234, 77, 43),
      _part('mint_book', 269, 221, 67, 40),
      _part('notebook', 281, 213, 44, 29),
    ],
  );
}

class _Laptop extends StatelessWidget {
  const _Laptop({required this.phase});
  final double phase;
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      _part('screen_frame', 139.5, 210.9, 110.4, 67.9),
      _part(
        'screen_glow',
        147.5,
        219.4,
        94.9,
        50.9,
        opacity: .75 + .25 * math.sin(phase * math.pi * 8).abs(),
      ),
      _part('base_shell', 120.2, 265.3, 120.9, 39.1),
      _part('hinge', 147.2, 267, 81.6, 11.9),
      _part('keyboard', 135.3, 269.5, 92.6, 20.8),
      _part('trackpad', 157.2, 285.3, 32.5, 8.7),
    ],
  );
}

Widget _part(
  String name,
  double x,
  double y,
  double width,
  double height, {
  double dx = 0,
  double dy = 0,
  double rotation = 0,
  double opacity = 1,
}) => Positioned(
  left: x,
  top: y,
  width: width,
  height: height,
  child: Opacity(
    opacity: opacity,
    child: Transform.translate(
      offset: Offset(dx, dy),
      child: Transform.rotate(
        angle: rotation,
        child: SvgPicture.asset('assets/pip/study/$name.svg', fit: BoxFit.fill),
      ),
    ),
  ),
);

/// A short reaction on Today, followed by a quiet study pose.
class PipPortrait extends StatefulWidget {
  const PipPortrait({super.key, required this.scene, required this.onDone});
  final PipScene scene;
  final VoidCallback onDone;

  @override
  State<PipPortrait> createState() => _PipPortraitState();
}

class _PipPortraitState extends State<PipPortrait>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (_still(context) && widget.scene == PipScene.study) return;
    _controller.forward().then((_) {
      if (mounted &&
          _controller.isCompleted &&
          widget.scene != PipScene.study) {
        widget.onDone();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strength = _still(context)
        ? 0.0
        : PocketThemeStore.instance.active.value.motionScale;
    return RepaintBoundary(
      child: SizedBox.square(
        dimension: 76,
        child: FittedBox(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (_, _) {
              final t = strength == 0 ? .4 : _controller.value;
              final jump = widget.scene == PipScene.income;
              final fall = widget.scene == PipScene.bigPayment;
              final beat = strength * _motionBump(t, .11, .32, .58);
              return Transform.translate(
                offset: Offset(0, jump ? -24 * beat : 0),
                child: Transform.rotate(
                  angle: fall
                      ? 1.45 *
                            strength *
                            (_ease(t, .22, .45) - _ease(t, .56, .82))
                      : 0,
                  child: Transform.scale(
                    scale: 1.28 + .1 * beat,
                    child: Stack(
                      children: [
                        _PipRig(phase: t, scene: widget.scene),
                        if (widget.scene == PipScene.purchase)
                          Positioned(
                            right: 31 - 26 * _ease(t, .20, .78) * strength,
                            top:
                                41 -
                                15 * _motionBump(t, .18, .43, .76) * strength,
                            child: Opacity(
                              opacity: 1 - _ease(t, .65, .90) * strength,
                              child: _PaymentCoin(
                                phase: t,
                                intensity: strength,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
