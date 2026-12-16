import 'package:flutter/material.dart';

import '../../screens/queue_settings_screen.dart';
import '../../services/group_service.dart';
import '../../services/queue_service.dart';

Future<void> openQueueSettings(
  BuildContext context, {
  required String queueId,
  required String queueName,
  required bool isOwner,
  QueueService? queues,
  GroupService? groups,
  VoidCallback? onQueueGone,
  VoidCallback? onDeleted,
}) async {
  final exit = await Navigator.of(context).push<QueueSettingsExit>(
    MaterialPageRoute<QueueSettingsExit>(
      builder: (_) => QueueSettingsScreen(
        queueId: queueId,
        queueName: queueName,
        isOwner: isOwner,
        queues: queues,
        groups: groups,
      ),
    ),
  );
  switch (exit) {
    case QueueSettingsExit.queueGone:
      onQueueGone?.call();
    case QueueSettingsExit.deleted:
      onDeleted?.call();
    case null:
      break;
  }
}
