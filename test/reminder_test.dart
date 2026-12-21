import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarot/notifications.dart';
import 'package:timezone/timezone.dart' as tz;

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

  // The fallback used to look up a name it built as "Etc/GMT+02", which is not
  // in the timezone database: the lookup threw, and the throw escaped into the
  // daily screen's reminder row. The zone is built now, so it cannot fail.
  test('the fixed-offset fallback builds a usable zone for any offset', () {
    for (final hours in [-5, 0, 2, 5.5]) {
      final offset = Duration(minutes: (hours * 60).round());
      final loc = Reminders.locationForOffset(offset);
      final now = DateTime.now().millisecondsSinceEpoch;
      expect(loc.timeZone(now).offset, offset);
      expect(() => tz.setLocalLocation(loc), returnsNormally);
    }
  });

  test('the reminder is scheduled inexactly, so it needs no special access', () {
    expect(Reminders.scheduleMode, AndroidScheduleMode.inexactAllowWhileIdle);
  });
}
