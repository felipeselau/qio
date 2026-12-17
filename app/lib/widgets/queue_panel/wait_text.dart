import '../../l10n/app_localizations.dart';
import '../../models/queue_slot.dart';
import '../../services/wait_format.dart';

String durationText(AppLocalizations l10n, int totalMinutes) {
  final parts = durationParts(totalMinutes);
  if (parts.hours == 0) return l10n.durationMin(parts.minutes);
  return l10n.durationHourMin(
    parts.hours,
    parts.minutes.toString().padLeft(2, '0'),
  );
}

String waitText(AppLocalizations l10n, WaitInfo info, {DateTime? slotStart}) {
  final time = slotStart == null
      ? ''
      : formatSlotStart(slotStart.millisecondsSinceEpoch);
  switch (info.kind) {
    case WaitKind.minutes:
      return l10n.waitingFor(info.minutes);
    case WaitKind.hours:
      final parts = durationParts(info.minutes);
      return l10n.waitingForHours(
        parts.hours,
        parts.minutes.toString().padLeft(2, '0'),
      );
    case WaitKind.sinceDate:
      return l10n.waitingSince(info.date!);
    case WaitKind.slotIn:
      return l10n.waitSlotIn(time, durationText(l10n, info.minutes));
    case WaitKind.slotNow:
      return l10n.waitSlotNow(time);
    case WaitKind.slotLate:
      return l10n.waitSlotLate(time, durationText(l10n, info.minutes));
  }
}
