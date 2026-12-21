import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/queue.dart';
import '../../models/queue_entry.dart';
import '../../models/queue_info.dart';
import '../../services/goal_risk.dart' show estimatedWaitMin;
import '../../services/queue_service.dart';
import '../../widgets/qio_responsive_body.dart';
import '../shell/glass_bar.dart';
import 'sliver_entry_list.dart';
import 'call_board.dart';
import 'goal_risk_banner.dart';
import 'queue_settings_sections.dart';
import '../../services/wait_text.dart';
import 'waiting_tile.dart';

const double panelMaxWidth = 1100;
const double panelBoardWidth = 400;

class QueuePanelBody extends StatefulWidget {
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
  State<QueuePanelBody> createState() => _QueuePanelBodyState();
}

class _QueuePanelBodyState extends State<QueuePanelBody> {
  late QueueService _service;
  late Stream<Queue> _queue;
  late Stream<List<QueueEntry>> _entries;
  late Stream<int?> _serving;
  late Stream<double?> _avgAuto;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(QueuePanelBody old) {
    super.didUpdateWidget(old);
    if (old.queueId != widget.queueId || old.queues != widget.queues) {
      _subscribe();
    }
  }

  void _subscribe() {
    _service = widget.queues ?? QueueService.instance;
    _queue = _service.watchQueue(widget.queueId);
    _entries = _service.watchEntries(widget.queueId);
    _serving = _service.watchServing(widget.queueId);
    _avgAuto = _service.watchAvgServiceMinAuto(widget.queueId);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Queue>(
      stream: _queue,
      builder: (context, queueSnap) => StreamBuilder<List<QueueEntry>>(
        stream: _entries,
        builder: (context, snap) => StreamBuilder<int?>(
          stream: _serving,
          builder: (context, servingSnap) => StreamBuilder<double?>(
            stream: _avgAuto,
            builder: (context, avgSnap) => MinuteTicker(
              builder: (context) => _layout(
                context,
                _service,
                queueSnap.data,
                snap.data ?? const [],
                servingSnap.data,
                avgSnap.data,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _layout(
    BuildContext context,
    QueueService service,
    Queue? queue,
    List<QueueEntry> all,
    int? serving,
    double? avgAuto,
  ) {
    final l10n = AppLocalizations.of(context);
    final status = queue?.status ?? QueueStatus.open;
    final closed = status == QueueStatus.closed;
    final entries = all.where((e) => !widget.hiddenIds.contains(e.id)).toList();
    final waiting = closed
        ? const <QueueEntry>[]
        : entries.where((e) => e.status == EntryStatus.waiting).toList();
    final called = closed
        ? const <QueueEntry>[]
        : entries.where((e) => e.status == EntryStatus.called).toList();
    final mine = called.where(widget.isMine).toList();
    final others = called.where((e) => !widget.isMine(e)).toList();
    final current = mine.isNotEmpty ? mine.first : null;
    final maxWaiting = queue?.maxWaiting ?? 0;

    final board = CallBoard(
      status: status,
      isOwner: widget.isOwner,
      current: current,
      next: waiting.isEmpty ? null : waiting.first,
      serving: serving,
      onRecall: current == null ? null : () => widget.onRecall(current),
      footer: closed
          ? null
          : GoalRiskBanner(
              queueId: widget.queueId,
              goals: queue?.goals,
              waiting: waiting.length,
              manualAvgMin: queue?.avgServiceMin ?? defaultAvgServiceMin,
              queues: service,
              onBoard: true,
            ),
    );

    final estimateMin = waiting.isEmpty || queue?.isScheduled == true
        ? null
        : estimatedWaitMin(
            waiting.length,
            auto: avgAuto,
            manual: queue?.avgServiceMin,
          );
    final headerTrailing = [
      if (maxWaiting > 0) l10n.waitingCounter(waiting.length, maxWaiting),
      if (estimateMin != null)
        l10n.waitEstimate(durationText(l10n, estimateMin)),
    ].join(' · ');

    final slivers = <Widget>[
      if (others.isNotEmpty) ...[
        SliverToBoxAdapter(child: SectionHeader(title: l10n.servingByOthers)),
        SliverToBoxAdapter(
          child: EntryBlock(
            child: Column(
              children: [
                for (final e in others)
                  WaitingTile(
                    key: ValueKey('other-${e.id}'),
                    entry: e,
                    called: true,
                    showDivider: e.id != others.last.id,
                    actions: widget.isOwner
                        ? [
                            EntryAction(
                              key: const ValueKey('entry-action-served'),
                              label: l10n.served,
                              icon: Icons.check,
                              onSelected: () => widget.onServed(e),
                            ),
                            EntryAction(
                              key: const ValueKey('entry-action-no-show'),
                              label: l10n.noShow,
                              icon: Icons.person_off_outlined,
                              onSelected: () => widget.onNoShow(e),
                            ),
                          ]
                        : const [],
                  ),
              ],
            ),
          ),
        ),
      ],
      if (!closed)
        SliverToBoxAdapter(
          child: SectionHeader(
            title: l10n.upNext,
            count: waiting.length,
            trailing: headerTrailing.isEmpty ? null : headerTrailing,
          ),
        ),
      if (waiting.isNotEmpty)
        SliverEntryList(
          entries: waiting,
          itemBuilder: (context, e) => WaitingTile(
            entry: e,
            showDivider: e.id != waiting.last.id,
            actions: [
              EntryAction(
                key: const ValueKey('entry-action-call'),
                label: l10n.callNow,
                icon: Icons.campaign_outlined,
                onSelected: () => widget.onCall(e),
              ),
              EntryAction(
                key: const ValueKey('entry-action-move'),
                label: l10n.moveToEnd,
                icon: Icons.low_priority,
                onSelected: () => widget.onMoveToEnd(e),
              ),
            ],
          ),
        ),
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
            maxWidth: panelMaxWidth,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: panelBoardWidth,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      board,
                      if (widget.actionPill != null) ...[
                        const SizedBox(height: 12),
                        widget.actionPill!,
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(8, 0, 16, 24),
                        sliver: SliverMainAxisGroup(slivers: slivers),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
        return QioResponsiveBody(
          maxWidth: 600,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, pillSpace),
                sliver: SliverMainAxisGroup(
                  slivers: [
                    SliverToBoxAdapter(child: board),
                    ...slivers,
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
