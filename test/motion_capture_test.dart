import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarot/magician.dart';
import 'package:tarot/main.dart';
import 'package:tarot/models.dart';
import 'package:tarot/style.dart';

/// rootBundle never completes inside `flutter test` here, so the deck is read
/// straight off disk for the capture.
List<TarotCard> loadDeck() {
  final raw = File('assets/data/cards.json').readAsStringSync();
  return (jsonDecode(raw) as List)
      .map((e) => TarotCard.fromJson(e as Map<String, dynamic>))
      .toList(growable: false);
}

Future<void> loadFonts() async {
  final loader = FontLoader('Tajawal');
  for (final path in ['assets/fonts/Tajawal-Regular.ttf', 'assets/fonts/Tajawal-Bold.ttf']) {
    final bytes = File(path).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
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
  testWidgets('capture the draw motion frame by frame', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await loadFonts();
    final deck = loadDeck();
    final dir = Directory('test/goldens/motion');
    if (dir.existsSync()) dir.deleteSync(recursive: true);
    dir.createSync(recursive: true);

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Tajawal', scaffoldBackgroundColor: night, useMaterial3: true),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: SpreadScreen(deck: deck)),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 600));

    var n = 0;
    Future<void> shot() async {
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/motion/f${n.toString().padLeft(3, '0')}.png'));
      n += 1;
    }

    for (var i = 0; i < 4; i++) {
      await shot();
      await tester.pump(const Duration(milliseconds: 33));
    }

    await tester.tap(find.byType(MagicianBall));
    await tester.pump();

    // the draw is 780ms; 33ms steps = 30fps, then hold while it lands
    for (var i = 0; i < 42; i++) {
      await shot();
      await tester.pump(const Duration(milliseconds: 33));
    }
    print('frames: $n');
  }, skip: Platform.environment['CAPTURE'] == null);
}
