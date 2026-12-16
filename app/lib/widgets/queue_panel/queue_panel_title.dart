import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/queue.dart';
import '../../models/queue_group.dart';
import '../../services/group_service.dart';
import '../../services/queue_service.dart';
import '../../theme/qio_palette.dart';
import '../../theme/qio_text_styles.dart';
import '../shell/status_lamp.dart';
import 'status_message_dialog.dart';

class QueuePanelTitle extends StatefulWidget {
  const QueuePanelTitle({
    super.key,
    required this.queueId,
    required this.queueName,
    required this.queues,
    this.isOwner = false,
    this.groups,
    this.onStatus,
  });

  final String queueId;
  final String queueName;
  final QueueService queues;
  final bool isOwner;
  final GroupService? groups;
  final void Function(QueueStatus, StatusChange?)? onStatus;

  @override
  State<QueuePanelTitle> createState() => _QueuePanelTitleState();
}

class _QueuePanelTitleState extends State<QueuePanelTitle> {
  late final Stream<Queue> _queue = widget.queues.watchQueue(widget.queueId);
  Stream<List<QueueGroup>>? _groups;

  @override
  void initState() {
    super.initState();
    if (!widget.isOwner) return;
    try {
      _groups = (widget.groups ?? GroupService.instance).watchGroups();
    } catch (_) {
      _groups = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.qio;
    return StreamBuilder<Queue>(
      stream: _queue,
      builder: (context, snap) {
        final queue = snap.data;
        final status = queue?.status ?? QueueStatus.open;
        final onStatus = widget.onStatus;
        final signal = StatusSignal(status: status);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              queue?.name ?? widget.queueName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
              style: context.qioText.heading3.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
            Row(
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 160),
                  child: widget.isOwner && onStatus != null
                      ? InkWell(
                          key: const ValueKey('panel-status'),
                          borderRadius: BorderRadius.circular(8),
                          onTap: () =>
                              showQueueStatusSheet(context, status, onStatus),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 28),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(child: signal),
                                  Icon(
                                    Icons.expand_more,
                                    size: 16,
                                    color: p.textSecondary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: signal,
                        ),
                ),
                if (_groups != null && queue?.groupId != null)
                  Flexible(
                    child: _GroupName(
                      stream: _groups!,
                      groupId: queue!.groupId!,
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _GroupName extends StatelessWidget {
  const _GroupName({required this.stream, required this.groupId});

  final Stream<List<QueueGroup>> stream;
  final String groupId;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<QueueGroup>>(
      stream: stream,
      builder: (context, snap) {
        final groups = snap.data;
        if (snap.hasError || groups == null) return const SizedBox.shrink();
        final match = groups.where((g) => g.id == groupId);
        if (match.isEmpty) return const SizedBox.shrink();
        return Text(
          '  ·  ${match.first.name}',
          key: const ValueKey('panel-group-name'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.qioText.label.copyWith(
            color: context.qio.textSecondary,
          ),
        );
      },
    );
  }
}

Future<void> showQueueStatusSheet(
  BuildContext context,
  QueueStatus current,
  void Function(QueueStatus, StatusChange?) onStatus,
) async {
  final l10n = AppLocalizations.of(context);
  final target = await showModalBottomSheet<QueueStatus>(
    context: context,
    showDragHandle: true,
    backgroundColor: context.qio.cell,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheet) {
      final p = sheet.qio;
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                l10n.queueStatusSheetTitle,
                style: sheet.qioText.heading3.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
            ),
            for (final s in QueueStatus.values)
              ListTile(
                key: ValueKey('status-option-${s.name}'),
                minTileHeight: 56,
                selected: s == current,
                selectedTileColor: p.selectedTint,
                leading: SizedBox(
                  width: 24,
                  child: Center(child: StatusLamp(status: s, size: 14)),
                ),
                title: Text(
                  s == QueueStatus.open && current != QueueStatus.open
                      ? l10n.reopen
                      : s.label(l10n),
                  style: sheet.qioText.bodyMedium.copyWith(
                    fontSize: 15,
                    color: p.textPrimary,
                  ),
                ),
                trailing: s == current ? Icon(Icons.check, color: p.lit) : null,
                onTap: () => Navigator.of(sheet).pop(s),
              ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
  if (target == null || target == current || !context.mounted) return;
  if (target == QueueStatus.open) {
    onStatus(target, null);
    return;
  }
  final change = await showStatusMessageDialog(context, target);
  if (change != null) onStatus(target, change);
}
