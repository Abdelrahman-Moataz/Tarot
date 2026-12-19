import 'dart:math';

import 'models.dart';

/// A card as it came out of the deck: which card, and whether it landed reversed.
class DrawnCard {
  final TarotCard card;
  final bool reversed;
  const DrawnCard(this.card, this.reversed);
}

/// The daily card is a function of the calendar date, never of a random draw.
/// Same date, same card, on every device and after a reinstall; a new date, a
/// new card. This is what makes one card a day mean one card a day.
class DailyDraw {
  static String dateKey(DateTime local) =>
      '${local.year.toString().padLeft(4, '0')}-'
      '${local.month.toString().padLeft(2, '0')}-'
      '${local.day.toString().padLeft(2, '0')}';

  /// FNV-1a over the date string, so the mapping is stable and evenly spread.
  static int _hash(String s) {
    var h = 0x811c9dc5;
    for (final code in s.codeUnits) {
      h ^= code;
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    return h;
  }

  static DrawnCard draw(List<TarotCard> deck, DateTime local) {
    final key = dateKey(local);
    final h = _hash(key);
    final index = h % deck.length;
    // Orientation also comes from the date, so the card cannot be re-rolled
    // by reopening the app; roughly one in three lands reversed.
    final reversed = (h ~/ 7) % 3 == 0;
    return DrawnCard(deck[index], reversed);
  }
}

/// A spread is shuffled from a secure random source at the moment it is laid,
/// and every card carries its own orientation from that same shuffle. Once
/// dealt it is fixed: there is no setting and no redraw.
class Spread {
  static const double reversedChance = 0.32;

  static List<DrawnCard> lay(List<TarotCard> deck, int count) {
    final random = Random.secure();
    final indices = List<int>.generate(deck.length, (i) => i)..shuffle(random);
    return List<DrawnCard>.generate(count, (i) {
      final card = deck[indices[i]];
      final reversed = random.nextDouble() < reversedChance;
      return DrawnCard(card, reversed);
    });
  }

  static const List<String> positions = ['الماضي', 'الحاضر', 'المستقبل'];
}
