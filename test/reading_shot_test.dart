import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarot/models.dart';
import 'package:tarot/reading_screen.dart';
import 'package:tarot/style.dart';

List<TarotCard> loadDeck() {
  final raw = File('assets/data/cards.json').readAsStringSync();
  return (jsonDecode(raw) as List)
      .map((e) => TarotCard.fromJson(e as Map<String, dynamic>))
      .toList(growable: false);
}

Future<void> loadFonts() async {
  final loader = FontLoader('Tajawal');
  for (final path in ['assets/fonts/Tajawal-Regular.ttf', 'assets/fonts/Tajawal-Bold.ttf']) {
    loader.addFont(Future.value(ByteData.view(File(path).readAsBytesSync().buffer)));
  }
  await loader.load();
  final icons = FontLoader('MaterialIcons');
  final root = Platform.environment['FLUTTER_ROOT'] ?? '${Platform.environment['HOME']}/flutter';
  final f = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (f.existsSync()) {
    icons.addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
    await icons.load();
  }
}

void main() {
  final shots = [
    ['wands-04', false, 'wands_upright'],
    ['cups-07', true, 'cups_reversed'],
    ['major-00', false, 'major'],
  ];
  for (final s in shots) {
    testWidgets('reading ${s[2]}', (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await loadFonts();
      final deck = loadDeck();
      final card = deck.firstWhere((c) => c.id == s[0]);
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'Tajawal', scaffoldBackgroundColor: night, useMaterial3: true),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: ReadingScreen(card: card, reversed: s[1] as bool),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.runAsync(() async {
        await precacheImage(
            AssetImage(card.assetPath()), tester.element(find.byType(ReadingScreen)));
      });
      // Two frames after the precache: the decode can land between the pump
      // and the screenshot, which made this golden flaky.
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));
      await expectLater(
          find.byType(ReadingScreen), matchesGoldenFile('goldens/reading_${s[2]}.png'));
    });
  }
}
