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

/// 78 cards is a long scroll to find one. The suit filters cut it down.
void main() {
  testWidgets('the library filters down to a suit and back to everything', (tester) async {
    tester.view.physicalSize = const Size(390, 844) * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      theme: tarotTheme(),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: SafeArea(child: LibraryScreen(deck: loadDeck()))),
      ),
    ));
    await tester.pumpAndSettle();

    int gridCount() {
      final grid = tester.widget<GridView>(find.byType(GridView));
      final delegate = grid.childrenDelegate as SliverChildBuilderDelegate;
      return delegate.childCount!;
    }

    expect(gridCount(), 78);

    await tester.tap(find.text('الدراهم'));
    await tester.pumpAndSettle();
    expect(gridCount(), 14);

    await tester.tap(find.text('الكبار'));
    await tester.pumpAndSettle();
    expect(gridCount(), 22);

    await tester.tap(find.text('الكل'));
    await tester.pumpAndSettle();
    expect(gridCount(), 78);
  });
}
