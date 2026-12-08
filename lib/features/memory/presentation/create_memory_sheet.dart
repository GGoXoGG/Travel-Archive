import 'package:flutter/material.dart';

import '../../../app/design/app_design.dart';
import '../../../core/widgets/app_adaptive_modal.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../application/create_memory_action.dart';

export '../application/create_memory_action.dart';

Future<CreateMemoryAction?> showCreateMemorySheet(BuildContext context) {
  return showAppAdaptiveModal<CreateMemoryAction>(
    context: context,
    task: AppAdaptiveModalTask.createChooser,
    builder: (_) => const _CreateMemorySheet(),
  );
}

/// Global create chooser.
///
/// It mirrors the public mental model instead of exposing internal route names:
/// start from photos, or choose a place through Search, Nearby or Atlas.
class _CreateMemorySheet extends StatefulWidget {
  const _CreateMemorySheet();

  @override
  State<_CreateMemorySheet> createState() => _CreateMemorySheetState();
}

class _CreateMemorySheetState extends State<_CreateMemorySheet> {
  bool _selectionCommitted = false;

  void _select(CreateMemoryAction action) {
    if (_selectionCommitted || ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    _selectionCommitted = true;
    Navigator.of(context).pop(action);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.createMemorySheetTitle,
            style: AppTypography.sectionTitle(colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.lg),
          _CreateActionTile(
            icon: Icons.photo_library_rounded,
            title: l10n.createMemoryFromPhotos,
            subtitle: l10n.createMemoryFromPhotosSubtitle,
            prominent: true,
            onTap: () => _select(CreateMemoryAction.photos),
          ),
          const SizedBox(height: AppSpacing.sm),
          _CreateActionTile(
            icon: Icons.add_location_alt_outlined,
            title: l10n.createMemoryManual,
            subtitle: l10n.createMemoryManualSubtitle,
            onTap: () => _select(CreateMemoryAction.manual),
          ),
        ],
      ),
    );
  }
}

class _CreateActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool prominent;

  const _CreateActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.prominent = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return PressableScale(
      pressedScale: 0.985,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Ink(
            decoration: BoxDecoration(
              gradient: prominent
                  ? LinearGradient(
                      colors: [
                        colors.accentWarm.withValues(alpha: 0.2),
                        colors.surfaceSoft.withValues(alpha: 0.5),
                      ],
                    )
                  : null,
              color: prominent
                  ? null
                  : colors.surfaceSoft.withValues(alpha: 0.48),
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: colors.outlineSoft),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: colors.accentWarm.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Icon(icon, color: colors.iconPrimary, size: 22),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppTypography.cardTitle(colors.textPrimary),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          subtitle,
                          style: AppTypography.bodySmall(colors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: colors.iconMuted,
                    size: 21,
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
