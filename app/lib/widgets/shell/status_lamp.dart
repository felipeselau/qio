import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/queue.dart';
import '../../theme/qio_palette.dart';
import '../../theme/qio_text_styles.dart';

class StatusLamp extends StatelessWidget {
  const StatusLamp({super.key, required this.status, this.size = 10});

  final QueueStatus status;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.qio;
    final color = switch (status) {
      QueueStatus.open => p.statusOpenText,
      QueueStatus.paused => p.statusPausedText,
      QueueStatus.closed => p.unlit,
    };
    return ExcludeSemantics(
      child: CustomPaint(
        key: ValueKey('lamp-${status.name}'),
        size: Size.square(size),
        painter: _LampPainter(status: status, color: color),
      ),
    );
  }
}

class _LampPainter extends CustomPainter {
  _LampPainter({required this.status, required this.color});

  final QueueStatus status;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    switch (status) {
      case QueueStatus.open:
        canvas.drawCircle(center, radius, Paint()..color = color);
      case QueueStatus.paused:
        final stroke = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.butt;
        final rect = Rect.fromCircle(center: center, radius: radius - 1);
        const dashes = 4;
        const sweep = math.pi * 2 / dashes;
        for (var i = 0; i < dashes; i++) {
          canvas.drawArc(
            rect,
            i * sweep - math.pi / 2,
            sweep * 0.55,
            false,
            stroke,
          );
        }
      case QueueStatus.closed:
        canvas.drawCircle(
          center,
          radius - 0.75,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
    }
  }

  @override
  bool shouldRepaint(_LampPainter old) =>
      old.status != status || old.color != color;
}

class StatusSignal extends StatelessWidget {
  const StatusSignal({super.key, required this.status});

  final QueueStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.qio;
    final color = switch (status) {
      QueueStatus.open => p.statusOpenText,
      QueueStatus.paused => p.statusPausedText,
      QueueStatus.closed => p.textSecondary,
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        StatusLamp(status: status),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            status.label(l10n),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.qioText.label.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
