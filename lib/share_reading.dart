import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import 'models.dart';

/// The reading as words someone can send on.
///
/// A tarot reading is something people pass to each other, so the text has to
/// stand on its own outside the app: the date, the card or the three cards with
/// what each one says, and the joined reading when the reader answered. No
/// markup, no emoji, nothing that only makes sense inside the screen.
class ReadingShare {
  static const String site = 'https://abdelrahman-moataz.github.io/Tarot/';

  static const List<String> _months = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];

  /// Egyptian Arabic keeps its own digits; the app already writes numbers that
  /// way, so the shared text does too.
  static String digits(String input) {
    const western = '0123456789';
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    return input.split('').map((ch) {
      final i = western.indexOf(ch);
      return i == -1 ? ch : arabic[i];
    }).join();
  }

  static String dateLine(DateTime at) =>
      '${digits(at.day.toString())} ${_months[at.month - 1]} ${digits(at.year.toString())}';

  static String _head(DateTime at) => 'تاروت · ${dateLine(at)}';

  static String _foot() => '— من تطبيق تاروت\n$site';

  /// One card, with its own reading.
  static String card({
    required TarotCard card,
    required bool reversed,
    String? position,
    DateTime? at,
  }) {
    final when = at ?? DateTime.now();
    final name = position == null ? card.nameAr : '$position · ${card.nameAr}';
    return [
      _head(when),
      '',
      '$name${reversed ? ' (مقلوب)' : ''}',
      card.reading(reversed),
      '',
      _foot(),
    ].join('\n');
  }

  /// The three cards, each with its own reading, and the joined reading when
  /// the reader gave one. When it did not, the three readings are the whole
  /// thing and the text does not pretend otherwise.
  static String spread({
    required List<TarotCard> cards,
    required List<bool> reversed,
    required List<String> positions,
    String? joined,
    DateTime? at,
  }) {
    final when = at ?? DateTime.now();
    final lines = <String>[_head(when), ''];
    for (var i = 0; i < cards.length; i++) {
      final name = i < positions.length ? '${positions[i]} · ${cards[i].nameAr}' : cards[i].nameAr;
      lines.add('$name${reversed[i] ? ' (مقلوب)' : ''}');
      lines.add(cards[i].reading(reversed[i]));
      lines.add('');
    }
    final j = (joined ?? '').trim();
    if (j.isNotEmpty) {
      lines.add('القراءة الكاملة:');
      lines.add(j);
      lines.add('');
    }
    lines.add(_foot());
    return lines.join('\n');
  }

  /// Hand the words to whatever the phone shares with. On the web there is no
  /// share sheet unless the browser has one, and a silent failure would look
  /// like nothing happened, so the text lands on the clipboard instead and the
  /// screen says so.
  static Future<void> send(BuildContext context, String text, {String? subject}) async {
    try {
      await SharePlus.instance.share(ShareParams(text: text, subject: subject));
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('القراءة اتنقلت. الصقها في أي مكان تحبه.')),
        );
      }
    }
  }
}
