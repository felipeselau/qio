import 'dart:ui';

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/qio_colors.dart';
import '../../theme/qio_palette.dart';
import '../../theme/qio_text_styles.dart';

const double glassBarHeight = 64;
const double glassBarGap = 12;
const double glassBarMaxWidth = 420;

class GlassBarTab {
  const GlassBarTab({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.key,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final Key? key;
}

class GlassPill extends StatelessWidget {
  const GlassPill({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.qio;
    final solid = MediaQuery.of(context).highContrast;
    final radius = BorderRadius.circular(glassBarHeight / 2);
    final fill = DecoratedBox(
      decoration: BoxDecoration(
        color: solid ? p.cell : p.glass,
        borderRadius: radius,
        border: Border.all(
          color: solid ? p.textSecondary : p.glassEdge,
          width: solid ? 1.5 : 1,
        ),
      ),
      child: child,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: solid
            ? fill
            : BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                child: fill,
              ),
      ),
    );
  }
}

class GlassBarFrame extends StatelessWidget {
  const GlassBarFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return MediaQuery(
      data: mq.copyWith(textScaler: mq.textScaler.clamp(maxScaleFactor: 1.3)),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: glassBarGap),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: glassBarMaxWidth,
                minHeight: glassBarHeight,
              ),
              child: GlassPill(child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class GlassNavBar extends StatelessWidget {
  const GlassNavBar({
    super.key,
    required this.tabs,
    required this.index,
    required this.onSelect,
    required this.onCreate,
    this.createKey,
  });

  final List<GlassBarTab> tabs;
  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onCreate;
  final Key? createKey;

  bool _createCompact(BuildContext context, double width) {
    final painter = TextPainter(
      text: TextSpan(
        text: AppLocalizations.of(context).createQueue,
        style: context.qioText.bodyMedium.copyWith(fontWeight: FontWeight.w600),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final labelled = painter.width + 24 + 6 + 32;
    painter.dispose();
    return width - 6 - labelled < tabs.length * 64;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GlassBarFrame(
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: l10n.navLabel,
        child: SizedBox(
          height: glassBarHeight,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: LayoutBuilder(
              builder: (context, constraints) => Row(
                children: [
                  for (var i = 0; i < tabs.length; i++)
                    Expanded(
                      child: _TabButton(
                        key: tabs[i].key,
                        tab: tabs[i],
                        selected: i == index,
                        onTap: () => onSelect(i),
                      ),
                    ),
                  const SizedBox(width: 6),
                  _CreateButton(
                    key: createKey,
                    onTap: onCreate,
                    compact: _createCompact(context, constraints.maxWidth),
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

class _TabButton extends StatelessWidget {
  const _TabButton({
    super.key,
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final GlassBarTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.qio;
    final color = selected ? p.lit : p.textSecondary;
    final animate = !MediaQuery.of(context).disableAnimations;
    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(26),
        child: AnimatedContainer(
          duration: animate ? const Duration(milliseconds: 180) : Duration.zero,
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: selected ? p.selectedTint : Colors.transparent,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                selected ? tab.selectedIcon : tab.icon,
                size: 22,
                color: color,
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  tab.label,
                  maxLines: 1,
                  style: context.qioText.label.copyWith(
                    fontSize: 11,
                    height: 1.1,
                    color: color,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreateButton extends StatelessWidget {
  const _CreateButton({super.key, required this.onTap, required this.compact});

  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: l10n.createQueue,
      excludeSemantics: true,
      onTap: onTap,
      child: Tooltip(
        message: l10n.createQueue,
        child: Material(
          color: QioColors.primary,
          shape: const StadiumBorder(),
          child: InkWell(
            onTap: onTap,
            customBorder: const StadiumBorder(),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 52, minHeight: 52),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 16),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.add, color: QioColors.textOnPrimary),
                    if (!compact) ...[
                      const SizedBox(width: 6),
                      Text(
                        l10n.createQueue,
                        style: context.qioText.bodyMedium.copyWith(
                          color: QioColors.textOnPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GlassSelectionBar extends StatelessWidget {
  const GlassSelectionBar({
    super.key,
    required this.count,
    required this.busy,
    required this.onMove,
    required this.onExit,
  });

  final int count;
  final bool busy;
  final VoidCallback onMove;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.qio;
    return GlassBarFrame(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Row(
          children: [
            IconButton(
              tooltip: l10n.selectionExit,
              icon: const Icon(Icons.close),
              color: p.textPrimary,
              onPressed: busy ? null : onExit,
            ),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  l10n.selectionCount(count),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.qioText.bodyMedium.copyWith(
                    color: p.textPrimary,
                    height: 1.2,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              key: const ValueKey('selection-move'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 52),
                backgroundColor: QioColors.primary,
                foregroundColor: QioColors.textOnPrimary,
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              onPressed: count == 0 || busy ? null : onMove,
              icon: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: QioColors.textOnPrimary,
                      ),
                    )
                  : const Icon(Icons.drive_file_move_outline),
              label: Text(l10n.moveToGroup),
            ),
          ],
        ),
      ),
    );
  }
}
