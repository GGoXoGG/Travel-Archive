import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design/app_design.dart';
import '../../../app/navigation/app_route_contract.dart';
import '../../../app/providers/offline_map_providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/offline_map/offline_destination_coverage_resolver.dart';
import '../../../core/offline_map/offline_map_download_coordinator.dart';
import '../../../core/offline_map/offline_map_models.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/app_screen_header.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../l10n/app_localizations.dart';
import 'offline_destination_download_sheet.dart';
import 'offline_destination_picker_sheet.dart';

/// Dedicated management surface for logical destination downloads.
///
/// Settings intentionally links here instead of rendering every downloaded
/// destination in its main list. This keeps the settings hierarchy quiet while
/// all
/// controls remain in one predictable place.
class DownloadedMapsScreen extends ConsumerWidget {
  const DownloadedMapsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    final destinations = ref.watch(offlineDestinationsProvider);
    const allowMobileData = true;

    return Scaffold(
      backgroundColor: colors.appBackground,
      body: AppContentFrame(
        role: AppContentRole.explorer,
        child: SafeArea(
          child: Column(
            children: [
              AppScreenHeader(
                family: AppScreenHeaderFamily.child,
                title: l10n.offlineMapDownloadsTitle,
                leading: const AppRouteLeadingButton(
                  fallbackLocation: '/settings',
                ),
                trailing: EditorialIconButton(
                  icon: Icons.add_rounded,
                  tooltip: l10n.offlineMapChooseDestinationAction,
                  onPressed: () =>
                      unawaited(_chooseOfflineDestination(context, ref)),
                ),
              ),
              Expanded(
                child: destinations.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Text(
                        l10n.offlineMapErrorDownload,
                        style: AppTypography.body(colors.error),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  data: (records) => records.isEmpty
                      ? _DownloadedMapsEmptyState(
                          onChooseDestination: () => unawaited(
                            _chooseOfflineDestination(context, ref),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.pageHorizontal,
                            AppSpacing.headerToContent,
                            AppSpacing.pageHorizontal,
                            AppSpacing.xxxl,
                          ),
                          itemCount: records.length + 1,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpacing.sm),
                          itemBuilder: (_, index) {
                            if (index == 0) {
                              return _DownloadedMapsSummary(
                                count: records.length,
                              );
                            }
                            return _DownloadedDestinationCard(
                              destination: records[index - 1],
                              allowMobileData: allowMobileData,
                            );
                          },
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _chooseOfflineDestination(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final destination = await showAppModalBottomSheet<TravelDestination>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const OfflineDestinationPickerSheet(),
    );
    if (destination == null || !context.mounted) return;

    try {
      final repository = ref.read(offlineMapRepositoryProvider);
      final plan = await repository.prepareDownload(
        input: OfflineDestinationCoverageInput(
          destinationId: destination.id,
          destinationName: destination.name,
          latitude: destination.lat,
          longitude: destination.lon,
          population: destination.population,
        ),
        localeLanguageCode: Localizations.localeOf(context).languageCode,
      );
      if (!context.mounted) return;
      await showAppModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => OfflineDestinationDownloadSheet(
          plan: plan,
          initialThemeSelection: OfflineThemeSelection.light,
          allowMobileData: true,
          progress: ref.read(offlineMapDownloadCoordinatorProvider).progress,
          onMobileDataChanged: (_) {},
          onStart: (themeSelection, allowMobileData) => ref
              .read(offlineMapDownloadCoordinatorProvider)
              .start(
                plan: plan,
                activeTheme: OfflineThemeVariant.light,
                themeSelection: themeSelection,
                allowMobileData: allowMobileData,
              ),
          onCancel: () async {
            final record = await repository.destinationForId(destination.id);
            if (record != null) {
              await ref
                  .read(offlineMapDownloadCoordinatorProvider)
                  .cancel(destination.id);
            }
          },
        ),
      );
    } on OfflineMapException catch (error) {
      if (!context.mounted) return;
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: offlineMapFailureText(context.l10n, error.code),
      );
    } catch (_) {
      if (!context.mounted) return;
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.offlineMapErrorDownload,
      );
    }
  }
}

class _DownloadedMapsSummary extends StatelessWidget {
  const _DownloadedMapsSummary({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.visited.withValues(alpha: 0.09),
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: colors.visited.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: colors.visited.withValues(alpha: 0.13),
              borderRadius: AppRadius.borderMd,
            ),
            child: Icon(Icons.offline_pin_outlined, color: colors.visited),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.offlineMapDownloadsCount(count),
                  style: AppTypography.cardTitle(colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  context.l10n.offlineMapDownloadsSubtitle,
                  style: AppTypography.bodySmall(colors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DownloadedMapsEmptyState extends StatelessWidget {
  const _DownloadedMapsEmptyState({required this.onChooseDestination});

  final VoidCallback onChooseDestination;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Semantics(
          container: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.map_outlined, size: 48, color: colors.iconMuted),
              const SizedBox(height: AppSpacing.md),
              Text(
                l10n.offlineMapSettingsEmpty,
                style: AppTypography.body(colors.textPrimary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.offlineMapDownloadsSubtitle,
                style: AppTypography.bodySmall(colors.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              EditorialPrimaryButton(
                label: l10n.offlineMapChooseDestinationAction,
                icon: Icons.add_location_alt_outlined,
                onPressed: onChooseDestination,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DownloadedDestinationCard extends ConsumerWidget {
  const _DownloadedDestinationCard({
    required this.destination,
    required this.allowMobileData,
  });

  final OfflineDestinationRecord destination;
  final bool allowMobileData;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    final coordinator = ref.read(offlineMapDownloadCoordinatorProvider);
    final progress = ref
        .watch(offlineMapProgressProvider(destination.destinationId))
        .maybeWhen(data: (value) => value, orElse: () => null);
    final activeTheme = Theme.of(context).brightness == Brightness.dark
        ? OfflineThemeVariant.dark
        : OfflineThemeVariant.light;
    final isDownloading = switch (destination.state) {
      OfflineDestinationState.downloadingActiveTheme ||
      OfflineDestinationState.downloadingOtherTheme => true,
      _ => false,
    };
    final isDeleting = destination.state == OfflineDestinationState.deleting;
    final needsRepair = switch (destination.state) {
      OfflineDestinationState.partial ||
      OfflineDestinationState.repairRequired ||
      OfflineDestinationState.failed => true,
      _ => false,
    };
    final status = switch (destination.state) {
      OfflineDestinationState.completed => l10n.offlineMapStateDownloaded,
      OfflineDestinationState.paused => l10n.offlineMapStatePaused,
      OfflineDestinationState.downloadingActiveTheme ||
      OfflineDestinationState.downloadingOtherTheme =>
        l10n.offlineMapStateDownloading,
      OfflineDestinationState.partial ||
      OfflineDestinationState.repairRequired => l10n.offlineMapStateNeedsRepair,
      OfflineDestinationState.failed => l10n.offlineMapErrorDownload,
      OfflineDestinationState.deleting => l10n.commonDelete,
      _ => l10n.offlineMapStateNeedsRepair,
    };
    final tone = _statusTone(colors, destination.state);

    Future<void> run(
      Future<void> Function() action, {
      String? fallbackError,
    }) async {
      if (isDeleting) return;
      try {
        await action();
      } on OfflineMapException catch (error) {
        if (context.mounted) {
          AppFeedback.showStatus(
            context,
            kind: AppFeedbackKind.error,
            title: offlineMapFailureText(l10n, error.code),
          );
        }
      } catch (_) {
        if (context.mounted) {
          final fallback = fallbackError ?? l10n.offlineMapErrorDownload;
          AppFeedback.showStatus(
            context,
            kind: AppFeedbackKind.error,
            title: fallback,
          );
        }
      }
    }

    return Semantics(
      container: true,
      label: '${destination.destinationName}, $status',
      child: Material(
        color: colors.surfaceRaised,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.borderLg,
          side: BorderSide(color: colors.outlineSoft),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: isDeleting
              ? null
              : () => showAppModalBottomSheet<void>(
                  context: context,
                  showDragHandle: true,
                  builder: (sheetContext) => _DownloadedDestinationDetailSheet(
                    destination: destination,
                    status: status,
                    tone: tone,
                    progress: progress,
                    storageText: _storageText(l10n, destination),
                    onPause: isDownloading
                        ? () {
                            Navigator.pop(sheetContext);
                            unawaited(
                              run(
                                () => coordinator.pause(
                                  destination.destinationId,
                                ),
                              ),
                            );
                          }
                        : null,
                    onResume:
                        destination.state == OfflineDestinationState.paused
                        ? () {
                            Navigator.pop(sheetContext);
                            unawaited(
                              run(
                                () => coordinator.resume(
                                  destinationId: destination.destinationId,
                                  activeTheme: activeTheme,
                                  allowMobileData: allowMobileData,
                                ),
                              ),
                            );
                          }
                        : null,
                    onRepair: needsRepair
                        ? () {
                            Navigator.pop(sheetContext);
                            unawaited(
                              run(
                                () => coordinator.repair(
                                  destinationId: destination.destinationId,
                                  activeTheme: activeTheme,
                                  allowMobileData: allowMobileData,
                                ),
                              ),
                            );
                          }
                        : null,
                    onDelete: () {
                      Navigator.pop(sheetContext);
                      unawaited(
                        run(
                          () => _confirmAndDelete(context, coordinator),
                          fallbackError: l10n.offlineMapErrorDelete,
                        ),
                      );
                    },
                  ),
                ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _OfflineMapIcon(tone: tone),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              destination.destinationName,
                              style: AppTypography.cardTitle(
                                colors.textPrimary,
                              ),
                            ),
                          ),
                          _StatusPill(label: status, tone: tone),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '${_storageText(l10n, destination)} · ${MaterialLocalizations.of(context).formatCompactDate(destination.updatedAt)}',
                        style: AppTypography.caption(colors.textSecondary),
                      ),
                      if ((isDownloading ||
                              destination.state ==
                                  OfflineDestinationState.paused) &&
                          progress != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        _InlineDownloadProgress(progress: progress, tone: tone),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Icon(Icons.chevron_right_rounded, color: colors.iconMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmAndDelete(
    BuildContext context,
    OfflineMapDownloadCoordinator coordinator,
  ) async {
    final l10n = context.l10n;
    final confirmed = await showAppDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.delete_outline_rounded),
        title: Text(
          l10n.offlineMapDeleteDestinationTitle(destination.destinationName),
        ),
        content: Text(
          destination.state == OfflineDestinationState.downloadingActiveTheme ||
                  destination.state ==
                      OfflineDestinationState.downloadingOtherTheme ||
                  destination.state == OfflineDestinationState.paused
              ? l10n.offlineMapDeleteActiveMessage
              : l10n.offlineMapDeleteMessage,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.offlineMapDeleteAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await coordinator.delete(destination.destinationId);
  }

  String _storageText(AppLocalizations l10n, OfflineDestinationRecord record) {
    final actual = record.actualBytes;
    if (actual != null && actual > 0) return offlineMapBytes(actual);
    return l10n.offlineMapEstimate(
      offlineMapBytes(record.estimatedMinBytes),
      offlineMapBytes(record.estimatedMaxBytes),
    );
  }
}

class _OfflineMapIcon extends StatelessWidget {
  const _OfflineMapIcon({required this.tone});

  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.13),
        borderRadius: AppRadius.borderMd,
      ),
      child: Icon(Icons.map_outlined, color: tone, size: 23),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.tone});

  final String label;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTypography.caption(
          tone,
        ).copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _InlineDownloadProgress extends StatelessWidget {
  const _InlineDownloadProgress({required this.progress, required this.tone});

  final OfflineMapProgress progress;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final hasTotal = progress.requiredResourceCount > 0;
    final fraction = hasTotal
        ? progress.fraction.clamp(0.0, 1.0).toDouble()
        : null;
    final percent = fraction == null ? null : (fraction * 100).round();
    final label = hasTotal
        ? context.l10n.offlineMapProgress(
            progress.completedResourceCount,
            progress.requiredResourceCount,
          )
        : context.l10n.offlineMapStateDownloading;
    return Semantics(
      value: percent == null
          ? context.l10n.offlineMapStateDownloading
          : context.l10n.offlineMapProgressPercent(percent),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption(
                    AppColorTokens.of(context).textSecondary,
                  ),
                ),
              ),
              if (percent != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Text(
                  context.l10n.offlineMapProgressPercent(percent),
                  style: AppTypography.caption(
                    tone,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 6,
              color: tone,
              backgroundColor: tone.withValues(alpha: 0.13),
            ),
          ),
        ],
      ),
    );
  }
}

class _DownloadedDestinationDetailSheet extends StatelessWidget {
  const _DownloadedDestinationDetailSheet({
    required this.destination,
    required this.status,
    required this.tone,
    required this.progress,
    required this.storageText,
    required this.onPause,
    required this.onResume,
    required this.onRepair,
    required this.onDelete,
  });

  final OfflineDestinationRecord destination;
  final String status;
  final Color tone;
  final OfflineMapProgress? progress;
  final String storageText;
  final VoidCallback? onPause;
  final VoidCallback? onResume;
  final VoidCallback? onRepair;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        physics: appAdaptiveScrollPhysics(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _OfflineMapIcon(tone: tone),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          destination.destinationName,
                          style: AppTypography.sectionTitle(colors.textPrimary),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        _StatusPill(label: status, tone: tone),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: colors.surfaceSoft,
                  borderRadius: AppRadius.borderLg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      storageText,
                      style: AppTypography.body(colors.textPrimary),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      l10n.offlineMapFixedZoom,
                      style: AppTypography.bodySmall(colors.textSecondary),
                    ),
                    if (progress != null &&
                        (onPause != null || onResume != null)) ...[
                      const SizedBox(height: AppSpacing.md),
                      _InlineDownloadProgress(progress: progress!, tone: tone),
                    ],
                  ],
                ),
              ),
              if (onPause != null || onResume != null || onRepair != null) ...[
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onPause ?? onResume ?? onRepair,
                    icon: Icon(
                      onPause != null
                          ? Icons.pause_rounded
                          : onResume != null
                          ? Icons.play_arrow_rounded
                          : Icons.build_outlined,
                    ),
                    label: Text(
                      onPause != null
                          ? l10n.offlineMapPause
                          : onResume != null
                          ? l10n.offlineMapResume
                          : l10n.offlineMapRepair,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: colors.error),
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: Text(l10n.offlineMapDeleteAction),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Color _statusTone(AppColorTokens colors, OfflineDestinationState state) {
  return switch (state) {
    OfflineDestinationState.completed => colors.visited,
    OfflineDestinationState.downloadingActiveTheme ||
    OfflineDestinationState.downloadingOtherTheme => colors.planned,
    OfflineDestinationState.paused => colors.warning,
    OfflineDestinationState.partial ||
    OfflineDestinationState.repairRequired ||
    OfflineDestinationState.failed => colors.error,
    OfflineDestinationState.deleting => colors.textMuted,
    _ => colors.warning,
  };
}
