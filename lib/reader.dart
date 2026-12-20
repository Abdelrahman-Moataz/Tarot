import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';

/// One card as the reader needs it: what it is, where it sits, and the reading
/// that is already written for it. The text goes to the model verbatim; the
/// reader is joining three written readings, not re-reading the cards.
class ReaderCard {
  final String position;
  final TarotCard card;
  final bool reversed;

  const ReaderCard({required this.position, required this.card, required this.reversed});

  Map<String, dynamic> toJson() => {
        'position': position,
        'name': card.nameAr,
        'reversed': reversed,
        'text': card.reading(reversed),
      };
}

sealed class ReaderResult {
  const ReaderResult();
}

/// A real reading came back.
class ReaderOk extends ReaderResult {
  final String reading;
  final String provider;
  const ReaderOk(this.reading, this.provider);
}

/// No reading. The screen says so and shows the card texts instead of
/// inventing a paragraph.
class ReaderDown extends ReaderResult {
  final String reason;
  const ReaderDown(this.reason);
}

class Reader {
  /// Set at build time, and only at build time:
  ///   --dart-define=READER_URL=https://<project>.supabase.co/functions/v1/tarot-reading
  ///   --dart-define=READER_KEY=<the project's publishable key>
  /// The key is the publishable one: it is public by design and the function
  /// is the only thing it opens. No provider key ever reaches the app.
  static String endpoint = const String.fromEnvironment('READER_URL', defaultValue: '');
  static String key = const String.fromEnvironment('READER_KEY', defaultValue: '');

  /// Swappable so the tests can run the whole flow without a network.
  static http.Client client = http.Client();
  static Duration timeout = const Duration(seconds: 15);

  static Future<ReaderResult> read({
    required String question,
    required List<ReaderCard> cards,
  }) async {
    if (endpoint.isEmpty) return const ReaderDown('no_endpoint');
    try {
      final res = await client
          .post(
            Uri.parse(endpoint),
            headers: {
              'content-type': 'application/json',
              if (key.isNotEmpty) 'apikey': key,
              if (key.isNotEmpty) 'authorization': 'Bearer $key',
            },
            body: jsonEncode({
              'question': question.trim(),
              'cards': cards.map((c) => c.toJson()).toList(),
            }),
          )
          .timeout(timeout);
      final decoded = jsonDecode(res.body);
      if (decoded is Map<String, dynamic>) {
        final text = (decoded['reading'] as String?)?.trim() ?? '';
        if (decoded['ok'] == true && text.isNotEmpty) {
          return ReaderOk(text, (decoded['provider'] as String?) ?? '');
        }
        return ReaderDown((decoded['reason'] as String?) ?? 'unavailable');
      }
      return const ReaderDown('bad_response');
    } catch (_) {
      return const ReaderDown('unreachable');
    }
  }
}
