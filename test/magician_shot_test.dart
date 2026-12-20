import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarot/magician.dart';
import 'package:tarot/style.dart';

Future<void> _loadFonts() async {
  final loader = FontLoader('Tajawal');
  for (final path in ['assets/fonts/Tajawal-Regular.ttf', 'assets/fonts/Tajawal-Bold.ttf']) {
    final bytes = File(path).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

void main() {
  for (final d in [0.0, 0.55, 1.0]) {
    testWidgets('magician draw $d', (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 300 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await _loadFonts();
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'Tajawal', scaffoldBackgroundColor: night),
        home: Scaffold(
          backgroundColor: night,
          body: Align(
            alignment: Alignment.bottomCenter,
            child: MagicianBall(height: 300, draw: d),
          ),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 800));
      await expectLater(
          find.byType(MagicianBall), matchesGoldenFile('goldens/magician_${d.toStringAsFixed(2)}.png'));
    });
  }
}
