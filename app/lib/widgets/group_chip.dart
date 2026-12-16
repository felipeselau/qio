import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/qio_palette.dart';
import '../theme/qio_text_styles.dart';

class GroupChip extends StatelessWidget {
  const GroupChip({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      label: l10n.groupChipSemantics(name),
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 240),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: context.qio.gray100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.qio.gray400),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.folder_outlined, size: 14, color: context.qio.gray700),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.qioText.caption.copyWith(
                  fontSize: 12,
                  color: context.qio.gray700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
