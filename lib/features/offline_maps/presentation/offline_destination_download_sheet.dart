import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/design/app_design.dart';
import '../../../core/offline_map/offline_map_models.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../l10n/app_localizations.dart';

/// Confirms coverage, themes, and estimated size before downloading a map.
class OfflineDestinationDownloadSheet extends StatefulWidget {
  const OfflineDestinationDownloadSheet({
    super.key,
    required this.plan,
    required this.initialThemeSelection,
    required this.allowMobileData,
    required this.progress,
    required this.onMobileDataChanged,
    required this.onStart,
    required this.onCancel,
  });

  final OfflineMapDownloadPlan plan;
  // Compatibility inputs while callers are migrated to the simplified
  // product contract. The sheet always starts a light download.
  final OfflineThemeSelection initialThemeSelection;
  final bool allowMobileData;
  final Stream<OfflineMapProgress> progress;
  final ValueChanged<bool> onMobileDataChanged;
  final Future<void> Function(OfflineThemeSelection, bool) onStart;
  final Future<void> Function() onCancel;

  @override
  State<OfflineDestinationDownloadSheet> createState() =>
      _OfflineDestinationDownloadSheetState();
}

class _OfflineDestinationDownloadSheetState
    extends State<OfflineDestinationDownloadSheet> {
  StreamSubscription<OfflineMapProgress>? _progressSubscription;
  OfflineMapProgress? _progress;
  bool _isDownloading = false;
  OfflineDestinationFailureCode? _failure;

  @override
  void initState() {
    super.initState();
    _progressSubscription = widget.progress.listen((event) {
      if (!mounted ||
          event.destinationId != widget.plan.coverage.destinationId) {
        return;
      }
      setState(() => _progress = event);
    });
  }

  @override
  void dispose() {
    unawaited(_progressSubscription?.cancel());
    super.dispose();
  }

  Future<void> _start() async {
    if (_isDownloading) return;
    setState(() {
      _isDownloading = true;
      _failure = null;
    });
    try {
      await widget.onStart(OfflineThemeSelection.light, true);
      if (mounted) Navigator.of(context).pop(true);
    } on OfflineMapException catch (error) {
      if (mounted) setState(() => _failure = error.code);
    } catch (_) {
      if (mounted) {
        setState(() => _failure = OfflineDestinationFailureCode.downloadFailed);
      }
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  Future<void> _cancel() async {
    await widget.onCancel();
    if (mounted) setState(() => _isDownloading = false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    final estimate = widget.plan.estimateFor(OfflineThemeSelection.light);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: Semantics(
          container: true,
          label: l10n.offlineMapConfirmationSemantics(
            widget.plan.coverage.destinationName,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DestinationMapVisual(
                destinationName: widget.plan.coverage.destinationName,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.offlineMapDownloadDestinationTitle(
                  widget.plan.coverage.destinationName,
                ),
                style: AppTypography.sectionTitle(colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.offlineMapStoredOnDevice,
                style: AppTypography.body(colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.md),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surfaceSoft,
                  borderRadius: AppRadius.borderMd,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.download_for_offline_outlined,
                        color: colors.iconPrimary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          l10n.offlineMapEstimate(
                            offlineMapBytes(estimate.estimatedMinBytes),
                            offlineMapBytes(estimate.estimatedMaxBytes),
                          ),
                          style: AppTypography.body(colors.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_progress != null) ...[
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.offlineMapStateDownloading,
                  style: AppTypography.bodySmall(colors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.xs),
                LinearProgressIndicator(
                  value: _progress!.fraction.clamp(0, 1),
                  minHeight: 6,
                  borderRadius: AppRadius.borderSm,
                ),
              ],
              if (_failure != null) ...[
                const SizedBox(height: AppSpacing.md),
                _FailureNotice(text: offlineMapFailureText(l10n, _failure!)),
              ],
              const SizedBox(height: AppSpacing.lg),
              if (_isDownloading) ...[
                EditorialSecondaryButton(
                  label: l10n.offlineMapCancel,
                  icon: Icons.close_rounded,
                  onPressed: _cancel,
                  expand: true,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              EditorialPrimaryButton(
                label: l10n.offlineMapDownloadAction,
                icon: Icons.download_rounded,
                isLoading: _isDownloading,
                onPressed: _start,
                expand: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DestinationMapVisual extends StatelessWidget {
  const _DestinationMapVisual({required this.destinationName});

  final String destinationName;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.surfaceSoft, colors.selectedSurface],
        ),
        borderRadius: AppRadius.borderLg,
      ),
      child: SizedBox(
        height: 104,
        width: double.infinity,
        child: Stack(
          children: [
            Positioned(
              right: -8,
              top: -36,
              child: Icon(
                Icons.map_outlined,
                size: 138,
                color: colors.primaryActionDark.withValues(alpha: 0.10),
              ),
            ),
            Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surfaceRaised,
                  borderRadius: AppRadius.borderMd,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.travel_explore_rounded,
                        color: colors.iconPrimary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        destinationName,
                        style: AppTypography.cardTitle(colors.textPrimary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FailureNotice extends StatelessWidget {
  const _FailureNotice({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.error.withValues(alpha: 0.10),
        borderRadius: AppRadius.borderMd,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          children: [
            Icon(Icons.error_outline_rounded, color: colors.error),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(text, style: AppTypography.bodySmall(colors.error)),
            ),
          ],
        ),
      ),
    );
  }
}

String offlineMapFailureText(
  AppLocalizations l10n,
  OfflineDestinationFailureCode code,
) => switch (code) {
  OfflineDestinationFailureCode.invalidDestinationBounds =>
    l10n.offlineMapErrorInvalidBounds,
  OfflineDestinationFailureCode.regionTooLarge ||
  OfflineDestinationFailureCode.tileLimitExceeded =>
    l10n.offlineMapErrorRegionTooLarge,
  OfflineDestinationFailureCode.estimateFailed => l10n.offlineMapErrorDownload,
  OfflineDestinationFailureCode.insufficientStorage =>
    l10n.offlineMapErrorStorage,
  OfflineDestinationFailureCode.wifiRequired => l10n.offlineMapErrorWifi,
  OfflineDestinationFailureCode.networkUnavailable =>
    l10n.offlineMapErrorNetwork,
  OfflineDestinationFailureCode.providerDisabled =>
    l10n.offlineMapErrorProviderDisabled,
  OfflineDestinationFailureCode.providerUnavailable =>
    l10n.offlineMapErrorProviderUnavailable,
  OfflineDestinationFailureCode.repairRequired ||
  OfflineDestinationFailureCode.partialThemeCoverage ||
  OfflineDestinationFailureCode.nativeRegionMissing =>
    l10n.offlineMapErrorRepair,
  OfflineDestinationFailureCode.deleteFailed ||
  OfflineDestinationFailureCode.storageReconciliationFailed ||
  OfflineDestinationFailureCode.downloadFailed ||
  OfflineDestinationFailureCode.downloadPaused ||
  OfflineDestinationFailureCode.pauseFailed ||
  OfflineDestinationFailureCode.resumeFailed ||
  OfflineDestinationFailureCode.downloadCancelled ||
  OfflineDestinationFailureCode.unknown => l10n.offlineMapErrorDownload,
};

/// Formats the estimated or downloaded size shown to the user.
String offlineMapBytes(int bytes) {
  if (bytes < 1024 * 1024) {
    return '${(bytes / 1024).clamp(1, double.infinity).toStringAsFixed(0)} KB';
  }
  return '${(bytes / (1024 * 1024)).toStringAsFixed(0)} MB';
}
