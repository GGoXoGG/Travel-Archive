import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import '../../../app/providers/dashboard_providers.dart';
import '../../../app/providers/critical_operation_provider.dart';
import '../../../app/providers/restore_providers.dart';
import '../../../app/design/app_design.dart';
import '../../../core/utils/share_sheet_origin.dart';
import '../../../app/navigation/app_route_contract.dart';
import '../../../core/services/backup_service.dart';
import '../../../core/database/database_failure.dart';
import '../../../core/services/encrypted_backup_container.dart';
import '../../../core/services/provider_log_sanitizer.dart';
import '../../../core/services/restore_service.dart';
import '../../../core/operations/reversible_operation.dart';
import '../../../core/utils/locale_formatters.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/app_screen_header.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/widgets/app_dialog.dart';
import '../application/backup_file_handoff.dart';
import 'backup_error_localizer.dart';
import 'premium_backup_lock.dart';

/// Backup Screen — create and share backup ZIP file.
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  BackupSizeEstimate? _estimate;
  bool _loadingEstimate = true;
  bool _estimateFailed = false;
  bool _creating = false;
  BackupResult? _result;
  bool _savingBackup = false;

  // Restore state
  bool _restoring = false;
  String _restoreStatus = '';
  double _restoreProgress = 0.0;
  RestoreResult? _restoreResult;
  OperationCancellationToken? _restoreCancellation;

  String _localizedProgressStatus(String status) {
    final l10n = context.l10n;
    final countMatch = RegExp(r'\((\d+)/(\d+)\)').firstMatch(status);
    final current = countMatch == null ? null : int.parse(countMatch.group(1)!);
    final total = countMatch == null ? null : int.parse(countMatch.group(2)!);
    if (status.startsWith('Preparing backup')) {
      return l10n.backupProgressPreparing;
    }
    if (status.startsWith('Adding database')) {
      return l10n.backupProgressAddingDatabase;
    }
    if (status.startsWith('Adding photos') &&
        current != null &&
        total != null) {
      return l10n.backupProgressAddingPhotos(current, total);
    }
    if (status.startsWith('Staging photos') &&
        current != null &&
        total != null) {
      return l10n.backupProgressAddingPhotos(current, total);
    }
    if (status.startsWith('Adding thumbnails') &&
        current != null &&
        total != null) {
      return l10n.backupProgressAddingThumbnails(current, total);
    }
    if (status.startsWith('Staging thumbnails') &&
        current != null &&
        total != null) {
      return l10n.backupProgressAddingThumbnails(current, total);
    }
    if (status.startsWith('Adding metadata')) {
      return l10n.backupProgressAddingMetadata;
    }
    if (status.startsWith('Creating ZIP')) {
      return l10n.backupProgressCreatingArchive;
    }
    if (status.startsWith('Backup complete')) {
      return l10n.backupProgressComplete;
    }
    if (status.startsWith('Deriving encryption')) {
      return l10n.backupProgressDerivingKey;
    }
    if (status.startsWith('Encrypting backup')) {
      return l10n.backupProgressEncrypting;
    }
    if (status.startsWith('Encrypted backup complete')) {
      return l10n.backupProgressEncrypted;
    }
    if (status.startsWith('Reading backup')) return l10n.backupProgressReading;
    if (status.startsWith('Restoring database')) {
      return l10n.backupProgressRestoringDatabase;
    }
    if (status.startsWith('Restoring photos') &&
        current != null &&
        total != null) {
      return l10n.backupProgressRestoringPhotos(current, total);
    }
    if (status.startsWith('Restoring thumbnails') &&
        current != null &&
        total != null) {
      return l10n.backupProgressRestoringThumbnails(current, total);
    }
    if (status.startsWith('Finalizing')) return l10n.backupProgressFinalizing;
    if (status.startsWith('Restore complete')) {
      return l10n.backupProgressRestoreComplete;
    }
    if (status.startsWith('Decrypting backup')) {
      return l10n.backupProgressDecrypting;
    }
    if (status.startsWith('Encrypted backup verified')) {
      return l10n.backupProgressVerified;
    }
    if (status.startsWith('Inspecting backup') ||
        status.startsWith('Verifying database') ||
        status.startsWith('Database verified') ||
        status.startsWith('Backup verified')) {
      return l10n.backupProgressVerified;
    }
    if (status.startsWith('Verifying photos') ||
        status.startsWith('Verifying thumbnails') ||
        status.startsWith('Checking backup media')) {
      return l10n.backupProgressReading;
    }
    if (status.startsWith('Preparing additive import') ||
        status.startsWith('Merging countries') ||
        status.startsWith('Merging places') ||
        status.startsWith('Merging trips') ||
        status.startsWith('Merging visits') ||
        status.startsWith('Merging Travel Books')) {
      return l10n.backupProgressRestoringDatabase;
    }
    if (status.startsWith('Backup merged') ||
        status.startsWith('Backup was already merged')) {
      return l10n.backupProgressRestoreComplete;
    }
    // Progress callbacks are an internal service protocol. Never expose an
    // unknown locale-neutral status string directly to the user.
    return _restoring ? l10n.backupRestoreStarting : l10n.backupStarting;
  }

  @override
  void initState() {
    super.initState();
    _loadEstimate();
  }

  Future<void> _loadEstimate() async {
    setState(() {
      _loadingEstimate = true;
      _estimateFailed = false;
    });
    try {
      final service = ref.read(backupServiceProvider);
      final estimate = await service.estimateBackupSize();
      if (mounted) {
        setState(() {
          _estimate = estimate;
          _loadingEstimate = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadingEstimate = false;
          _estimateFailed = true;
        });
      }
    }
  }

  Future<void> _createBackup({String? password}) async {
    if (_creating) return;

    final cancellation = OperationCancellationToken();
    final criticalOperation = ref
        .read(appCriticalOperationProvider.notifier)
        .begin(
          kind: AppCriticalOperationKind.backup,
          title: context.l10n.backupInProgress,
          detail: context.l10n.backupStarting,
          onCancel: cancellation.cancel,
        );
    setState(() {
      _creating = true;
      _result = null;
    });

    final service = ref.read(backupServiceProvider);
    try {
      final result = password == null
          ? await service.exportBackup(
              fileNameLabel: context.l10n.backupFileNameLabel,
              onProgress: (status, progress) {
                if (mounted) {
                  final localizedStatus = _localizedProgressStatus(status);
                  criticalOperation.update(
                    detail: localizedStatus,
                    progress: progress,
                  );
                }
              },
              cancellationToken: cancellation,
            )
          : await service.exportEncryptedBackup(
              password: password,
              fileNameLabel: context.l10n.backupFileNameLabel,
              onProgress: (status, progress) {
                if (mounted) {
                  final localizedStatus = _localizedProgressStatus(status);
                  criticalOperation.update(
                    detail: localizedStatus,
                    progress: progress,
                  );
                }
              },
              cancellationToken: cancellation,
            );

      if (mounted) {
        setState(() {
          _creating = false;
          _result = result;
        });

        if (result.success) {
          // Clean up old backups
          await service.cleanupOldBackups();
        }
      }
    } catch (_) {
      PrivacyDiagnostics.event('backup_create_presentation_failed');
      if (mounted) {
        setState(() {
          _creating = false;
          _result = const BackupResult(success: false);
        });
      }
    } finally {
      criticalOperation.close();
      cancellation.dispose();
    }
  }

  Future<void> _createEncryptedBackup() async {
    final password = await _promptBackupPassword(confirm: true);
    if (password == null) return;
    await _createBackup(password: password);
  }

  Future<String?> _promptBackupPassword({
    required bool confirm,
    Future<bool> Function(String password)? verifyRestorePassword,
  }) async {
    final value = await showAppDialog<String>(
      context: context,
      builder: (_) => PremiumBackupLockDialog(
        confirm: confirm,
        verifyRestorePassword: verifyRestorePassword,
      ),
    );
    return value;
  }

  Future<void> _shareBackup() async {
    if (_result?.filePath == null) return;

    await SharePlus.instance.share(
      ShareParams(
        sharePositionOrigin: shareSheetOrigin(context),
        files: [XFile(_result!.filePath!)],
        subject: context.l10n.backupSubject,
        text: context.l10n.backupShareText(
          _result!.sizeFormatted ?? context.l10n.backupUnknown,
        ),
      ),
    );
  }

  /// Moves the temporary archive to a user-chosen, persistent location.
  ///
  /// Exports are assembled in the app cache. Showing the system document
  /// picker here makes the separate, explicit storage step visible instead of
  /// implying that a temporary export is already a durable backup.
  Future<void> _saveBackup() async {
    final result = _result;
    final filePath = result?.filePath;
    if (_savingBackup || filePath == null) return;

    final l10n = context.l10n;
    final shareOrigin = shareSheetOrigin(context);
    final source = File(filePath);
    try {
      if (!await source.exists()) {
        if (mounted) {
          AppFeedback.showStatus(
            context,
            kind: AppFeedbackKind.error,
            title: l10n.backupSaveFailed,
          );
        }
        return;
      }

      setState(() => _savingBackup = true);
      final fileName = result!.fileName ?? source.uri.pathSegments.last;
      var handedOff = false;
      if (Platform.isAndroid) {
        handedOff = await saveBackupToAndroidFiles(
          source: source,
          displayName: fileName,
        );
      } else if (Platform.isIOS) {
        // iOS exposes its Files destinations through the native export sheet.
        // Keep the source path streaming-friendly for potentially large
        // archives instead of materializing the file in Dart heap memory.
        await SharePlus.instance.share(
          ShareParams(
            sharePositionOrigin: shareOrigin,
            files: [XFile(source.path)],
            subject: l10n.backupSubject,
            text: l10n.backupShareText(
              result.sizeFormatted ?? l10n.backupUnknown,
            ),
          ),
        );
        return;
      } else {
        // file_picker writes the supplied bytes itself. Backups can be very
        // large, so keep the existing streaming/atomic-copy contract by asking
        // for a destination directory instead of materializing the archive in
        // Dart heap memory.
        final savedDirectory = await FilePicker.getDirectoryPath(
          dialogTitle: l10n.backupCloudSaveAction,
        );
        if (savedDirectory != null) {
          final destination = File(p.join(savedDirectory, fileName));
          await persistBackupFileAtomically(
            source: source,
            destination: destination,
          );
          handedOff = true;
        }
      }
      if (handedOff && mounted) {
        AppFeedback.showStatus(
          context,
          kind: AppFeedbackKind.saved,
          title: l10n.backupSaved,
          detail: fileName,
        );
      }
    } catch (_) {
      if (mounted) {
        AppFeedback.showStatus(
          context,
          kind: AppFeedbackKind.error,
          title: l10n.backupSaveFailed,
        );
      }
    } finally {
      if (mounted) setState(() => _savingBackup = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    final hasBackupResult = _result != null && !_creating;

    return PopScope(
      canPop: !_restoring,
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: colors.appBackground,
            body: AppContentFrame(
              role: AppContentRole.settings,
              child: SafeArea(
                child: Column(
                  children: [
                    AppScreenHeader(
                      family: AppScreenHeaderFamily.child,
                      title: l10n.backupTitle,
                      leading: const AppRouteLeadingButton(
                        fallbackLocation: '/settings',
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.pageHorizontal,
                          AppSpacing.headerToContent,
                          AppSpacing.pageHorizontal,
                          AppSpacing.xxxl,
                        ),
                        children: [
                          _buildEstimateCard(),
                          const SizedBox(height: AppSpacing.xl),
                          if (!_creating && hasBackupResult) ...[
                            _buildBackupResultCard(),
                            const SizedBox(height: AppSpacing.md),
                            _result?.success == true
                                ? _buildShareActions()
                                : _buildCreateActions(retry: true),
                          ] else if (!_creating && !_restoring)
                            _buildCreateActions(),
                          const SizedBox(height: AppSpacing.xxxl),
                          _buildRestoreSection(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_restoring) _buildRestoreProgressOverlay(),
        ],
      ),
    );
  }

  Widget _buildEstimateCard() {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    return EditorialCard(
      elevated: false,
      surfaceRole: AppSurfaceRole.utilityCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.backupContents,
            style: AppTypography.cardTitle(colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            l10n.backupContentsSummary,
            style: AppTypography.bodySmall(colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          if (_loadingEstimate)
            _buildEstimateLoading()
          else if (_estimateFailed)
            _buildEstimateFailure()
          else ...[
            _buildEstimateRow(
              icon: Icons.photo_library_outlined,
              label: l10n.backupPhotos,
              value: l10n.backupFiles(_estimate?.photoCount ?? 0),
            ),
            const Divider(height: AppSpacing.lg, thickness: 0.7),
            _buildEstimateRow(
              icon: Icons.auto_stories_outlined,
              label: l10n.backupMemories,
              value: l10n.backupMemoryCount(_estimate?.memoryCount ?? 0),
            ),
            const Divider(height: AppSpacing.lg, thickness: 0.7),
            _buildEstimateRow(
              icon: Icons.menu_book_outlined,
              label: l10n.homeTravelBooksTitle,
              value: l10n.backupTravelBookCount(
                _estimate?.travelBookCount ?? 0,
              ),
            ),
            const Divider(height: AppSpacing.lg, thickness: 0.7),
            _buildEstimateRow(
              icon: Icons.archive_outlined,
              label: l10n.backupEstimatedSize,
              value: _estimate?.sizeFormatted ?? l10n.backupUnknown,
              accent: true,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEstimateLoading() {
    final colors = AppColorTokens.of(context);
    return Semantics(
      liveRegion: true,
      label: context.l10n.backupStarting,
      child: Column(
        children: [
          for (var index = 0; index < 4; index++) ...[
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: colors.surfaceSoft,
                    borderRadius: AppRadius.borderSm,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Container(
                    height: 11,
                    decoration: BoxDecoration(
                      color: colors.surfaceSoft,
                      borderRadius: AppRadius.borderXs,
                    ),
                  ),
                ),
              ],
            ),
            if (index < 2) const Divider(height: AppSpacing.lg, thickness: 0.7),
          ],
        ],
      ),
    );
  }

  Widget _buildEstimateFailure() {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: colors.warning),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              l10n.backupEstimateUnavailable,
              style: AppTypography.bodySmall(colors.textSecondary),
            ),
          ),
          TextButton(onPressed: _loadEstimate, child: Text(l10n.commonRetry)),
        ],
      ),
    );
  }

  Widget _buildEstimateRow({
    required IconData icon,
    required String label,
    required String value,
    bool accent = false,
  }) {
    final colors = AppColorTokens.of(context);
    final foreground = accent ? colors.accentWarm : colors.iconMuted;
    return Semantics(
      label: '$label: $value',
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: foreground.withValues(alpha: 0.11),
              borderRadius: AppRadius.borderSm,
            ),
            child: Icon(icon, size: 18, color: foreground),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              label,
              style: AppTypography.bodySmall(colors.textSecondary),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySmall(
                accent ? colors.accentWarm : colors.textPrimary,
              ).copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCreateActions({bool retry = false}) {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    final encryptedLabel = retry
        ? l10n.backupCreateNewEncrypted
        : l10n.backupCloudCreateEncrypted;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          button: true,
          label: l10n.backupPlainZipTitle,
          child: EditorialCard(
            onTap: _loadingEstimate ? null : _createBackup,
            elevated: false,
            surfaceRole: AppSurfaceRole.utilityCard,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.surfaceSoft,
                    borderRadius: AppRadius.borderSm,
                  ),
                  child: Icon(
                    Icons.archive_outlined,
                    color: colors.iconPrimary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.backupPlainZipTitle,
                        style: AppTypography.body(
                          colors.textPrimary,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        l10n.backupPlainZipSubtitle,
                        style: AppTypography.bodySmall(colors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Icon(Icons.chevron_right_rounded, color: colors.iconMuted),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          button: true,
          label: encryptedLabel,
          child: EditorialCard(
            onTap: _loadingEstimate ? null : _createEncryptedBackup,
            elevated: false,
            surfaceRole: AppSurfaceRole.utilityCard,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.surfaceSoft,
                    borderRadius: AppRadius.borderSm,
                  ),
                  child: Icon(
                    retry ? Icons.refresh_rounded : Icons.lock_outline_rounded,
                    color: colors.iconPrimary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        encryptedLabel,
                        style: AppTypography.body(
                          colors.textPrimary,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        l10n.backupEncryptedSummary,
                        style: AppTypography.bodySmall(colors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Icon(Icons.chevron_right_rounded, color: colors.iconMuted),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBackupResultCard() {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    final result = _result!;
    final cancelled = result.cancelled;
    final success = result.success;
    final tone = success
        ? colors.success
        : cancelled
        ? colors.warning
        : colors.error;
    final title = success
        ? l10n.backupCreated
        : cancelled
        ? l10n.backupCancelledTitle
        : l10n.backupFailed;
    final detail = success
        ? l10n.backupSizeAndPhotos(
            result.sizeFormatted ?? l10n.backupUnknown,
            result.photoCount ?? 0,
          )
        : cancelled
        ? l10n.backupCancelledBody
        : localizedBackupFailure(
            l10n,
            stage: BackupFailureStage.create,
            safeMessage: result.error,
            backupOutcome: result.outcome,
          );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.10),
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: tone.withValues(alpha: 0.30)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Semantics(
          container: true,
          liveRegion: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                success
                    ? Icons.check_circle_outline_rounded
                    : cancelled
                    ? Icons.pause_circle_outline_rounded
                    : Icons.error_outline_rounded,
                color: tone,
                size: 28,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.cardTitle(colors.textPrimary),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    if (success && result.fileName != null) ...[
                      Text(
                        result.fileName!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall(colors.textSecondary),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                    ],
                    Text(
                      detail,
                      style: AppTypography.bodySmall(colors.textSecondary),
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

  Widget _buildShareActions() {
    final l10n = context.l10n;
    return Column(
      children: [
        EditorialPrimaryButton(
          expand: true,
          onPressed: _savingBackup ? null : _saveBackup,
          isLoading: _savingBackup,
          icon: Icons.save_alt_outlined,
          label: l10n.backupSave,
        ),
        const SizedBox(height: AppSpacing.sm),
        EditorialSecondaryButton(
          expand: true,
          onPressed: _savingBackup ? null : _shareBackup,
          icon: Icons.ios_share_rounded,
          label: l10n.backupShare,
        ),
      ],
    );
  }

  Widget _buildRestoreSection() {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.backupRestoreSectionTitle,
          style: AppTypography.sectionTitle(colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          l10n.backupRestoreSectionSubtitle,
          style: AppTypography.bodySmall(colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        if (!_restoring) ...[
          if (_restoreResult != null) ...[
            _buildRestoreResultCard(),
            const SizedBox(height: AppSpacing.sm),
          ],
          EditorialCard(
            elevated: false,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colors.surfaceSoft,
                        borderRadius: AppRadius.borderSm,
                      ),
                      child: Icon(
                        Icons.restore_rounded,
                        color: colors.iconPrimary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.backupRestoreWarning,
                        style: AppTypography.bodySmall(colors.textSecondary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                EditorialSecondaryButton(
                  expand: true,
                  onPressed: _creating ? null : _pickAndRestore,
                  icon: Icons.folder_open_outlined,
                  label: l10n.backupRestoreButton,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // --- Restore Methods ---

  Future<void> _pickAndRestore() async {
    PreparedBackup? prepared;
    final cancellation = OperationCancellationToken();
    try {
      // Android converts custom extensions to MIME types. Since .mmbak has
      // no registered MIME type, filtering for zip + mmbak hides encrypted
      // backups. Accept documents here and validate their actual container
      // bytes below and in the restore coordinator.
      final result = await FilePicker.pickFile(type: FileType.any);
      if (result == null) return;

      final filePath = result.path;
      if (filePath == null) return;
      final selected = File(filePath);
      final containerKind = await EncryptedBackupContainer.detectFileKind(
        selected,
      );
      final encrypted =
          containerKind == BackupContainerKind.encrypted ||
          (containerKind == BackupContainerKind.unknown &&
              EncryptedBackupContainer.looksEncryptedPath(filePath));
      final coordinator = ref.read(restoreCoordinatorProvider);
      final password = encrypted
          ? await _promptBackupPassword(
              confirm: false,
              verifyRestorePassword: (candidate) async {
                try {
                  await coordinator.verifyEncryptedBackupPassword(
                    filePath,
                    password: candidate,
                  );
                  return true;
                } on EncryptedBackupException {
                  return false;
                }
              },
            )
          : null;
      if (encrypted && password == null) return;

      setState(() {
        _restoring = true;
        _restoreStatus = context.l10n.backupRestoreStarting;
        _restoreProgress = 0.0;
        _restoreResult = null;
        _restoreCancellation = cancellation;
      });

      prepared = await coordinator.prepareAdditiveImport(
        filePath,
        password: password,
        cancellationToken: cancellation,
        onProgress: (status, progress) {
          if (!mounted) return;
          setState(() {
            _restoreStatus = _localizedProgressStatus(status);
            _restoreProgress = progress;
          });
        },
      );

      if (!mounted) return;
      final readyPrepared = prepared;
      setState(() {
        _restoring = false;
        _restoreCancellation = null;
      });
      final validation = readyPrepared.validation;
      final exportedAt = validation.exportedAt == null
          ? null
          : DateTime.tryParse(validation.exportedAt!)?.toLocal();
      final colors = AppColorTokens.of(context);
      final confirmed = await showAppDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: colors.surface,
          surfaceTintColor: Colors.transparent,
          title: Text(
            context.l10n.backupRestoreConfirmTitle,
            style: AppTypography.sectionTitle(colors.textPrimary),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.backupRestoreWarning,
                style: AppTypography.bodySmall(colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: colors.surfaceSoft,
                  borderRadius: AppRadius.borderSm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.backupRestorePhotos(validation.photoCount),
                      style: AppTypography.bodySmall(colors.textSecondary),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      '${context.l10n.backupMemories}: '
                      '${context.l10n.backupMemoryCount(validation.memoryCount)}',
                      style: AppTypography.bodySmall(colors.textSecondary),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      context.l10n.backupRestoreSize(validation.sizeFormatted),
                      style: AppTypography.bodySmall(colors.textSecondary),
                    ),
                    if (exportedAt != null) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        context.l10n.backupRestoreExported(
                          '${LocaleFormatters.longDate(context, exportedAt)}, '
                          '${LocaleFormatters.time(context, exportedAt)}',
                        ),
                        style: AppTypography.bodySmall(colors.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(
                backgroundColor: colors.primaryActionDark,
                foregroundColor: colors.primaryActionForeground,
              ),
              child: Text(context.l10n.backupRestoreButton),
            ),
          ],
        ),
      );

      if (confirmed != true) {
        return;
      }
      if (!mounted) return;
      setState(() {
        _restoring = true;
        _restoreStatus = context.l10n.backupRestoreStarting;
        _restoreProgress = 0.90;
        _restoreCancellation = cancellation;
      });
      await _startRestore(readyPrepared, cancellation);
    } on OperationCancelledException {
      if (mounted) setState(() => _restoring = false);
    } on EncryptedBackupException catch (error) {
      if (!mounted) return;
      setState(() => _restoring = false);
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: localizedBackupFailure(
          context.l10n,
          stage: BackupFailureStage.restore,
          error: error,
        ),
      );
    } on DatabaseFailure catch (error) {
      if (!mounted) return;
      setState(() => _restoring = false);
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: localizedBackupFailure(
          context.l10n,
          stage: BackupFailureStage.restore,
          error: error,
        ),
      );
    } catch (_) {
      PrivacyDiagnostics.event('backup_restore_picker_failed');
      if (!mounted) return;
      setState(() => _restoring = false);
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: localizedBackupFailure(
          context.l10n,
          stage: BackupFailureStage.restore,
        ),
      );
    } finally {
      await prepared?.dispose();
      if (mounted) {
        setState(() => _restoreCancellation = null);
      }
      cancellation.dispose();
    }
  }

  Future<void> _startRestore(
    PreparedBackup prepared,
    OperationCancellationToken cancellation,
  ) async {
    final restoreCoordinator = ref.read(restoreCoordinatorProvider);
    final result = await restoreCoordinator.mergePreparedBackup(
      prepared,
      cancellationToken: cancellation,
      onProgress: (status, progress) {
        if (!mounted) return;
        setState(() {
          _restoreStatus = _localizedProgressStatus(status);
          _restoreProgress = progress;
        });
      },
    );

    if (!mounted) return;
    if (cancellation.isCancelled) {
      setState(() {
        _restoring = false;
        _restoreResult = null;
      });
      return;
    }
    setState(() {
      _restoring = false;
      _restoreResult = result;
    });

    AppFeedback.showStatus(
      context,
      kind: result.success ? AppFeedbackKind.saved : AppFeedbackKind.error,
      title: result.success
          ? context.l10n.backupRestoreDone
          : localizedBackupFailure(
              context.l10n,
              stage: BackupFailureStage.restore,
              safeMessage: result.error,
              restoreOutcome: result.outcome,
            ),
    );
  }

  Widget _buildRestoreProgressOverlay() {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    final percent = LocaleFormatters.percentage(context, _restoreProgress);
    return Positioned.fill(
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            ModalBarrier(
              dismissible: false,
              color: colors.scrim,
              semanticsLabel: l10n.backupRestoring,
            ),
            SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: EditorialCard(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Semantics(
                        container: true,
                        liveRegion: true,
                        label: '$_restoreStatus, $percent',
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                SizedBox.square(
                                  dimension: 34,
                                  child: CircularProgressIndicator(
                                    value: _restoreProgress > 0
                                        ? _restoreProgress
                                        : null,
                                    strokeWidth: 2.5,
                                    color: colors.planned,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    l10n.backupRestoring,
                                    style: AppTypography.cardTitle(
                                      colors.textPrimary,
                                    ),
                                  ),
                                ),
                                Text(
                                  percent,
                                  style: AppTypography.buttonLabel(
                                    colors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              _restoreStatus,
                              style: AppTypography.bodySmall(
                                colors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            AppFeedback.progress(
                              label: '$_restoreStatus, $percent',
                              value: _restoreProgress,
                              color: colors.planned,
                              backgroundColor: colors.surfaceSoft,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            SizedBox(
                              width: double.infinity,
                              child: TextButton.icon(
                                onPressed: _restoreCancellation?.cancel,
                                icon: const Icon(Icons.close_rounded, size: 18),
                                label: Text(context.l10n.commonCancel),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRestoreResultCard() {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    final success = _restoreResult?.success ?? false;
    final tone = success ? colors.success : colors.error;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.10),
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: tone.withValues(alpha: 0.30)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              success
                  ? Icons.check_circle_outline_rounded
                  : Icons.error_outline_rounded,
              color: tone,
              size: 25,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    success
                        ? l10n.backupRestoreComplete
                        : l10n.backupRestoreFailed,
                    style: AppTypography.body(
                      colors.textPrimary,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    success
                        ? l10n.backupRestoreMergeSummary(
                            _restoreResult!.memoriesImported,
                            _restoreResult!.placesImported,
                            _restoreResult!.photosRestored,
                            _restoreResult!.duplicatesSkipped,
                          )
                        : l10n.backupUnknown,
                    style: AppTypography.bodySmall(colors.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
