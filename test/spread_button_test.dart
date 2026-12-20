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

      // The button sits under the cards, with no dead space between them.
      final lastPosition = tester.getRect(find.text('المستقبل'));
      // 18pt of breathing room plus the label's own line box (which the test
      // font measures generously). The dead space that used to sit here was
      // over 100pt, so this still catches it.
      final gap = tester.getRect(button).top - lastPosition.bottom;
      expect(gap, lessThanOrEqualTo(60));
      expect(gap, greaterThanOrEqualTo(0));

      // And the button is on screen, not pushed below the fold.
      expect(tester.getRect(button).bottom, lessThanOrEqualTo(entry.value.height));

      // The magician's ball breathes on a loop; stop it before teardown.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }
}
