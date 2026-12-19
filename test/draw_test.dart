import 'package:flutter_test/flutter_test.dart';
import 'package:tarot/draw.dart';
import 'package:tarot/models.dart';

TarotCard c(String id) => TarotCard(
      id: id, number: 0, arcana: 'major', suit: null,
      nameAr: id, nameEn: id, themesAr: const [],
      uprightAr: 'u', reversedAr: 'r',
    );

void main() {
  final deck = List<TarotCard>.generate(78, (i) => c('card-$i'));

  test('daily card is stable for a date and changes the next day', () {
    final a = DailyDraw.draw(deck, DateTime(2026, 12, 19, 8));
    final b = DailyDraw.draw(deck, DateTime(2026, 12, 19, 23, 59));
    final next = DailyDraw.draw(deck, DateTime(2026, 12, 20, 0, 1));
    expect(a.card.id, b.card.id, reason: 'same day, same card');
    expect(a.reversed, b.reversed, reason: 'same day, same orientation');
    expect(next.card.id, isNot(a.card.id), reason: 'next day, different card');
  });

  test('daily draw spreads across the deck rather than repeating', () {
    final seen = <String>{};
    for (var d = 1; d <= 60; d++) {
      seen.add(DailyDraw.draw(deck, DateTime(2026, 1, 1).add(Duration(days: d))).card.id);
    }
    expect(seen.length, greaterThan(40));
  });

  test('a spread lays distinct cards with their own orientation', () {
    for (var i = 0; i < 40; i++) {
      final spread = Spread.lay(deck, 3);
      expect(spread.length, 3);
      expect(spread.map((e) => e.card.id).toSet().length, 3);
    }
    final reversed = <bool>[];
    for (var i = 0; i < 400; i++) {
      reversed.addAll(Spread.lay(deck, 3).map((e) => e.reversed));
    }
    final ratio = reversed.where((r) => r).length / reversed.length;
    expect(ratio, inInclusiveRange(0.2, 0.45));
  });
}
