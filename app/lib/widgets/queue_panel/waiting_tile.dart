import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/queue_entry.dart';
import '../../models/queue_slot.dart';
import '../../services/phone_call.dart';
import '../../services/wait_format.dart';
import '../../theme/qio_palette.dart';
import '../../theme/qio_text_styles.dart';
import 'phone_call_button.dart';
import '../../services/wait_text.dart';

class EntryAction {
  const EntryAction({
    required this.label,
    required this.icon,
    required this.onSelected,
    this.key,
  });

  final String label;
  final IconData icon;
  final VoidCallback onSelected;
  final Key? key;
}

const double entryCellRadius = 14;

class EntryBlock extends StatelessWidget {
  const EntryBlock({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      EntryCell(first: true, last: true, child: child);
}

class EntryCell extends StatelessWidget {
  const EntryCell({
    super.key,
    required this.first,
    required this.last,
    required this.child,
  });

  final bool first;
  final bool last;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const radius = Radius.circular(entryCellRadius);
    return ClipRRect(
      borderRadius: BorderRadius.vertical(
        top: first ? radius : Radius.zero,
        bottom: last ? radius : Radius.zero,
      ),
      child: ColoredBox(color: context.qio.cell, child: child),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.count,
    this.trailing,
  });

  final String title;
  final int? count;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final p = context.qio;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
      child: Semantics(
        header: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.qioText.bodyMedium.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  if (count != null) ...[
                    const SizedBox(width: 8),
                    Text(
                      '$count',
                      style: context.qioText.panelNumberSmall.copyWith(
                        fontSize: 20,
                        color: count! > 0 ? p.lit : p.unlit,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  trailing!,
                  maxLines: 2,
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                  style: context.qioText.label.copyWith(color: p.textSecondary),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class WaitingTile extends StatelessWidget {
  const WaitingTile({
    super.key,
    required this.entry,
    required this.actions,
    this.called = false,
    this.showDivider = true,
    this.launcher,
  });

  final QueueEntry entry;
  final List<EntryAction> actions;
  final bool called;
  final bool showDivider;
  final UrlLauncher? launcher;

  WaitInfo _describe(DateTime now) => called
      ? describeCalled(now: now, calledAt: entry.calledAt)
      : describeWait(
          now: now,
          joinedAt: entry.joinedAt,
          slotStart: entry.slotStart,
        );

  String _meta(AppLocalizations l10n, WaitInfo wait) {
    if (!called) {
      return [
        waitText(l10n, wait, slotStart: entry.slotStart),
        if (entry.manual) l10n.manualBadge,
      ].join(' · ');
    }
    return [
      if (entry.slotStart != null)
        l10n.waitTileSlot(
          formatSlotStart(entry.slotStart!.millisecondsSinceEpoch),
        ),
      calledText(l10n, wait),
      if (entry.manual) l10n.manualBadge,
    ].join(' · ');
  }

  Future<void> _open(BuildContext context) => showEntryActions(
    context,
    entry: entry,
    actions: actions,
    launcher: launcher,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.qio;
    final wait = _describe(DateTime.now());
    final meta = _meta(l10n, wait);
    return Semantics(
      button: true,
      label: '${l10n.ticketSpoken(entry.ticket)}, ${entry.name}, $meta',
      onTapHint: l10n.moreActions,
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey('entry-row-${entry.id}'),
        onTap: () => _open(context),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: showDivider
                ? Border(bottom: BorderSide(color: p.line))
                : null,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 4, 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 44,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        '${entry.ticket}',
                        style: context.qioText.panelNumberSmall.copyWith(
                          color: called ? p.lit : p.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          entry.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.qioText.bodyMedium.copyWith(
                            fontSize: 15,
                            height: 1.25,
                            color: p.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          meta,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.qioText.label.copyWith(
                            color: wait.alert
                                ? p.statusPausedText
                                : p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 40,
                    height: 44,
                    child: Icon(Icons.more_vert, color: p.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showEntryActions(
  BuildContext context, {
  required QueueEntry entry,
  required List<EntryAction> actions,
  UrlLauncher? launcher,
}) {
  final l10n = AppLocalizations.of(context);
  final uri = phoneToTelUri(entry.phone);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: context.qio.cell,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheet) {
      final p = sheet.qio;
      Widget tile(
        String label,
        IconData icon,
        VoidCallback onTap, {
        Key? key,
      }) => ListTile(
        key: key,
        minTileHeight: 56,
        leading: Icon(icon, color: p.textPrimary),
        title: Text(
          label,
          style: sheet.qioText.bodyMedium.copyWith(
            fontSize: 15,
            color: p.textPrimary,
          ),
        ),
        onTap: () {
          Navigator.of(sheet).pop();
          onTap();
        },
      );
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.entryActionsTitle(entry.ticket, entry.name),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: sheet.qioText.heading3.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                  if (uri != null)
                    Text(
                      entry.phone!.trim(),
                      style: sheet.qioText.body.copyWith(
                        color: p.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            for (final a in actions)
              tile(a.label, a.icon, a.onSelected, key: a.key),
            if (uri != null)
              tile(
                l10n.callPersonAction,
                Icons.phone_outlined,
                () => launchPhoneCall(context, uri, launcher: launcher),
                key: const ValueKey('entry-action-phone'),
              ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}
