import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/queue.dart';
import '../../models/queue_entry.dart';
import '../../services/queue_service.dart';
import '../../theme/qio_colors.dart';
import '../../theme/qio_palette.dart';
import '../../theme/qio_text_styles.dart';
import '../shell/glass_bar.dart';

class QueueActionBar extends StatelessWidget {
  const QueueActionBar({
    super.key,
    required this.queueId,
    required this.isOwner,
    required this.callNextKey,
    required this.actionLoading,
    required this.finishLoading,
    required this.isMine,
    this.hiddenIds = const {},
    required this.onCallNext,
    required this.onServed,
    required this.onNoShow,
    required this.onReopen,
    this.floating = true,
    this.queues,
  });

  final String queueId;
  final bool isOwner;
  final GlobalKey callNextKey;
  final bool actionLoading;
  final bool finishLoading;
  final bool Function(QueueEntry) isMine;
  final Set<String> hiddenIds;
  final VoidCallback onCallNext;
  final void Function(QueueEntry) onServed;
  final void Function(QueueEntry) onNoShow;
  final VoidCallback onReopen;
  final bool floating;
  final QueueService? queues;

  @override
  Widget build(BuildContext context) {
    final service = queues ?? QueueService.instance;
    return StreamBuilder<Queue>(
      stream: service.watchQueue(queueId),
      builder: (context, qSnap) {
        final status = qSnap.data?.status ?? QueueStatus.open;
        if (status == QueueStatus.closed) {
          if (!isOwner) return const SizedBox.shrink();
          return _frame(
            context,
            _PillButton(
              key: const ValueKey('pill-reopen'),
              label: AppLocalizations.of(context).reopen,
              icon: Icons.lock_open_outlined,
              onPressed: onReopen,
            ),
          );
        }
        return StreamBuilder<List<QueueEntry>>(
          stream: service.watchEntries(queueId),
          builder: (context, snap) {
            final entries = snap.data ?? const <QueueEntry>[];
            QueueEntry? current;
            var anyWaiting = false;
            for (final e in entries) {
              if (hiddenIds.contains(e.id)) continue;
              if (e.status == EntryStatus.waiting) anyWaiting = true;
              if (current == null &&
                  e.status == EntryStatus.called &&
                  isMine(e)) {
                current = e;
              }
            }
            if (current == null && !anyWaiting) {
              return const SizedBox.shrink();
            }
            return _frame(context, _content(context, current));
          },
        );
      },
    );
  }

  Widget _content(BuildContext context, QueueEntry? current) {
    final l10n = AppLocalizations.of(context);
    final animate = !MediaQuery.of(context).disableAnimations;
    final Widget child;
    if (current == null) {
      child = _PillButton(
        key: const ValueKey('pill-call-next'),
        label: l10n.callNext,
        icon: Icons.campaign_outlined,
        loading: actionLoading,
        onPressed: actionLoading ? null : onCallNext,
      );
    } else {
      final entry = current;
      child = Row(
        key: ValueKey('pill-finish-${entry.id}'),
        children: [
          Expanded(
            child: _PillButton(
              key: const ValueKey('pill-no-show'),
              label: l10n.noShow,
              quiet: true,
              onPressed: finishLoading ? null : () => onNoShow(entry),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _PillButton(
              key: const ValueKey('pill-served'),
              label: l10n.served,
              icon: Icons.check,
              loading: finishLoading,
              onPressed: finishLoading ? null : () => onServed(entry),
            ),
          ),
        ],
      );
    }
    return AnimatedSwitcher(
      duration: animate ? const Duration(milliseconds: 180) : Duration.zero,
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      child: child,
    );
  }

  Widget _frame(BuildContext context, Widget child) {
    final body = KeyedSubtree(
      key: callNextKey,
      child: SizedBox(
        height: glassBarHeight,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: pillMaxTextScale,
          child: Padding(padding: const EdgeInsets.all(6), child: child),
        ),
      ),
    );
    if (!floating) return body;
    return GlassBarFrame(child: body);
  }
}

const double pillMaxTextScale = 1.3;

class _PillButton extends StatelessWidget {
  const _PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.quiet = false,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool quiet;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final p = context.qio;
    final fg = quiet ? p.textPrimary : QioColors.textOnPrimary;
    final text = Flexible(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          maxLines: 1,
          style: context.qioText.bodyMedium.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: fg,
          ),
        ),
      ),
    );
    final row = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (loading)
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        else if (icon != null)
          Icon(icon, size: 20, color: fg),
        if (loading || icon != null) const SizedBox(width: 8),
        text,
      ],
    );
    final style = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(48, 52)),
      shape: const WidgetStatePropertyAll(StadiumBorder()),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 16),
      ),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (quiet) return Colors.transparent;
        if (states.contains(WidgetState.disabled) && !loading) {
          return QioColors.primary.withValues(alpha: 0.5);
        }
        return QioColors.primary;
      }),
      overlayColor: WidgetStatePropertyAll(fg.withValues(alpha: 0.08)),
    );
    final button = quiet
        ? TextButton(onPressed: onPressed, style: style, child: row)
        : FilledButton(onPressed: onPressed, style: style, child: row);
    return SizedBox(width: double.infinity, child: button);
  }
}
