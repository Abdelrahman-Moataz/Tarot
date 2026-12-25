import 'package:flutter_test/flutter_test.dart';
import 'package:tarot/models.dart';
import 'package:tarot/share_reading.dart';

TarotCard card(String id, String name, String up, String rev) => TarotCard(
      id: id, number: 0, arcana: 'major', suit: null,
      nameAr: name, nameEn: id, themesAr: const ['اختبار'],
      uprightAr: up, reversedAr: rev,
    );

void main() {
  final cups = card('cups-07', 'سبعة الكؤوس', 'قراءة طالعة للكؤوس', 'قراءة مقلوبة للكؤوس');
  final fool = card('major-00', 'الأحمق', 'قراءة طالعة للأحمق', 'قراءة مقلوبة للأحمق');
  final wands = card('wands-04', 'أربعة العصي', 'قراءة طالعة للعصي', 'قراءة مقلوبة للعصي');
  final at = DateTime(2026, 12, 25);

  test('one card carries the card, its reading and where it came from', () {
    final text = ReadingShare.card(card: cups, reversed: true, position: 'الماضي', at: at);
    expect(text, contains('٢٥ ديسمبر ٢٠٢٦'));
    expect(text, contains('الماضي · سبعة الكؤوس (مقلوب)'));
    expect(text, contains('قراءة مقلوبة للكؤوس'));
    expect(text, contains(ReadingShare.site));
  });

  test('the spread carries all three cards and the joined reading', () {
    final text = ReadingShare.spread(
      cards: [cups, fool, wands],
      reversed: [true, false, false],
      positions: ['الماضي', 'الحاضر', 'المستقبل'],
      joined: 'قراءة واحدة مربوطة.',
      at: at,
    );
    expect(text, contains('الماضي · سبعة الكؤوس (مقلوب)'));
    expect(text, contains('الحاضر · الأحمق'));
    expect(text, contains('المستقبل · أربعة العصي'));
    expect(text, contains('قراءة طالعة للأحمق'));
    expect(text, contains('القراءة الكاملة:'));
    expect(text, contains('قراءة واحدة مربوطة.'));
  });

  test('without a joined reading the text does not pretend there is one', () {
    final text = ReadingShare.spread(
      cards: [cups, fool, wands],
      reversed: [true, false, false],
      positions: ['الماضي', 'الحاضر', 'المستقبل'],
      at: at,
    );
    expect(text, isNot(contains('القراءة الكاملة')));
    expect(text, contains('قراءة طالعة للعصي'));
  });
}
