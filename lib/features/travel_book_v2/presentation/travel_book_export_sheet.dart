import 'package:flutter/material.dart';

import '../../../app/design/app_design.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../l10n/app_localizations.dart';
import 'travel_book_v2_l10n.dart';

enum TravelBookExportAction { save, share }

Future<TravelBookExportAction?> showTravelBookExportSheet(
  BuildContext context, {
  required int pageCount,
  required bool previewIsStale,
}) {
  final l10n = context.l10n;
  return showAppModalBottomSheet<TravelBookExportAction>(
    context: context,
    backgroundColor: AppColorTokens.of(context).surface,
    isScrollControlled: true,
    builder: (context) => TravelBookExportSheet(
      l10n: l10n,
      pageCount: pageCount,
      previewIsStale: previewIsStale,
    ),
  );
}

class TravelBookExportSheet extends StatelessWidget {
  final AppLocalizations l10n;
  final int pageCount;
  final bool previewIsStale;

  const TravelBookExportSheet({
    super.key,
    required this.l10n,
    required this.pageCount,
    required this.previewIsStale,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.travelBookExportSheetTitle,
                textAlign: TextAlign.center,
                style: AppTypography.sectionTitle(colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xs),
              Semantics(
                liveRegion: true,
                child: Text(
                  '${l10n.travelBookPageCountChip(pageCount)} · '
                  '${previewIsStale ? l10n.travelBookExportPreflightStale : l10n.travelBookExportPreflightReady}',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySmall(
                    previewIsStale ? colors.warning : colors.success,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Material(
                color: colors.surfaceSoft,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(color: colors.outlineSoft),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ExportOption(
                      title: l10n.travelBookExportSavePdf,
                      icon: Icons.save_alt_rounded,
                      onTap: () => Navigator.of(
                        context,
                      ).pop(TravelBookExportAction.save),
                    ),
                    Divider(
                      height: 1,
                      thickness: 1,
                      indent: 64,
                      endIndent: 16,
                      color: colors.outlineSoft,
                    ),
                    _ExportOption(
                      title: l10n.travelBookExportSharePdf,
                      icon: Icons.share_rounded,
                      onTap: () => Navigator.of(
                        context,
                      ).pop(TravelBookExportAction.share),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExportOption extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  const _ExportOption({
    required this.title,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Semantics(
      button: true,
      label: title,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: colors.visited.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 22, color: colors.visited),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: AppTypography.body(
                      colors.textPrimary,
                    ).copyWith(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: colors.iconMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
