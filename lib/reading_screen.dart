import 'package:flutter/material.dart';

import 'flip_card.dart';
import 'models.dart';
import 'share_reading.dart';
import 'style.dart';

/// Colour that means something: the suit carries it.
///
/// wands fire, cups water, swords air, pentacles earth, and the major arcana
/// get the app's own gold rather than a fifth suit colour. Every one of these
/// was measured against the night ground before it was used: the lowest is
/// 5.28:1 and the body text sits at 16:1, so colour never has to carry a
/// paragraph.
class SuitColour {
  static const fire = Color(0xFFE2603C); // wands   5.28:1 on night
  static const water = Color(0xFF3FA9C9); // cups   6.83:1
  static const air = Color(0xFF9AA8CC); // swords   7.82:1
  static const earth = Color(0xFF6FB273); // pentacles 7.33:1
  static const major = Color(0xFFD9B23A); // gold   9.17:1

  static Color of(TarotCard card) {
    switch (card.suit) {
      case 'wands':
        return fire;
      case 'cups':
        return water;
      case 'swords':
        return air;
      case 'pentacles':
        return earth;
      default:
        return major;
    }
  }

  // The body ink is the same colour, lifted until it is a tint of it rather
  // than the colour itself: every one of these clears 11:1 on the ground, so
  // three paragraphs of Egyptian Arabic stay comfortable while still reading
  // warm or cool at a glance.
  static const fireInk = Color(0xFFF4C3B5); // 11.77:1
  static const waterInk = Color(0xFFAEDBE8); // 12.45:1
  static const airInk = Color(0xFFC4CDE1); // 11.63:1
  static const earthInk = Color(0xFFBEDCC0); // 12.53:1
  static const majorInk = Color(0xFFEFDFAC); // 13.98:1

  static Color inkOf(TarotCard card) {
    switch (card.suit) {
      case 'wands':
        return fireInk;
      case 'cups':
        return waterInk;
      case 'swords':
        return airInk;
      case 'pentacles':
        return earthInk;
      default:
        return majorInk;
    }
  }

  static bool isMajor(TarotCard card) => card.suit == null || card.suit == 'major';
}

/// The reading, on its own screen, at a size meant to be read at arm's length.
///
/// Upright and reversed are told apart by shape, not by a word: upright puts the
/// name on the ground under a rule in the suit's colour, reversed fills a band
/// with that colour and cuts the name out of it. The art is turned upside down
/// either way, so the two read differently at a glance from across the room.
class ReadingScreen extends StatelessWidget {
  final TarotCard card;
  final bool reversed;
  final String? position;

  const ReadingScreen({super.key, required this.card, required this.reversed, this.position});

  @override
  Widget build(BuildContext context) {
    final accent = SuitColour.of(card);
    final major = SuitColour.isMajor(card);
    final paragraphs = card.reading(reversed).split('\n\n');

    return Scaffold(
      backgroundColor: night,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 40),
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'قفل',
                  icon: const Icon(Icons.close, color: muted, size: 24),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'ابعت القراءة',
                  icon: const Icon(Icons.ios_share, color: muted, size: 22),
                  onPressed: () => ReadingShare.send(
                    context,
                    ReadingShare.card(card: card, reversed: reversed, position: position),
                    subject: '${card.nameAr} — تاروت',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Center(child: _framed(accent, major)),
            const SizedBox(height: 26),
            _title(accent, major),
            const SizedBox(height: 10),
            Text(
              [card.nameEn, reversed ? 'مقلوب' : 'طالع', card.suitLabel].join(' · '),
              textAlign: (!reversed && major) ? TextAlign.center : TextAlign.start,
              style: const TextStyle(fontSize: 15, color: muted),
            ),
            if (position != null) ...[
              const SizedBox(height: 6),
              Text(position!, style: TextStyle(fontSize: 15, color: accent)),
            ],
            const SizedBox(height: 18),
            const Divider(color: hair, height: 1),
            const SizedBox(height: 22),
            for (final p in paragraphs)
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Text(
                  p,
                  style: TextStyle(fontSize: 19, height: 1.85, color: SuitColour.inkOf(card)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// The card itself, still visible above the reading, held in the suit's
  /// colour: a single line for a suit, a double line for a major, and a
  /// heavier line with a glow when the card is reversed.
  Widget _framed(Color accent, bool major) {
    final card = CardFace(card: this.card, reversed: reversed, width: 168);
    final frame = Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent, width: reversed ? 2.2 : 1.2),
        boxShadow: reversed
            ? [BoxShadow(color: accent.withValues(alpha: 0.28), blurRadius: 26, spreadRadius: 2)]
            : null,
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(10), child: card),
    );
    if (!major) return frame;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.55), width: 0.9),
      ),
      child: frame,
    );
  }

  Widget _title(Color accent, bool major) {
    if (reversed) {
      // inverted: the colour becomes the surface and the name is cut out of it
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(12)),
        child: Text(
          card.nameAr,
          style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: night, height: 1.25),
        ),
      );
    }
    final name = Text(
      card.nameAr,
      style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: accent, height: 1.25),
    );
    if (major) {
      // centred, with a rule above and below: a different shape from a suit
      return Column(
        children: [
          Container(width: 44, height: 1.4, color: accent.withValues(alpha: 0.7)),
          const SizedBox(height: 10),
          name,
          const SizedBox(height: 10),
          Container(width: 44, height: 1.4, color: accent.withValues(alpha: 0.7)),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        name,
        const SizedBox(height: 10),
        Container(width: 56, height: 3, color: accent),
      ],
    );
  }
}

/// The way into the reading, wherever a card is shown.
class ReadButton extends StatelessWidget {
  final TarotCard card;
  final bool reversed;
  final String? position;
  final String label;

  const ReadButton({
    super.key,
    required this.card,
    required this.reversed,
    this.position,
    this.label = 'اقرا القراءة',
  });

  @override
  Widget build(BuildContext context) {
    final accent = SuitColour.of(card);
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: accent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ReadingScreen(card: card, reversed: reversed, position: position),
            ),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: accent.withValues(alpha: 0.55)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(label,
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: accent)),
                const SizedBox(width: 8),
                Icon(Icons.chevron_left, color: accent, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
