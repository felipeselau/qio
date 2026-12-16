import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/queue.dart';
import '../../services/brand_palette.dart';
import '../../theme/qio_palette.dart';
import '../../theme/qio_text_styles.dart';
import 'status_lamp.dart';

Color? brandColorOf(String? hex) {
  if (!isValidBrandHex(hex)) return null;
  for (final c in brandPalette) {
    if (c.hex == hex!.toUpperCase()) return c.color;
  }
  return null;
}

bool isLargeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) > 14;

class PanelCount extends StatelessWidget {
  const PanelCount({
    super.key,
    required this.count,
    this.small = false,
    this.dim = false,
  });

  final int count;
  final bool small;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final p = context.qio;
    final lit = count > 0 && !dim;
    final base = small
        ? context.qioText.panelNumberSmall
        : context.qioText.panelNumber;
    return Text(
      '$count',
      maxLines: 1,
      textAlign: TextAlign.end,
      style: base.copyWith(color: lit ? p.lit : p.unlit),
    );
  }
}

class ScaleTrack extends StatelessWidget {
  const ScaleTrack({super.key, required this.value, required this.max});

  final int value;
  final int max;

  @override
  Widget build(BuildContext context) {
    final p = context.qio;
    final fraction = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    return ExcludeSemantics(
      child: SizedBox(
        width: 40,
        height: 4,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: p.line,
            borderRadius: BorderRadius.circular(2),
          ),
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FractionallySizedBox(
              widthFactor: fraction,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: p.lit,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class QueueBlock extends StatelessWidget {
  const QueueBlock({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.qio;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: p.cell,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(height: 1, thickness: 1, indent: 16, color: p.line),
            children[i],
          ],
        ],
      ),
    );
  }
}

class QueueRow extends StatelessWidget {
  const QueueRow({
    super.key,
    required this.queue,
    required this.waiting,
    required this.scaleMax,
    required this.onTap,
    this.subtitle,
    this.warning,
    this.selecting = false,
    this.selected = false,
    this.onToggleSelect,
    this.onLongPress,
    this.menu,
  });

  final Queue queue;
  final int waiting;
  final int scaleMax;
  final VoidCallback onTap;
  final String? subtitle;
  final String? warning;
  final bool selecting;
  final bool selected;
  final VoidCallback? onToggleSelect;
  final VoidCallback? onLongPress;
  final Widget? menu;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.qio;
    final brand = brandColorOf(queue.brandColor);
    final status = queue.status.label(l10n);
    final compact = isLargeText(context);
    final label = [
      queue.name,
      status,
      l10n.waitingCount(waiting),
      ?warning,
      ?subtitle,
    ].join(', ');
    final row = Semantics(
      container: true,
      button: true,
      checked: selecting ? selected : null,
      label: selecting ? l10n.queueSelectLabel(queue.name) : label,
      excludeSemantics: true,
      onTap: selecting ? onToggleSelect : onTap,
      onLongPress: onLongPress,
      child: InkWell(
        onTap: selecting ? onToggleSelect : onTap,
        onLongPress: onLongPress,
        child: AnimatedContainer(
          duration: MediaQuery.of(context).disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 150),
          color: selected ? p.selectedTint : Colors.transparent,
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsetsDirectional.fromSTEB(0, 8, 4, 8),
          child: Row(
            children: [
              SizedBox(
                width: 16,
                child: brand == null
                    ? null
                    : Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Container(
                          key: ValueKey('queue-brand-${queue.id}'),
                          width: 4,
                          height: 28,
                          decoration: BoxDecoration(
                            color: ensureContrast(brand, p.cell),
                            borderRadius: const BorderRadiusDirectional.only(
                              topEnd: Radius.circular(2),
                              bottomEnd: Radius.circular(2),
                            ),
                          ),
                        ),
                      ),
              ),
              if (selecting)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ExcludeSemantics(
                    child: Checkbox(
                      value: selected,
                      onChanged: (_) => onToggleSelect?.call(),
                    ),
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      queue.name,
                      maxLines: compact ? 3 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.qioText.heading3.copyWith(
                        color: p.textPrimary,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 10,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusSignal(status: queue.status),
                        if (warning != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            key: ValueKey('goal-risk-badge-${queue.id}'),
                            children: [
                              ExcludeSemantics(
                                child: Icon(
                                  Icons.warning_amber_rounded,
                                  size: 14,
                                  color: p.statusPausedText,
                                ),
                              ),
                              const SizedBox(width: 3),
                              Flexible(
                                child: Text(
                                  warning!,
                                  style: context.qioText.label.copyWith(
                                    color: p.statusPausedText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            style: context.qioText.label.copyWith(
                              color: p.textSecondary,
                            ),
                          ),
                        if (compact)
                          Text(
                            l10n.waitingCount(waiting),
                            style: context.qioText.label.copyWith(
                              color: waiting > 0 ? p.lit : p.textSecondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!compact) ...[
                const SizedBox(width: 12),
                ScaleTrack(value: waiting, max: scaleMax),
                const SizedBox(width: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 36),
                  child: PanelCount(
                    count: waiting,
                    dim: queue.status == QueueStatus.closed,
                  ),
                ),
              ],
              SizedBox(width: menu == null ? 12 : 0),
              ?menu,
            ],
          ),
        ),
      ),
    );
    return row;
  }
}

class ColumnCaption extends StatelessWidget {
  const ColumnCaption({super.key});

  @override
  Widget build(BuildContext context) {
    if (isLargeText(context)) return const SizedBox.shrink();
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsetsDirectional.only(end: 56, bottom: 6),
        child: Text(
          AppLocalizations.of(context).waitingLabel,
          textAlign: TextAlign.end,
          style: context.qioText.caption.copyWith(
            fontSize: 11,
            color: context.qio.textSecondary,
          ),
        ),
      ),
    );
  }
}

class ShellSectionHeader extends StatelessWidget {
  const ShellSectionHeader({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 28, 0, 10),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: context.qioText.heading3.copyWith(
                  fontSize: 15,
                  color: context.qio.textSecondary,
                ),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
