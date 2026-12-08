import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/providers/dashboard_providers.dart';
import 'app/providers/database_providers.dart';
import 'app/providers/geographic_providers.dart';
import 'app/providers/offline_map_providers.dart';
import 'app/providers/operations_providers.dart';
import 'app/providers/settings_providers.dart';
import 'app/providers/trash_providers.dart';
import 'app/providers/travel_book_providers.dart';
import 'core/database/database_failure.dart';
import 'core/media/photo_image_policy.dart';
import 'core/performance/performance_diagnostics.dart';
import 'core/performance/startup_performance_probe.dart';
import 'core/services/backup_merge_service.dart';
import 'core/services/bundled_asset_licenses.dart';
import 'core/services/encrypted_backup_container.dart';
import 'core/services/provider_log_sanitizer.dart';
import 'core/services/restore_service.dart';
import 'core/services/recovery_marker.dart';
import 'core/services/search_history_service.dart';
import 'l10n/app_localizations.dart';

final PhotoImageCacheLifecycleObserver _photoImageCacheObserver =
    PhotoImageCacheLifecycleObserver();

void main() async {
  runZonedGuarded(
    () async {
      final startupSw = Stopwatch()..start();
      int startupLap(String label, {bool native = false}) {
        final ms = startupSw.elapsedMilliseconds;
        PerformanceDiagnostics.instant(
          'startup',
          label,
          fields: <String, Object?>{'elapsedMs': ms, 'nativeBridge': native},
        );
        if (kDebugMode || kProfileMode) {
          debugPrint('⏱ STARTUP [$label] ${ms}ms');
        }
        if (native) {
          unawaited(StartupPerformanceProbe.mark(label, dartElapsedMs: ms));
        }
        return ms;
      }

      WidgetsFlutterBinding.ensureInitialized();
      registerBundledAssetLicenses();
      PerformanceDiagnostics.bootstrap();
      startupLap('dart_anchor', native: true);
      late void Function(List<ui.FrameTiming>) firstFrameTimingCallback;
      firstFrameTimingCallback = (timings) {
        if (timings.isEmpty) return;
        WidgetsBinding.instance.removeTimingsCallback(firstFrameTimingCallback);
        final timing = timings.first;
        final elapsedMs = startupLap('first_frame_timing', native: true);
        PerformanceDiagnostics.instant(
          'startup',
          'first_frame_detail',
          fields: <String, Object?>{
            'elapsedMs': elapsedMs,
            'buildUs': timing.buildDuration.inMicroseconds,
            'rasterUs': timing.rasterDuration.inMicroseconds,
            'totalUs': timing.totalSpan.inMicroseconds,
          },
        );
        if (kDebugMode || kProfileMode) {
          debugPrint(
            '⏱ STARTUP [first_frame_timing_detail] '
            'elapsedMs=$elapsedMs '
            'buildUs=${timing.buildDuration.inMicroseconds} '
            'rasterUs=${timing.rasterDuration.inMicroseconds} '
            'totalUs=${timing.totalSpan.inMicroseconds}',
          );
        }
      };
      WidgetsBinding.instance.addTimingsCallback(firstFrameTimingCallback);
      PrivacyDiagnostics.installFlutterLogPolicy();

      // These clean-launch prerequisites are independent. Start plugin/file
      // discovery before waiting for locale symbols so the first-frame barrier
      // is the maximum of the tasks rather than their serial sum.
      final prefsFuture = SharedPreferences.getInstance();
      final restoreRecoveryRequiredFuture = RecoveryMarker.exists();
      final operationRecoveryRequiredFuture =
          _readOperationRecoveryRequiredConservatively();
      final operationMarkerProtocolFuture =
          _readOperationMarkerProtocolConservatively();
      await initializeDateFormatting();
      startupLap('date_formatting');

      FlutterError.onError = (FlutterErrorDetails details) {
        if (kDebugMode) FlutterError.presentError(details);
        PrivacyDiagnostics.error(
          'flutter_error',
          details.exception,
          details.stack,
        );
      };
      ui.PlatformDispatcher.instance.onError = (error, stackTrace) {
        PrivacyDiagnostics.error('platform_error', error, stackTrace);
        return true;
      };

      _photoImageCacheObserver.install();

      final prefs = await prefsFuture;
      startupLap('shared_prefs');

      // Normal clean launch checks only tiny durable recovery signals. Full restore
      // scanning is exceptional and runs only after an interruptible mutation.
      final restoreRecoveryRequired = await restoreRecoveryRequiredFuture;
      final operationRecoveryHint = await operationRecoveryRequiredFuture;
      final operationMarkerProtocolReady = await operationMarkerProtocolFuture;
      startupLap('recovery_markers', native: true);
      if (restoreRecoveryRequired) {
        final restoreRecovery = await RestoreService()
            .recoverInterruptedRestoresAtStartup();
        startupLap('restore_recovery');
        if (!restoreRecovery.isSafe) {
          runApp(const _RestoreRecoveryFailureApp());
          return;
        }
      }

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          searchHistoryServiceProvider.overrideWithValue(
            SearchHistoryService(prefs),
          ),
        ],
      );
      startupLap('provider_container');

      // The operation journal remains the recovery source of truth, but a
      // durable write-before-journal marker lets a proven-clean launch avoid
      // opening SQLite before runApp. The protocol sentinel forces one legacy
      // bootstrap probe after upgrading from builds that had no marker.
      var operationRecoveryRequired = false;
      if (operationRecoveryHint || !operationMarkerProtocolReady) {
        final startupDb = container.read(databaseProvider);
        startupLap('db_provider_read', native: true);
        operationRecoveryRequired =
            (await startupDb
                .customSelect(
                  "SELECT 1 FROM patch5_operation_journal WHERE state IN "
                  "('created','prepared','executing','filesStaged','databaseCommitted',"
                  "'committed','undoPending','undoing','recoveryRequired') LIMIT 1",
                )
                .getSingleOrNull()) !=
            null;
        startupLap('db_recovery_probe', native: true);

        if (operationRecoveryRequired) {
          // Legacy active rows predate the marker protocol. Establish the dirty
          // hint before declaring the protocol bootstrapped, so a crash during
          // recovery cannot turn into a false clean launch.
          if (!operationRecoveryHint) {
            await OperationRecoveryMarker.markRequired();
          }
        } else if (operationRecoveryHint) {
          await OperationRecoveryMarker.clearRequired();
        }
        await OperationRecoveryMarker.markProtocolInitialized();
      } else {
        startupLap('db_recovery_probe_skipped_clean', native: true);
      }

      if (restoreRecoveryRequired || operationRecoveryRequired) {
        final startupSafe = await _runCriticalStartupTasks(container);
        startupLap('critical_startup_tasks');
        if (!startupSafe) {
          container.dispose();
          runApp(const _RestoreRecoveryFailureApp());
          return;
        }
        if (restoreRecoveryRequired) await RecoveryMarker.clear();
      }

      final onboardingService = container.read(onboardingServiceProvider);
      var isFirstLaunch = !onboardingService.hasSeenOnboarding();
      if (isFirstLaunch) {
        final db = container.read(databaseProvider);
        final content = await db
            .customSelect(
              'SELECT EXISTS(SELECT 1 FROM memory_entries) OR EXISTS(SELECT 1 FROM trips) OR EXISTS(SELECT 1 FROM travel_book_projects) AS present',
            )
            .getSingle();
        if (content.read<int>('present') != 0) {
          await onboardingService.markCompleted();
          isFirstLaunch = false;
        }
      }
      if (isFirstLaunch) {
        PrivacyDiagnostics.event('onboarding_first_launch');
      }
      startupLap('pre_runApp_total', native: true);

      runApp(
        UncontrolledProviderScope(
          container: container,
          child: MemoryMapApp(showOnboarding: isFirstLaunch),
        ),
      );
      startupLap('runApp_called', native: true);

      WidgetsBinding.instance.addPostFrameCallback((_) {
        startupLap('first_flutter_frame_callback', native: true);
        unawaited(_runDeferredStartupTasks(container));
      });
    },
    (error, stackTrace) {
      PrivacyDiagnostics.error('uncaught_error', error, stackTrace);
    },
  );
}

Future<bool> _readOperationRecoveryRequiredConservatively() async {
  try {
    return await OperationRecoveryMarker.isRequired();
  } catch (error, stackTrace) {
    PrivacyDiagnostics.error(
      'operation_recovery_marker_read_failed',
      error,
      stackTrace,
      lifecyclePhase: 'startup',
    );
    // Marker I/O failure must never turn a dirty launch into a false clean one.
    return true;
  }
}

Future<bool> _readOperationMarkerProtocolConservatively() async {
  try {
    return await OperationRecoveryMarker.isProtocolInitialized();
  } catch (error, stackTrace) {
    PrivacyDiagnostics.error(
      'operation_recovery_protocol_read_failed',
      error,
      stackTrace,
      lifecyclePhase: 'startup',
    );
    // Force the authoritative SQLite bootstrap probe.
    return false;
  }
}

class _RestoreRecoveryFailureApp extends StatelessWidget {
  const _RestoreRecoveryFailureApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      supportedLocales: MemoryMapLocalizations.supportedLocales,
      localizationsDelegates: const [
        MemoryMapLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                context.l10n.restoreRecoveryBlockedMessage,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _runDeferredStartupTasks(ProviderContainer container) async {
  // Neither diagnostic file discovery nor fast-follow geographic activation is
  // required for the first Flutter frame. Start them together after paint.
  await Future.wait<void>(<Future<void>>[
    (() async {
      try {
        final decision = await container
            .read(atlasQualityServiceProvider)
            .ensureConfigured();
        PrivacyDiagnostics.event(
          'atlas_quality_classified',
          count: decision.score,
        );
      } catch (error, stackTrace) {
        // Atlas still opens at the service's deterministic 1.50 fallback.
        PrivacyDiagnostics.error(
          'atlas_quality_classification_failed',
          error,
          stackTrace,
          lifecyclePhase: 'deferred-startup',
        );
      }
    })(),
    (() async {
      try {
        await container.read(geoActivationProvider.future);
        PrivacyDiagnostics.event('geographic_package_activated');
      } catch (error, stackTrace) {
        PrivacyDiagnostics.error(
          'geographic_package_activation_failed',
          error,
          stackTrace,
          lifecyclePhase: 'deferred-startup',
        );
      }
    })(),
    (() async {
      try {
        final supportDirectory = await getApplicationSupportDirectory();
        PrivacyDiagnostics.configureLocalSinkPath(
          '${supportDirectory.path}/diagnostics/memory_map.ndjson',
        );
        PerformanceDiagnostics.configureReportPath(
          '${supportDirectory.path}/diagnostics/'
          '${PerformanceDiagnostics.reportFileName}',
        );
      } catch (error, stackTrace) {
        PrivacyDiagnostics.error(
          'diagnostic_sink_initialization_failed',
          error,
          stackTrace,
          lifecyclePhase: 'deferred-startup',
        );
      }
    })(),
  ]);

  final db = container.read(databaseProvider);
  await _runStartupMaintenance(
    db.performIdleMaintenance,
    event: 'database_idle_maintenance_failed',
  );

  // These maintenance operations share no transaction boundary. A malformed
  // recovery journal record must not suppress unrelated, idempotent cleanup.
  await _runStartupMaintenance(
    () => container.read(trashServiceProvider).purgeExpired(),
    event: 'trash_maintenance_failed',
  );
  await _runStartupMaintenance(
    () => container
        .read(mediaOrphanReclamationServiceProvider)
        .reclaimUnownedAssets(),
    event: 'media_orphan_reclamation_failed',
  );
  await _runStartupMaintenance(
    () => container
        .read(travelBookPdfExportServiceProvider)
        .cleanupPartialOutputs(),
    event: 'travel_book_partial_cleanup_failed',
  );
  await _runStartupMaintenance(
    () => container.read(backupServiceProvider).cleanupPartialExports(),
    event: 'backup_partial_cleanup_failed',
  );
  await _runStartupMaintenance(() async {
    final directory = await getApplicationDocumentsDirectory();
    await BackupMergeService.cleanupOrphanedImportFiles(
      database: db,
      appDirectory: directory,
    );
    final temporary = await getTemporaryDirectory();
    await EncryptedBackupContainer.cleanupStagedDecryptions(temporary);
  }, event: 'backup_import_cleanup_failed');

  try {
    final offlineMaps = container.read(offlineMapRepositoryProvider);
    await offlineMaps.configureNativePolicy();
    // Native packs are the source of truth after a restart or restore.
    // Reconciliation never starts a download by itself.
    final report = await offlineMaps.reconcile();
    PrivacyDiagnostics.event(
      'offline_map_reconciled',
      count: report.reconciledCities + report.orphanNativeRegionIds.length,
    );
  } catch (error, stackTrace) {
    PrivacyDiagnostics.error(
      'offline_map_reconciliation_failed',
      error,
      stackTrace,
      lifecyclePhase: 'deferred-startup',
    );
  }

  try {
    final sessionService = container.read(sessionServiceProvider);
    final session = await sessionService.restoreSession();
    if (session != null) {
      await sessionService.validateSession(db);
      PrivacyDiagnostics.event('session_restored');
    }
  } catch (error, stackTrace) {
    PrivacyDiagnostics.error(
      'session_restore_failed',
      error,
      stackTrace,
      lifecyclePhase: 'deferred-startup',
    );
  }

  try {
    final draftService = container.read(memoryDraftServiceProvider);
    final draft = await draftService.loadDraft();
    if (draft != null && draft.isEmpty) {
      await draftService.clearDraft();
      PrivacyDiagnostics.event('empty_draft_cleaned');
    }
  } catch (error, stackTrace) {
    PrivacyDiagnostics.error(
      'draft_cleanup_failed',
      error,
      stackTrace,
      lifecyclePhase: 'deferred-startup',
    );
  }

  PrivacyDiagnostics.event('deferred_startup_tasks_complete');
  unawaited(StartupPerformanceProbe.mark('deferred_startup_complete'));
}

Future<bool> _runCriticalStartupTasks(ProviderContainer container) async {
  final db = container.read(databaseProvider);
  try {
    final integrity = await db.checkIntegrity();
    PrivacyDiagnostics.event(
      'database_integrity_checked',
      count: integrity.foreignKeyViolationCount,
    );
    if (!integrity.isHealthy) return false;
  } on DatabaseFailure catch (error, stackTrace) {
    PrivacyDiagnostics.error(
      'database_startup_verification_failed',
      error,
      stackTrace,
      lifecyclePhase: 'startup',
    );
    return false;
  } catch (error, stackTrace) {
    PrivacyDiagnostics.error(
      'database_startup_verification_failed',
      error,
      stackTrace,
      lifecyclePhase: 'startup',
    );
    return false;
  }

  try {
    final recovery = await container
        .read(patch5OperationRecoveryServiceProvider)
        .recoverInterruptedOperations();
    if (recovery.completed > 0 ||
        recovery.rolledBack > 0 ||
        recovery.needsAttention > 0) {
      PrivacyDiagnostics.event(
        'operation_recovery_completed',
        count:
            recovery.completed + recovery.rolledBack + recovery.needsAttention,
      );
    }
    return true;
  } catch (error, stackTrace) {
    PrivacyDiagnostics.error(
      'operation_recovery_failed',
      error,
      stackTrace,
      lifecyclePhase: 'startup',
    );
    return false;
  }
}

Future<void> _runStartupMaintenance(
  Future<void> Function() action, {
  required String event,
}) async {
  try {
    await action();
  } catch (error, stackTrace) {
    PrivacyDiagnostics.error(
      event,
      error,
      stackTrace,
      lifecyclePhase: 'deferred-startup',
    );
  }
}
