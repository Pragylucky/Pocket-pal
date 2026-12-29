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

  test('selected fact topics exhaust their own cards before repeating', () {
    final deck = FactDeck(random: Random(42));
    for (final topic in PipFactTopic.values) {
      final count = pipFacts.keys
          .where((id) => topicForFact(id) == topic)
          .length;
      expect(count, greaterThan(0));
      final shown = <String>{};
      for (var i = 0; i < count; i++) {
        expect(shown.add(deck.draw(topics: {topic})), isTrue);
      }
      final next = FactDeck(random: Random(99))..restore(deck.snapshot);
      expect(pipFacts.values, contains(next.draw(topics: {topic})));
    }
    expect(() => deck.draw(topics: {}), throwsArgumentError);
  });
}
