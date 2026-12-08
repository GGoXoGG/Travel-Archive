import 'package:flutter/material.dart';

import '../../app/design/app_design.dart';
import '../../l10n/app_localizations.dart';

class OfflineMapNotice extends StatelessWidget {
  final String? message;

  const OfflineMapNotice({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final resolvedMessage = message ?? context.l10n.offlineMapNotice;
    return IgnorePointer(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: colors.surface.withValues(alpha: 0.94),
          borderRadius: AppRadius.borderSm,
          border: Border.all(color: colors.outlineStrong),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.map_outlined, color: colors.iconMuted, size: 16),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                resolvedMessage,
                style: AppTypography.caption(colors.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
