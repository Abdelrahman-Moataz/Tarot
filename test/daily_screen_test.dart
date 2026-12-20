import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tarot/draw.dart';
import 'package:tarot/main.dart';
import 'package:tarot/models.dart';

TarotCard card(String id, String name) => TarotCard(
      id: id, number: 0, arcana: 'major', suit: null,
      nameAr: name, nameEn: id, themesAr: const ['اختبار'],
      uprightAr: 'قراءة طالعة', reversedAr: 'قراءة مقلوبة',
    );

void main() {
  void tallSurface(WidgetTester tester) {
    // A tall surface so the whole daily screen is laid out and findable.
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  final deck = [card('a', 'الأحمق'), card('b', 'الساحر'), card('c', 'العالم')];

  testWidgets('card stays face down until turned, then the reading shows', (tester) async {
    tallSurface(tester);
    SharedPreferences.setMockInitialValues({'reminder_prompted': true});
    await tester.pumpWidget(MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: DailyScreen(deck: deck)),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('اقلب الكارت'), findsOneWidget);
    expect(find.text('قراءة طالعة'), findsNothing);
    expect(find.text('قراءة مقلوبة'), findsNothing);

    await tester.tap(find.text('اقلب الكارت'));
    await tester.pumpAndSettle();

    final today = DailyDraw.draw(deck, DateTime.now());
    expect(find.text('اقلب الكارت'), findsNothing);
    // the reading lives on its own screen now: the card offers the way in
    expect(find.text('اقرا القراءة'), findsOneWidget);
    expect(find.text(today.reversed ? 'قراءة مقلوبة' : 'قراءة طالعة'), findsNothing);

    await tester.tap(find.text('اقرا القراءة'));
    await tester.pumpAndSettle();
    expect(find.text(today.card.nameAr), findsWidgets);
    expect(find.text(today.reversed ? 'قراءة مقلوبة' : 'قراءة طالعة'), findsOneWidget);
  });

  testWidgets('a card already drawn today opens revealed, with no way to redraw', (tester) async {
    tallSurface(tester);
    final today = DailyDraw.draw(deck, DateTime.now());
    SharedPreferences.setMockInitialValues({
      'reminder_prompted': true,
      'daily_drawn_${DailyDraw.dateKey(DateTime.now())}': true,
    });

    await tester.pumpWidget(MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: DailyScreen(deck: deck)),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('اقلب الكارت'), findsNothing);
    expect(find.text('اقرا القراءة'), findsOneWidget);
    expect(find.textContaining('كارت واحد بس في اليوم'), findsOneWidget);
  });
}
