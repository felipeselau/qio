enum WaitKind { minutes, hours, sinceDate, slotIn, slotNow, slotLate }

const Duration slotGrace = Duration(minutes: 15);
const Duration _staleAfter = Duration(hours: 24);

class WaitInfo {
  const WaitInfo(this.kind, {this.minutes = 0, this.date, this.alert = false});

  final WaitKind kind;
  final int minutes;
  final DateTime? date;
  final bool alert;
}

WaitInfo describeWait({
  required DateTime now,
  required DateTime joinedAt,
  DateTime? slotStart,
}) {
  if (slotStart != null) return _describeSlot(now, slotStart);
  final waited = now.difference(joinedAt);
  if (waited >= _staleAfter) {
    return WaitInfo(WaitKind.sinceDate, date: joinedAt, alert: true);
  }
  final minutes = waited.inMinutes < 0 ? 0 : waited.inMinutes;
  return WaitInfo(
    minutes < 60 ? WaitKind.minutes : WaitKind.hours,
    minutes: minutes,
  );
}

WaitInfo _describeSlot(DateTime now, DateTime slotStart) {
  final delta = slotStart.difference(now);
  if (delta.abs() >= _staleAfter) {
    return WaitInfo(WaitKind.sinceDate, date: slotStart, alert: true);
  }
  if (delta > Duration.zero) {
    return WaitInfo(WaitKind.slotIn, minutes: (delta.inSeconds + 59) ~/ 60);
  }
  final late = -delta;
  if (late <= slotGrace) return const WaitInfo(WaitKind.slotNow);
  return WaitInfo(WaitKind.slotLate, minutes: late.inMinutes);
}

({int hours, int minutes}) durationParts(int totalMinutes) =>
    (hours: totalMinutes ~/ 60, minutes: totalMinutes % 60);
