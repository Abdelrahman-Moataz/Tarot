import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tarot/main.dart';
import 'package:tarot/models.dart';
import 'package:tarot/reader.dart';

List<TarotCard> loadDeck() {
  final raw = File('assets/data/cards.json').readAsStringSync();
  return (jsonDecode(raw) as List).map((e) => TarotCard.fromJson(e as Map<String, dynamic>)).toList();
}

Future<void> pumpSpread(WidgetTester tester) async {
  tester.view.physicalSize = const Size(393 * 2, 851 * 2);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(child: SpreadScreen(deck: loadDeck(), autoLay: true)),
        bottomNavigationBar: TarotNavBar(index: 1, onSelect: (_) {}),
      ),
    ),
  ));
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

Future<void> tapRead(WidgetTester tester) async {
  final btn = find.byKey(const Key('spread-read-button'));
  await tester.ensureVisible(btn);
  await tester.pump(const Duration(milliseconds: 200));
  await tester.tap(btn, warnIfMissed: false);
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  testWidgets('a joined reading is shown above the three card readings', (tester) async {
    Reader.endpoint = 'https://example.test/tarot-reading';
    Reader.key = 'test-key';
    Reader.client = MockClient((req) async {
      expect(req.headers['apikey'], 'test-key');
      expect(req.headers['authorization'], 'Bearer test-key');
      return http.Response(
        jsonEncode({'ok': true, 'reading': 'قراءة واحدة مربوطة بالتلاتة.', 'provider': 'gemini'}),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    await pumpSpread(tester);
    await tapRead(tester);
    expect(find.text('القراءة الكاملة'), findsOneWidget);
    expect(find.text('قراءة واحدة مربوطة بالتلاتة.'), findsOneWidget);
    // the three written readings are still there underneath
    expect(tester.widgetList<Text>(find.byType(Text)).where((t) => (t.data ?? '').length > 120).length, 3);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('a failed call says it did not come through, and why', (tester) async {
    Reader.endpoint = 'https://example.test/tarot-reading';
    Reader.key = 'test-key';
    Reader.client = MockClient((req) async => throw const SocketException('no network'));
    await pumpSpread(tester);
    await tapRead(tester);
    expect(find.textContaining('مجتش المرة دي'), findsOneWidget);
    expect(find.textContaining('مش قادر أوصل للسيرفر'), findsOneWidget);
    expect(find.text('حاول تاني'), findsOneWidget);
    expect(find.textContaining('لسه جاية'), findsNothing);
    // and the three written readings are still on the page
    expect(tester.widgetList<Text>(find.byType(Text)).where((t) => (t.data ?? '').length > 120).length, 3);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
