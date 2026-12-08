import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/dashboard_providers.dart';
import '../../../app/design/app_design.dart';
import '../../../app/theme.dart';
import '../../../core/services/database_diagnostics_service.dart';

/// Debug screen - /debug/db
/// Shows database health stats for verification.
class DebugScreen extends ConsumerStatefulWidget {
  const DebugScreen({super.key});

  @override
  ConsumerState<DebugScreen> createState() => _DebugScreenState();
}

class _DebugScreenState extends ConsumerState<DebugScreen> {
  Map<String, dynamic> _stats = {};
  DatabaseDiagnosticsSnapshot? _diagnostics;
  bool _loading = true;
  bool _repairingReferenceDb = false;
  String _log = '';

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    if (mounted) setState(() => _loading = true);
    try {
      final diagnostics = await ref
          .read(databaseDiagnosticsServiceProvider)
          .collect();
      if (!mounted) return;
      final content = diagnostics.content;
      setState(() {
        _stats = <String, dynamic>{
          'countries': content?.countryCount ?? 0,
          'places': content?.travelPlaceCount ?? 0,
          'pois': content?.poiCount ?? 0,
          'memories': content?.memoryCount ?? 0,
          'photos': content?.photoCount ?? 0,
          'loadedCountries': content?.loadedCountryIds ?? const <String>[],
          'statusBreakdown':
              content?.travelPlaceStatusCounts ?? const <String, int>{},
          'countryStatus':
              content?.countryStatusCounts ?? const <String, int>{},
          'orphanPlaces': content?.orphanTravelPlaceCount ?? -1,
          'orphanPois': content?.orphanPoiCount ?? -1,
          'orphanMemories': content?.orphanMemoryCount ?? -1,
          'dupePlaces': content?.duplicateTravelPlaceNameGroupCount ?? -1,
          'dupeGeoIds': content?.duplicateGeonameIdGroupCount ?? -1,
        };
        _diagnostics = diagnostics;
        _loading = false;
      });
    } catch (error) {
      debugPrint('DB diagnostics load failed type=${error.runtimeType}');
      if (!mounted) return;
      setState(() {
        _log = 'Database diagnostics could not be loaded safely.';
        _loading = false;
      });
    }
  }

  Future<void> _reinstallReferenceDatabase() async {
    if (_repairingReferenceDb) return;
    setState(() {
      _repairingReferenceDb = true;
      _log = 'Revalidating active geographic package...';
    });
    try {
      final diagnostics = await ref
          .read(databaseDiagnosticsServiceProvider)
          .reinstallReferenceDatabase();
      if (!mounted) return;
      setState(() {
        _diagnostics = diagnostics;
        _log = diagnostics.referenceDatabaseHealthy
            ? 'Geographic package validation completed successfully.'
            : 'Geographic package validation completed with a health warning.';
      });
    } catch (error) {
      debugPrint(
        'Geographic package validation failed type=${error.runtimeType}',
      );
      if (!mounted) return;
      setState(() {
        _log = 'Geographic package could not be validated.';
      });
    } finally {
      if (mounted) {
        setState(() => _repairingReferenceDb = false);
      }
    }
  }

  String _formatBytes(int? bytes) {
    if (bytes == null || bytes < 0) return '-';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String _formatTimestamp(int? millisecondsSinceEpoch) {
    if (millisecondsSinceEpoch == null) return 'Never';
    return DateTime.fromMillisecondsSinceEpoch(
      millisecondsSinceEpoch,
    ).toLocal().toIso8601String();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColorTokens.of(context).appBackground,
      appBar: AppBar(
        backgroundColor: AppColorTokens.of(context).surface,
        title: const Text('Debug / DB Health'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadStats),
        ],
      ),
      body: _loading
          ? Center(
              child: CircularProgressIndicator(
                color: AppColorTokens.of(context).visited,
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionHeader(title: 'Row Counts'),
                  _StatRow('Countries', '${_stats['countries']}'),
                  _StatRow('TravelPlaces', '${_stats['places']}'),
                  _StatRow('POIs', '${_stats['pois']}'),
                  _StatRow('Memories', '${_stats['memories']}'),
                  _StatRow('Photos', '${_stats['photos']}'),
                  const SizedBox(height: 16),
                  const _SectionHeader(title: 'Loaded Countries'),
                  Text(
                    (_stats['loadedCountries'] as List?)?.join(', ') ?? 'None',
                    style: TextStyle(
                      color: AppColorTokens.of(context).textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const _SectionHeader(title: 'Place Status'),
                  ...(_stats['statusBreakdown'] as Map<String, int>? ?? {})
                      .entries
                      .map(
                        (e) => _StatRow(
                          e.key,
                          '${e.value}',
                          color: AppTheme.statusColor(
                            e.key,
                            AppColorTokens.of(context),
                          ),
                        ),
                      ),
                  const SizedBox(height: 8),
                  const _SectionHeader(title: 'Country Status'),
                  ...(_stats['countryStatus'] as Map<String, int>? ?? {})
                      .entries
                      .map(
                        (e) => _StatRow(
                          e.key,
                          '${e.value}',
                          color: AppTheme.statusColor(
                            e.key,
                            AppColorTokens.of(context),
                          ),
                        ),
                      ),
                  const SizedBox(height: 16),
                  const _SectionHeader(title: 'Integrity Checks'),
                  _StatusRow(
                    'User DB quick check',
                    _diagnostics?.userIntegrity?.quickCheckPassed == true,
                  ),
                  _StatusRow(
                    'Foreign keys enabled',
                    _diagnostics?.userIntegrity?.foreignKeysEnabled == true,
                  ),
                  _StatusRow(
                    'Geographic DB read-only',
                    _diagnostics?.reference.readOnly == true,
                  ),
                  _StatusRow(
                    'Geographic package active',
                    _diagnostics?.reference.initialized == true,
                  ),
                  _StatRow(
                    'Geographic DB size',
                    _formatBytes(_diagnostics?.reference.byteLength),
                  ),
                  _StatRow(
                    'Reference last repair',
                    _formatTimestamp(
                      _diagnostics?.reference.lastRepairAtMillis,
                    ),
                  ),
                  _StatRow(
                    'Database failure code',
                    _diagnostics?.failureCode ??
                        _diagnostics?.reference.lastFailureCode ??
                        'None',
                  ),
                  _CheckRow(
                    'Foreign key violations',
                    _diagnostics?.userIntegrity?.foreignKeyViolationCount ?? -1,
                    0,
                  ),
                  _StatRow(
                    'User schema version',
                    '${_diagnostics?.userSchemaVersion ?? '-'}',
                  ),
                  _StatRow(
                    'Geo schema/catalog',
                    '${_diagnostics?.reference.schemaVersion ?? '-'} / '
                        '${_diagnostics?.reference.dataVersion ?? '-'}',
                  ),
                  _CheckRow('Orphan Places', _stats['orphanPlaces'] ?? 0, 0),
                  _CheckRow('Orphan POIs', _stats['orphanPois'] ?? 0, 0),
                  _CheckRow(
                    'Orphan Memories',
                    _stats['orphanMemories'] ?? 0,
                    0,
                  ),
                  _CheckRow('Duplicate Names', _stats['dupePlaces'] ?? 0, 0),
                  _CheckRow(
                    'Duplicate GeonameIDs',
                    _stats['dupeGeoIds'] ?? 0,
                    0,
                  ),
                  const SizedBox(height: 20),
                  SizedBox(width: double.infinity),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _repairingReferenceDb
                          ? null
                          : _reinstallReferenceDatabase,
                      icon: _repairingReferenceDb
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.build_circle_outlined),
                      label: const Text('Revalidate Geographic Package'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_log.isNotEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColorTokens.of(context).surfaceSoft,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColorTokens.of(context).outlineStrong,
                        ),
                      ),
                      child: SelectableText(
                        _log,
                        style: TextStyle(
                          color: AppColorTokens.of(context).textPrimary,
                          fontSize: 12,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  final String label;
  final bool pass;

  const _StatusRow(this.label, this.pass);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(
            pass ? Icons.check_circle : Icons.error_outline,
            color: pass
                ? AppColorTokens.of(context).visited
                : AppColorTokens.of(context).error,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: AppColorTokens.of(context).textSecondary,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(
        title,
        style: TextStyle(
          color: AppColorTokens.of(context).textPrimary,
          fontSize: 15,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const _StatRow(this.label, this.value, {this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: AppColorTokens.of(context).textSecondary,
              fontSize: 13,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: color ?? AppColorTokens.of(context).textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  final String label;
  final int actual;
  final int expected;

  const _CheckRow(this.label, this.actual, this.expected);

  @override
  Widget build(BuildContext context) {
    final pass = actual == expected;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(
            pass ? Icons.check_circle : Icons.error,
            color: pass
                ? AppColorTokens.of(context).visited
                : AppColorTokens.of(context).error,
            size: 18,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: AppColorTokens.of(context).textSecondary,
              fontSize: 13,
            ),
          ),
          const Spacer(),
          Text(
            '$actual ${pass ? "OK" : "FAIL (expected $expected)"}',
            style: TextStyle(
              color: pass
                  ? AppColorTokens.of(context).visited
                  : AppColorTokens.of(context).error,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
