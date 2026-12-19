import 'package:flutter_test/flutter_test.dart';
import 'package:tarot/notifications.dart';

void main() {
  test('fires today when the time is still ahead', () {
    final now = DateTime(2026, 12, 19, 8, 0);
    expect(Reminders.nextOccurrence(now, 9, 0), DateTime(2026, 12, 19, 9, 0));
  });

  test('rolls to tomorrow when the time has passed today', () {
    final now = DateTime(2026, 12, 19, 10, 0);
    expect(Reminders.nextOccurrence(now, 9, 0), DateTime(2026, 12, 20, 9, 0));
  });

  test('a drawn card pushes the reminder to tomorrow even if the time is ahead', () {
    final now = DateTime(2026, 12, 19, 8, 0);
    expect(
      Reminders.nextOccurrence(now, 9, 0, fromTomorrow: true),
      DateTime(2026, 12, 20, 9, 0),
    );
  });

  test('a time exactly now goes to tomorrow rather than firing immediately', () {
    final now = DateTime(2026, 12, 19, 9, 0);
    expect(Reminders.nextOccurrence(now, 9, 0), DateTime(2026, 12, 20, 9, 0));
  });

  test('crosses a month boundary correctly', () {
    final now = DateTime(2026, 12, 31, 23, 0);
    expect(Reminders.nextOccurrence(now, 22, 0), DateTime(2027, 1, 1, 22, 0));
  });
}
