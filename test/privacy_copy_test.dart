import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarot/info.dart';

/// The privacy note is a promise, and it was false: it said nothing was ever
/// sent anywhere and that the app worked without internet, while the joined
/// reading sends the question and the three card texts to a reading service.
/// This holds the note to what the app actually does.
void main() {
  testWidgets('the privacy note does not deny what the reader sends', (tester) async {
    tester.view.physicalSize = const Size(400, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      home: Directionality(textDirection: TextDirection.rtl, child: const PrivacyScreen()),
    ));
    await tester.pumpAndSettle();

    expect(find.textContaining('مفيش حاجة بتتبعت لحد'), findsNothing);
    expect(find.textContaining('التطبيق شغال من غير إنترنت'), findsNothing);
    expect(find.textContaining('خدمة القراءة'), findsOneWidget);
    expect(find.textContaining('سؤالك'), findsOneWidget);
    // And it still makes the promises that are true.
    expect(find.textContaining('مفيش حساب'), findsWidgets);
    expect(find.textContaining('مفيش إعلانات'), findsWidgets);
  });
}
