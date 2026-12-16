import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/queue.dart';
import '../../models/queue_entry.dart';
import '../../services/phone_call.dart';
import '../../theme/qio_colors.dart';
import '../../theme/qio_palette.dart';
import '../../theme/qio_text_styles.dart';
import '../../models/queue_slot.dart';
import 'phone_call_button.dart';

const double callBoardNumberHeight = 104;
const Duration _flip = Duration(milliseconds: 220);

class CallBoard extends StatelessWidget {
  const CallBoard({
    super.key,
    required this.status,
    required this.isOwner,
    this.current,
    this.next,
    this.onRecall,
    this.footer,
    this.launcher,
  });

  final QueueStatus status;
  final bool isOwner;
  final QueueEntry? current;
  final QueueEntry? next;
  final VoidCallback? onRecall;
  final Widget? footer;
  final UrlLauncher? launcher;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final closed = status == QueueStatus.closed;
    final called = closed ? null : current;
    final shown = closed ? null : (called ?? next);
    final lit = called != null;
    final now = DateTime.now();

    final label = closed
        ? ''
        : lit
        ? l10n.callingNow
        : l10n.nextTicketLabel;

    final String headline;
    final String meta;
    if (closed) {
      headline = l10n.queueClosedTitle;
      meta = isOwner ? l10n.closedOwnerHint : l10n.closedOperatorHint;
    } else if (shown == null) {
      headline = l10n.nobodyInQueue;
      meta = l10n.nobodyInQueueHint;
    } else {
      headline = shown.name;
      final since = lit ? (shown.calledAt ?? now) : shown.joinedAt;
      final minutes = now.difference(since).inMinutes.clamp(0, 99999);
      meta = [
        lit ? l10n.calledAgo(minutes) : l10n.waitingFor(minutes),
        if (shown.slotStart != null)
          l10n.waitTileSlot(
            formatSlotStart(shown.slotStart!.millisecondsSinceEpoch),
          ),
        if (shown.manual) l10n.manualBadge,
      ].join(' · ');
    }

    final spoken = [
      label,
      if (shown != null) l10n.ticketSpoken(shown.ticket),
      headline,
      meta,
    ].join(', ');

    final hasPhone = called != null && phoneToTelUri(called.phone) != null;

    return Container(
      key: const ValueKey('call-board'),
      padding: const EdgeInsets.fromLTRB(20, 18, 12, 12),
      decoration: BoxDecoration(
        color: QioColors.board,
        borderRadius: BorderRadius.circular(14),
        border: dark ? Border.all(color: context.qio.line) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            liveRegion: true,
            label: spoken,
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: context.qioText.body.copyWith(
                              fontSize: 13,
                              color: QioColors.boardMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (called != null && called.recalls > 0)
                          Text(
                            l10n.calledTimes(called.recalls + 1),
                            style: context.qioText.label.copyWith(
                              color: QioColors.boardMuted,
                            ),
                          ),
                      ],
                    ),
                    if (shown == null)
                      const SizedBox(height: 20)
                    else
                      _BoardNumber(text: '${shown.ticket}', lit: lit),
                    const SizedBox(height: 6),
                    Text(
                      headline,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.qioText.heading3.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: lit
                            ? QioColors.boardText
                            : QioColors.boardText.withValues(alpha: 0.86),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      meta,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.qioText.body.copyWith(
                        fontSize: 13,
                        height: 1.35,
                        color: QioColors.boardMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: shown == null ? 8 : 48),
            child: called == null
                ? (footer ?? const SizedBox.shrink())
                : Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      if (onRecall != null)
                        OutlinedButton.icon(
                          key: const ValueKey('board-recall'),
                          onPressed: onRecall,
                          icon: const Icon(Icons.campaign_outlined, size: 20),
                          label: Text(l10n.callAgain),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: QioColors.boardText,
                            side: const BorderSide(color: QioColors.boardEdge),
                            minimumSize: const Size(48, 48),
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                          ),
                        ),
                      if (hasPhone)
                        PhoneCallButton(
                          phone: called.phone,
                          name: called.name,
                          launcher: launcher,
                          color: QioColors.boardText,
                        ),
                    ],
                  ),
          ),
          if (called != null) ?footer,
        ],
      ),
    );
  }
}

class _BoardNumber extends StatelessWidget {
  const _BoardNumber({required this.text, required this.lit});

  final String text;
  final bool lit;

  @override
  Widget build(BuildContext context) {
    final animate = !MediaQuery.of(context).disableAnimations;
    final duration = animate ? _flip : Duration.zero;
    final key = ValueKey(text);
    return SizedBox(
      height: callBoardNumberHeight,
      child: ClipRect(
        child: AnimatedSwitcher(
          duration: duration,
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          layoutBuilder: (current, previous) => Stack(
            alignment: AlignmentDirectional.centerStart,
            children: [...previous, ?current],
          ),
          transitionBuilder: (child, animation) {
            final incoming = child.key == key;
            final offset = Tween<Offset>(
              begin: Offset(0, incoming ? 0.45 : -0.45),
              end: Offset.zero,
            ).animate(animation);
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(position: offset, child: child),
            );
          },
          child: TweenAnimationBuilder<Color?>(
            key: key,
            tween: ColorTween(
              end: lit ? QioColors.boardLit : QioColors.boardUnlit,
            ),
            duration: duration,
            builder: (context, color, _) => FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                text,
                maxLines: 1,
                style: context.qioText.panelNumber.copyWith(
                  fontSize: 96,
                  height: 1,
                  color: color,
                  letterSpacing: -1,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MinuteTicker extends StatefulWidget {
  const MinuteTicker({super.key, required this.builder});

  final WidgetBuilder builder;

  @override
  State<MinuteTicker> createState() => _MinuteTickerState();
}

class _MinuteTickerState extends State<MinuteTicker> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}
