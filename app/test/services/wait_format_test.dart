import 'package:flutter_test/flutter_test.dart';
import 'package:qio_app/services/wait_format.dart';

void main() {
  final now = DateTime(2026, 12, 16, 12);

  WaitInfo wait(Duration ago) =>
      describeWait(now: now, joinedAt: now.subtract(ago));

  WaitInfo slot(Duration fromNow) => describeWait(
    now: now,
    joinedAt: now.subtract(const Duration(hours: 3)),
    slotStart: now.add(fromNow),
  );

  group('describeWait without slot', () {
    test('zero and negative clamp to just joined minutes', () {
      expect(wait(Duration.zero).kind, WaitKind.minutes);
      expect(wait(Duration.zero).minutes, 0);
      expect(wait(const Duration(minutes: -5)).minutes, 0);
    });

    test('under an hour is minutes', () {
      final info = wait(const Duration(minutes: 59));
      expect(info.kind, WaitKind.minutes);
      expect(info.minutes, 59);
      expect(info.alert, isFalse);
    });

    test('60 minutes switches to hours', () {
      final info = wait(const Duration(minutes: 60));
      expect(info.kind, WaitKind.hours);
      expect(info.minutes, 60);
    });

    test('just under 24 hours stays in hours', () {
      final info = wait(const Duration(hours: 23, minutes: 59));
      expect(info.kind, WaitKind.hours);
      expect(info.minutes, 1439);
      expect(info.alert, isFalse);
    });

    test('24 hours becomes a dated alert', () {
      final joined = now.subtract(const Duration(hours: 24));
      final info = describeWait(now: now, joinedAt: joined);
      expect(info.kind, WaitKind.sinceDate);
      expect(info.date, joined);
      expect(info.alert, isTrue);
    });

    test('days old tickets are dated alerts', () {
      final info = wait(const Duration(days: 20, minutes: 3));
      expect(info.kind, WaitKind.sinceDate);
      expect(info.alert, isTrue);
    });
  });

  group('describeWait with slot', () {
    test('before the slot counts down', () {
      final info = slot(const Duration(minutes: 15));
      expect(info.kind, WaitKind.slotIn);
      expect(info.minutes, 15);
      expect(info.alert, isFalse);
    });

    test('partial minutes before the slot round up', () {
      final info = slot(const Duration(minutes: 14, seconds: 10));
      expect(info.kind, WaitKind.slotIn);
      expect(info.minutes, 15);
    });

    test('at the start it is now', () {
      expect(slot(Duration.zero).kind, WaitKind.slotNow);
    });

    test('grace window of 15 minutes is still now', () {
      expect(slot(const Duration(minutes: -15)).kind, WaitKind.slotNow);
    });

    test('after grace it is late counted from the start', () {
      final info = slot(const Duration(minutes: -40));
      expect(info.kind, WaitKind.slotLate);
      expect(info.minutes, 40);
      expect(info.alert, isFalse);
    });

    test('just past grace is late', () {
      final info = slot(const Duration(minutes: -15, seconds: -1));
      expect(info.kind, WaitKind.slotLate);
      expect(info.minutes, 15);
    });

    test('more than 24 hours away falls back to a dated alert', () {
      final start = now.subtract(const Duration(hours: 25));
      final info = describeWait(now: now, joinedAt: start, slotStart: start);
      expect(info.kind, WaitKind.sinceDate);
      expect(info.date, start);
      expect(info.alert, isTrue);
    });

    test('a slot more than 24 hours ahead keeps counting down', () {
      final info = slot(const Duration(hours: 25));
      expect(info.kind, WaitKind.slotIn);
      expect(info.minutes, 25 * 60);
      expect(info.alert, isFalse);
    });
  });

  group('durationParts', () {
    test('splits minutes into hours and padded minutes', () {
      expect(durationParts(5), (hours: 0, minutes: 5));
      expect(durationParts(65), (hours: 1, minutes: 5));
      expect(durationParts(120), (hours: 2, minutes: 0));
    });
  });
}
