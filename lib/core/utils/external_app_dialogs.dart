import 'package:flutter/material.dart';

import '../../app/design/app_design.dart';
import '../../l10n/app_localizations.dart';
import '../widgets/app_dialog.dart';

class ExternalAppDialogs {
  static Future<bool> confirmMapsLaunch(
    BuildContext context, {
    required String message,
  }) async {
    final result = await showAppDialog<bool>(
      context: context,
      builder: (ctx) {
        final colors = AppColorTokens.of(ctx);
        return AlertDialog(
          backgroundColor: colors.surface,
          title: Row(
            children: [
              Icon(Icons.open_in_new, color: colors.visited, size: 24),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  context.l10n.externalMapsDialogTitle,
                  style: AppTypography.cardTitle(colors.textPrimary),
                ),
              ),
            ],
          ),
          content: Text(
            message,
            style: AppTypography.body(colors.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.l10n.commonCancel),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.primaryActionDark,
              ),
              child: Text(context.l10n.commonOpen),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }
}
