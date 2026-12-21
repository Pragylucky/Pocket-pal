import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../data/ledger_database.dart';
import '../../design/theme_spec.dart';

enum PipScene { study, pet, play, rest, income, bigPayment }

enum PipPersonality { cozy, cheeky, focused }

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
  PipPersonality _personality = PipPersonality.cozy;

  @override
  void initState() {
    super.initState();
    _scene = widget.initialScene;
    _motion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5500),
    )..repeat();
    _loadPersonality();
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
    if (MediaQuery.disableAnimationsOf(context)) {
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
    if (!MediaQuery.disableAnimationsOf(context)) _motion.repeat();
  }

  @override
  Widget build(BuildContext context) {
    const plum = Color(0xFF3D2B38);
    const rose = Color(0xFFB65488);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final motionScale = PocketThemeStore.instance.active.value.motionScale;

    return Scaffold(
      backgroundColor: const Color(0xFFFFF5EE),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFF5EE),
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
            const Text(
              'YOUR LITTLE ROOMMATE',
              style: TextStyle(
                color: rose,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.7,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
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
                    child: AnimatedBuilder(
                      animation: _motion,
                      builder: (_, _) => FittedBox(
                        fit: BoxFit.fill,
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
            const SizedBox(height: 17),
            const Text(
              'Tap an action to see Pip react',
              style: TextStyle(
                color: Color(0xFF86737D),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _SceneButton('♡ Pet', PipScene.pet, _scene, _select),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: _SceneButton(
                    '⌨ Study',
                    PipScene.study,
                    _scene,
                    _select,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: _SceneButton('✦ Play', PipScene.play, _scene, _select),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: _SceneButton('☾ Rest', PipScene.rest, _scene, _select),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _SceneButton(
                    '₹ Money in',
                    PipScene.income,
                    _scene,
                    _select,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SceneButton(
                    '🧾 Big bill',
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
              style: const TextStyle(
                color: plum,
                fontSize: 19,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              _description(_scene),
              style: const TextStyle(
                color: Color(0xFF86737D),
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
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
                      PipPersonality.cozy => '♡ Cozy',
                      PipPersonality.cheeky => '✦ Cheeky',
                      PipPersonality.focused => '⌨ Focused',
                    }),
                    selected: _personality == personality,
                    onSelected: (_) => _selectPersonality(personality),
                    selectedColor: const Color(0xFFF4D6E6),
                    backgroundColor: const Color(0xFFFFFDF9),
                    labelStyle: const TextStyle(
                      color: plum,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFDF9),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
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
                  SizedBox(height: 5),
                  Text(
                    'The ₹ symbol was adopted in 2010.',
                    style: TextStyle(color: plum, fontSize: 12),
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
  PipScene.bigPayment => 'Pip needs a second',
};

String _description(PipScene scene) => switch (scene) {
  PipScene.study => 'Eyes wander, little paws type, and the laptop glows.',
  PipScene.pet => 'A squish, a bounce, and a handful of hearts.',
  PipScene.play => 'A tiny bounce break for your tiny roommate.',
  PipScene.rest => 'Even a budget buddy needs a nap.',
  PipScene.income => 'Money came in. A little celebration is allowed.',
  PipScene.bigPayment => 'That was a big one. Breathe, then check the budget.',
};

String _pipLine(PipScene scene, PipPersonality personality) =>
    switch (personality) {
      PipPersonality.cozy => switch (scene) {
        PipScene.study => 'Shhh… I’m studying! 📚',
        PipScene.pet => 'Okay… one more pet. ♡',
        PipScene.play => 'Five minute break? ✦',
        PipScene.rest => 'Zzz… just a little nap.',
        PipScene.income => 'Wait—we got money?! ✨',
        PipScene.bigPayment => 'Oh, that was a lot. Breathe. ♡',
      },
      PipPersonality.cheeky => switch (scene) {
        PipScene.study => 'Quiet! Genius at work. 📚',
        PipScene.pet => 'I suppose you can pet me. ♡',
        PipScene.play => 'Catch me if you can! ✦',
        PipScene.rest => 'Wake me at snack time.',
        PipScene.income => 'We’re rich! For five minutes. ✨',
        PipScene.bigPayment => 'OMGGG—that’s a lot! 😵',
      },
      PipPersonality.focused => switch (scene) {
        PipScene.study => 'Focus time. One step at a time.',
        PipScene.pet => 'Nice break. Back to it?',
        PipScene.play => 'A short break helps.',
        PipScene.rest => 'Rest is part of the plan.',
        PipScene.income => 'Income logged. Nice.',
        PipScene.bigPayment => 'Big expense. Let’s review it.',
      },
    };

class _SceneButton extends StatelessWidget {
  const _SceneButton(this.label, this.scene, this.selected, this.onTap);
  final String label;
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
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 12),
          decoration: BoxDecoration(
            color: active ? const Color(0xFFB65488) : const Color(0xFFFFFDF9),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: const Color(0xFFDCADC6)),
            boxShadow: const [
              BoxShadow(color: Color(0x408D4570), offset: Offset(2, 4)),
            ],
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: active ? Colors.white : const Color(0xFFB65488),
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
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
    final petSquish = intensity * _motionBump(phase, .10, .22, .32);
    final petStretch = intensity * _motionBump(phase, .28, .37, .51);
    final tumble = big && phase > .18 && phase < .46
        ? math.sin((phase - .18) / .28 * math.pi) * 1.05 * intensity
        : 0.0;
    final bubble = study ? phase > .55 && phase < .88 : true;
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
                color: const Color(0xFFFAE7F0),
                borderRadius: BorderRadius.circular(26),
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
                color: const Color(0xFFEED8E3),
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
          if (study) ...[
            Transform.translate(
              offset: Offset(0, phase < .14 ? 30 * (1 - phase / .14) : 0),
              child: const _Books(),
            ),
          ],
          if (income) ...[
            for (var i = 0; i < 5; i++)
              Positioned(
                left: 40.0 + i * 60,
                top: ((phase * 420 + i * 71) % 300) - 25,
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
          ],
          if (big)
            Positioned(
              left: 265,
              top: 172 + 35 * math.sin(phase * math.pi * 2),
              child: Transform.rotate(
                angle: -.16,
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
            left: 57,
            top:
                80 +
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
              offset: Offset(0, phase < .11 ? 28 * (1 - phase / .11) : 0),
              child: _Laptop(phase: phase),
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
              left: 184,
              top: 41,
              width: 170,
              height: 72,
              child: Container(
                padding: const EdgeInsets.all(14),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFDF9),
                  borderRadius: BorderRadius.circular(17),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x179F5D8A),
                      blurRadius: 12,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: Text(
                  speech,
                  style: const TextStyle(
                    color: Color(0xFF3D2B38),
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

double _motionBump(double t, double start, double peak, double end) {
  if (t <= start || t >= end) return 0;
  if (t < peak) return (t - start) / (peak - start);
  return (end - t) / (end - peak);
}

class _PipRig extends StatelessWidget {
  const _PipRig({required this.phase, required this.scene});
  final double phase;
  final PipScene scene;

  @override
  Widget build(BuildContext context) {
    final study = scene == PipScene.study;
    final rest = scene == PipScene.rest;
    final glance = study ? math.sin(phase * math.pi * 2) * 3 : 0.0;
    final paws = study && phase > .22 && phase < .58
        ? math.sin(phase * math.pi * 28) * 5
        : 0.0;
    final shh = study && phase > .61 && phase < .79;
    final happyEyes = scene == PipScene.pet && phase > .16 && phase < .72;
    final blink = study && phase > .51 && phase < .54;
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
          _part('paw_left', 44, 99, 17.7, 21.8, dy: paws),
          _part(
            'paw_right',
            118.3,
            99,
            17.7,
            21.8,
            dy: shh ? -27 : -paws,
            rotation: shh ? -.8 : 0,
          ),
          _part('paw_line', 65.7, 107, 66, 12),
          _part('cheek', 54, 91, 16, 10),
          _part('cheek', 110, 91, 16, 10),
          if (rest || happyEyes || blink) ...[
            const Positioned(
              left: 69,
              top: 82,
              child: Text(
                '⌣',
                style: TextStyle(
                  color: Color(0xFF5F477D),
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const Positioned(
              left: 104,
              top: 82,
              child: Text(
                '⌣',
                style: TextStyle(
                  color: Color(0xFF5F477D),
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ] else ...[
            _part('eye_left', 68.7, 79.5, 8.6, shocked ? 15 : 11, dx: glance),
            _part('eye_right', 102.7, 79.5, 8.6, shocked ? 15 : 11, dx: glance),
            _part('highlight_left', 70.3, 81.8, 2.8, 2.8, dx: glance),
            _part('highlight_right', 104.3, 81.8, 2.8, 2.8, dx: glance),
          ],
          if (shh || shocked)
            const Positioned(
              left: 85,
              top: 92,
              child: Text(
                'o',
                style: TextStyle(
                  color: Color(0xFF5F477D),
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            )
          else
            _part('mouth', 83.9, 97, 13, 4),
        ],
      ),
    );
  }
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
