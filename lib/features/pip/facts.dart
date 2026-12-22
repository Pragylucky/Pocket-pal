import 'dart:convert';
import 'dart:math';

import '../../data/ledger_database.dart';

/// IDs are stable across content updates. See docs/FACT_SOURCES.md.
const pipFacts = <String, String>{
  'mercury-solar': 'On Mercury, sunrise to sunrise takes about 176 Earth days. That’s roughly two Mercury years.',
  'mercury-spin': 'Mercury turns once on its axis in about 59 Earth days.',
  'venus-heat': 'Venus beats Mercury for hottest planet, even though Mercury is closer to the Sun.',
  'venus-spin': 'Venus takes about 243 Earth days to spin once. It finishes a trip around the Sun sooner.',
  'mars-sol': 'A Martian solar day is called a sol. A year on Mars lasts nearly 670 sols.',
  'mars-moons':
      'Mars has two potato-shaped moons. Their names are Phobos and Deimos.',
  'mars-tilt':
      'Mars has seasons. Its axis tilts about 25°, close to Earth’s 23.4°.',
  'jupiter-spin': 'Jupiter spins once in just under ten hours. It has the shortest day of any planet in our solar system.',
  'jupiter-clouds': 'Jupiter’s dark cloud stripes are called belts. The lighter ones are zones.',
  'jupiter-tilt':
      'Jupiter’s axis tilts only about 3°, so its seasons are mild.',
  'saturn-air': 'Most of Saturn is just two elements, hydrogen and helium.',
  'saturn-spin': 'Saturn takes about 10.7 hours to spin once. Only Jupiter spins faster among the planets.',
  'saturn-tilt': 'Saturn has seasons too. Its axis tilts nearly 27°.',
  'uranus-roll': 'Uranus looks like it rolls around the Sun on its side. Its axis tilts nearly 98°.',
  'uranus-year': 'One birthday on Uranus would take about 84 Earth years.',
  'uranus-spin': 'Venus and Uranus spin in the opposite direction to most planets in our solar system.',
  'neptune-year':
      'One trip around the Sun takes Neptune about 165 Earth years.',
  'neptune-pluto':
      'Pluto’s oval orbit sometimes brings it closer to the Sun than Neptune.',
  'neptune-triton':
      'Triton orbits Neptune in the opposite direction to the planet’s spin.',
  'earth-water': 'The ocean covers about 71% of Earth’s surface and holds around 97% of its water.',
  'earth-depth':
      'If you averaged the depth of Earth’s ocean, you’d get roughly 3.6 km.',
  'earth-volcano': 'Most volcanoes on Earth are hidden underwater.',
  'earth-field':
      'The solar wind stretches Earth’s magnetic field into a teardrop shape.',
  'earth-rotation': 'Relative to distant stars, Earth completes a turn in just under 24 hours.',
  'discount-stack': 'Two 20% discounts in a row save 36% overall. A ₹100 item falls to ₹80, then ₹64.',
  'discount-return': 'A price that drops 20% needs a 25% rise to get back to where it started.',
  'discount-swap': '16% of ₹25 and 25% of ₹16 both come to ₹4. You can swap the numbers in any percentage like this.',
  'discount-free': 'Buy two, get one free works out to a third off when all three items cost the same.',
  'discount-double': 'An extra 25% of product for the same price cuts the cost per gram by 20%.',
  'discount-half':
      'Half off the second item saves 25% on a pair of equally priced items.',
  'discount-order': 'A ₹50 coupon on ₹500 saves ₹5 more after a 10% discount than it does before it.',
  'discount-rise': 'Raise ₹100 by 10% and then cut it by 10%. You land at ₹99.',
  'discount-cap': 'With 15% off capped at ₹60, the discount stops growing once the bill reaches ₹400.',
  'split-paise': '₹100 split three ways needs one extra paise on one share. Three lots of ₹33.33 leave a paise behind.',
  'split-pizza': 'A 12-inch pizza has 44% more area than a 10-inch pizza. Diameter gets squared in the area formula.',
  'split-five':
      'Five friends can form ten different pairs. Count 4 + 3 + 2 + 1.',
  'split-teams': 'Six friends can split into two unnamed teams of three in ten different ways.',
  'split-chairs': 'Four friends can sit in a row in 24 different orders. Around an unmarked circular table, there are only six.',
  'split-socks': 'With socks in three colours, grabbing four guarantees at least one matching pair.',
  'split-coins': 'There are ten ways to make ₹10 using ₹1, ₹2 and ₹5 coins, if order doesn’t matter.',
  'math-square': 'The first ten odd numbers add up to 100. Each new odd number forms the next border of a square.',
  'math-nines':
      'Every multiple of nine has a digit sum that’s also divisible by nine.',
  'math-ones':
      '111 × 111 makes 12,321. The digits climb and then walk back down.',
  'math-clock': 'The hands of a standard clock line up 11 times in 12 hours.',
  'math-weeks': 'Four weeks make 28 days. A 365-day year has 13 of those blocks and one extra day.',
  'math-minute': 'A million seconds is just under 12 days. A billion seconds is about 31.7 years.',
  'math-paper': 'Fold a sheet perfectly in half ten times and the stack would have 1,024 layers.',
  'math-chess': 'A chessboard holds 204 squares when you count all sizes, including the whole board.',
  'math-calendar': 'Any seven consecutive dates in the same month add up to seven times the middle date.',
  'math-dice': 'Two fair dice have six ways to show a total of seven, but only one way to show twelve.',
  'math-triangle': 'Stack coins in ten rows with one more coin in each row, starting with one. You’ll need 55 coins.',
  'math-zero':
      'A lakh has five zeroes. A crore is a hundred lakhs, with seven zeroes.',
};

class FactDeck {
  FactDeck({Random? random}) : _random = random ?? Random();
  final Random _random;
  final _seen = <String>{};
  String? last;
  static const key = 'pip.facts.v1';

  void restore(String? source) {
    if (source == null) return;
    try {
      final ids = jsonDecode(source);
      if (ids is List) {
        _seen.addAll(ids.whereType<String>().where(pipFacts.containsKey));
        last = _seen.lastOrNull;
      }
    } on FormatException {
      _seen.clear();
    }
  }

  String draw() {
    if (_seen.length == pipFacts.length) _seen.clear();
    final options = pipFacts.keys
        .where((id) => !_seen.contains(id) && id != last)
        .toList();
    final id = options[_random.nextInt(options.length)];
    last = id;
    _seen.add(id);
    return pipFacts[id]!;
  }

  String get snapshot => jsonEncode(_seen.toList());
  Future<void> save() => LedgerDatabase.instance.setSetting(key, snapshot);
}
