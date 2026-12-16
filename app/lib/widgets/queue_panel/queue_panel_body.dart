import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/queue.dart';
import '../../models/queue_entry.dart';
import '../../services/queue_service.dart';
import '../../widgets/qio_responsive_body.dart';
import '../shell/glass_bar.dart';
import 'animated_entry_list.dart';
import 'call_board.dart';
import 'goal_risk_banner.dart';
import 'queue_settings_sections.dart';
import 'waiting_tile.dart';

class QueuePanelBody extends StatelessWidget {
  const QueuePanelBody({
    super.key,
    required this.queueId,
    required this.isOwner,
    required this.isMine,
    this.hiddenIds = const {},
    required this.onServed,
    required this.onNoShow,
    required this.onCall,
    required this.onMoveToEnd,
    required this.onRecall,
    this.actionPill,
    this.queues,
  });

  final String queueId;
  final bool isOwner;
  final bool Function(QueueEntry) isMine;
  final Set<String> hiddenIds;
  final void Function(QueueEntry) onServed;
  final void Function(QueueEntry) onNoShow;
  final void Function(QueueEntry) onCall;
  final void Function(QueueEntry) onMoveToEnd;
  final void Function(QueueEntry) onRecall;
  final Widget? actionPill;
  final QueueService? queues;

  @override
  Widget build(BuildContext context) {
    final service = queues ?? QueueService.instance;
    return StreamBuilder<Queue>(
      stream: service.watchQueue(queueId),
      builder: (context, queueSnap) => StreamBuilder<List<QueueEntry>>(
        stream: service.watchEntries(queueId),
        builder: (context, snap) => MinuteTicker(
          builder: (context) =>
              _layout(context, service, queueSnap.data, snap.data ?? const []),
        ),
      ),
    );
  }

  Widget _layout(
    BuildContext context,
    QueueService service,
    Queue? queue,
    List<QueueEntry> all,
  ) {
    final l10n = AppLocalizations.of(context);
    final status = queue?.status ?? QueueStatus.open;
    final closed = status == QueueStatus.closed;
    final entries = all.where((e) => !hiddenIds.contains(e.id)).toList();
    final waiting = closed
        ? const <QueueEntry>[]
        : entries.where((e) => e.status == EntryStatus.waiting).toList();
    final called = closed
        ? const <QueueEntry>[]
        : entries.where((e) => e.status == EntryStatus.called).toList();
    final mine = called.where(isMine).toList();
    final others = called.where((e) => !isMine(e)).toList();
    final current = mine.isNotEmpty ? mine.first : null;
    final maxWaiting = queue?.maxWaiting ?? 0;

    final board = CallBoard(
      status: status,
      isOwner: isOwner,
      current: current,
      next: waiting.isEmpty ? null : waiting.first,
      onRecall: current == null ? null : () => onRecall(current),
      footer: closed
          ? null
          : GoalRiskBanner(
              queueId: queueId,
              goals: queue?.goals,
              waiting: waiting.length,
              manualAvgMin: queue?.avgServiceMin ?? 10,
              queues: service,
              onBoard: true,
            ),
    );

    final lists = <Widget>[
      if (others.isNotEmpty) ...[
        SectionHeader(title: l10n.servingByOthers),
        EntryBlock(
          child: Column(
            children: [
              for (final e in others)
                WaitingTile(
                  key: ValueKey('other-${e.id}'),
                  entry: e,
                  called: true,
                  showDivider: e.id != others.last.id,
                  actions: isOwner
                      ? [
                          EntryAction(
                            key: const ValueKey('entry-action-served'),
                            label: l10n.served,
                            icon: Icons.check,
                            onSelected: () => onServed(e),
                          ),
                          EntryAction(
                            key: const ValueKey('entry-action-no-show'),
                            label: l10n.noShow,
                            icon: Icons.person_off_outlined,
                            onSelected: () => onNoShow(e),
                          ),
                        ]
                      : const [],
                ),
            ],
          ),
        ),
      ],
      if (waiting.isNotEmpty) ...[
        SectionHeader(
          title: l10n.upNext,
          count: waiting.length,
          trailing: maxWaiting > 0
              ? l10n.waitingCounter(waiting.length, maxWaiting)
              : null,
        ),
        EntryBlock(
          child: AnimatedEntryList(
            entries: waiting,
            itemBuilder: (context, e) => WaitingTile(
              entry: e,
              showDivider: e.id != waiting.last.id,
              actions: [
                EntryAction(
                  key: const ValueKey('entry-action-call'),
                  label: l10n.callNow,
                  icon: Icons.campaign_outlined,
                  onSelected: () => onCall(e),
                ),
                EntryAction(
                  key: const ValueKey('entry-action-move'),
                  label: l10n.moveToEnd,
                  icon: Icons.low_priority,
                  onSelected: () => onMoveToEnd(e),
                ),
              ],
            ),
          ),
        ),
      ],
    ];

    final pillSpace =
        glassBarHeight +
        glassBarGap +
        MediaQuery.paddingOf(context).bottom +
        16;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (isPanelWide(constraints.maxWidth)) {
          return QioResponsiveBody(
            maxWidth: 1100,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 400,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      board,
                      if (actionPill != null) ...[
                        const SizedBox(height: 12),
                        actionPill!,
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(8, 0, 16, 24),
                    children: lists,
                  ),
                ),
              ],
            ),
          );
        }
        return QioResponsiveBody(
          maxWidth: 600,
          child: ListView(
            padding: EdgeInsets.fromLTRB(16, 8, 16, pillSpace),
            children: [board, ...lists],
          ),
        );
      },
    );
  }
}
