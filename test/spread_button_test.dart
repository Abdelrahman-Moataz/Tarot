import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarot/flip_card.dart';
import 'package:tarot/main.dart';
import 'package:tarot/magician.dart';
import 'package:tarot/models.dart';

List<TarotCard> loadDeck() {
  final raw = File('assets/data/cards.json').readAsStringSync();
  return (jsonDecode(raw) as List)
      .map((e) => TarotCard.fromJson(e as Map<String, dynamic>))
      .toList(growable: false);
}

/// The three-card screen at the phone sizes this app is opened on.
///
/// Two things are pinned here. One tap lays the whole spread: three taps for
/// three cards asked the person to do the same thing three times for one
/// answer. And the read button is measured, not merely found: it once
/// collapsed to a thin empty bar on his phone, so a button without its label
/// or without a tap height fails this test.
void main() {
  final sizes = <String, Size>{
    '360x800': const Size(360, 800),
    '390x844': const Size(390, 844),
    '393x851': const Size(393, 851),
  };

  for (final entry in sizes.entries) {
    testWidgets('one tap lays three cards, and the read button holds up at ${entry.key}',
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
            body: SafeArea(child: SpreadScreen(deck: deck)),
            bottomNavigationBar: TarotNavBar(index: 1, onSelect: (_) {}),
          ),
        ),
      ));
      // The magician and the cards carry continuous animations, so settle by
      // hand rather than waiting for every animation to stop.
      Future<void> settle() async {
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 300));
        }
      }

      await settle();
      expect(find.byKey(const Key('spread-read-button')), findsNothing);

      // One tap on the ball.
      await tester.tap(find.byType(MagicianBall));
      await settle();

      // All three cards, each in its own position.
      for (final position in const ['الماضي', 'الحاضر', 'المستقبل']) {
        expect(find.text(position), findsOneWidget);
      }
      expect(find.byType(CardFace), findsNWidgets(3));

      // The button, with its label, at a real tap height, on screen.
      final button = find.byKey(const Key('spread-read-button'));
      expect(button, findsOneWidget);
      expect(find.text('اقرا التلاتة'), findsOneWidget);
      expect(tester.getSize(button).height, greaterThanOrEqualTo(44));
      expect(tester.getRect(button).bottom, lessThanOrEqualTo(entry.value.height));

      // The three written readings are laid out at full height, not clipped
      // into a strip: this is the state that showed as a row of dots.
      final readings = tester.widgetList<Text>(find.byType(Text))
          .where((t) => (t.data ?? '').length > 120)
          .toList();
      expect(readings.length, 3);
      for (final t in readings) {
        expect(tester.getRect(find.text(t.data!).first).height, greaterThanOrEqualTo(120));
      }

      // The spread is three cards, once: the ball is gone, so there is
      // nothing left to tap for a fourth.
      expect(find.byType(MagicianBall), findsNothing);
      expect(find.byType(CardFace), findsNWidgets(3));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }

  testWidgets('the magician leaves the screen once the three cards are out', (tester) async {
    tester.view.physicalSize = const Size(390, 844) * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final deck = loadDeck();
    await tester.pumpWidget(MaterialApp(
      theme: tarotTheme(),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: SafeArea(child: SpreadScreen(deck: deck))),
      ),
    ));
    Future<void> settle() async {
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    await settle();
    expect(find.byType(MagicianBall), findsOneWidget);
    await tester.tap(find.byType(MagicianBall));
    await settle();
    // He was sitting on the first paragraph of the reading.
    expect(find.byType(MagicianBall), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
