import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarot/main.dart';
import 'package:tarot/models.dart';

List<TarotCard> loadDeck() {
  final raw = File('assets/data/cards.json').readAsStringSync();
  return (jsonDecode(raw) as List)
      .map((e) => TarotCard.fromJson(e as Map<String, dynamic>))
      .toList(growable: false);
}

/// The read button on the three-card screen, at the phone sizes this app is
/// opened on.
///
/// This is the test the collapsed button needed: it measures the button's
/// height and looks for its label, so a button squeezed into a thin bar fails
/// here instead of only on someone's phone. Existence alone was never enough.
void main() {
  final sizes = <String, Size>{
    '360x800': const Size(360, 800),
    '390x844': const Size(390, 844),
    '393x851': const Size(393, 851),
  };

  for (final entry in sizes.entries) {
    testWidgets('the read button keeps its height and its label at ${entry.key}',
        (tester) async {
      tester.view.physicalSize = entry.value * 2;
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      final deck = loadDeck();
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: tarotTheme(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: SafeArea(child: SpreadScreen(deck: deck, autoLay: true)),
            bottomNavigationBar: TarotNavBar(index: 1, onSelect: (_) {}),
          ),
        ),
      ));
      // The magician and the cards carry continuous animations, so settle by
      // hand rather than waiting for every animation to stop.
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }

      final button = find.byKey(const Key('spread-read-button'));
      expect(button, findsOneWidget);

      // The label is laid out, not clipped away.
      expect(find.text('اقرا التلاتة'), findsOneWidget);

      // A real tap target, not a thin bar.
      expect(tester.getSize(button).height, greaterThanOrEqualTo(44));

      // The button sits right under the cards, with no dead space between
      // them: 18pt of breathing room plus the reading block's status line.
      final lastPosition = tester.getRect(find.text('المستقبل'));
      final status = tester.getRect(find.textContaining('القراءة الكاملة').first);
      final gap = status.top - lastPosition.bottom;
      expect(gap, lessThanOrEqualTo(60));
      expect(gap, greaterThanOrEqualTo(0));

      // And the button is on screen, not pushed below the fold.
      expect(tester.getRect(button).bottom, lessThanOrEqualTo(entry.value.height));

      // The three written readings are laid out at full height, not clipped
      // into a strip: this is the state that showed as a row of dots.
      final readings = tester.widgetList<Text>(find.byType(Text))
          .where((t) => (t.data ?? '').length > 120)
          .toList();
      expect(readings.length, 3);
      for (final t in readings) {
        // Full height, not squeezed into a strip of a few pixels.
        expect(tester.getRect(find.text(t.data!).first).height, greaterThanOrEqualTo(120));
      }
      // The page scrolls, so the first reading has to be on screen at rest.
      expect(tester.getRect(find.text(readings.first.data!).first).top, lessThan(entry.value.height));

      // The magician's ball breathes on a loop; stop it before teardown.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }
}
