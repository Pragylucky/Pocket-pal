import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pal/features/pip/facts.dart';

void main() {
  test('Pip exhausts the deck across visits before repeating a fact', () {
    final shown = <String>{};
    String? snapshot;
    String? previous;
    for (var i = 0; i < pipFacts.length; i++) {
      final deck = FactDeck(random: Random(i))..restore(snapshot);
      previous = deck.draw();
      expect(shown.add(previous), isTrue);
      snapshot = deck.snapshot;
    }
    final next = FactDeck()..restore(snapshot);
    expect(next.draw(), isNot(previous));
  });
}
