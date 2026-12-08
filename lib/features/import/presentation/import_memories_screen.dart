import 'dart:async';
import 'dart:typed_data' as typed_data;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../../app/design/app_design.dart';
import '../../../app/providers/content_providers.dart';
import '../../../app/providers/geographic_providers.dart';
import '../../../app/providers/operations_providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/models/memory_photo_input.dart';
import '../../../core/services/location_service.dart';
import '../../../core/services/photo_library_service.dart';
import '../../../core/services/poi_match_service.dart';
import '../../../core/utils/country_flag.dart';
import '../../../core/utils/locale_formatters.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/adaptive_local_photo.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../gallery/presentation/gallery_justified_layout.dart';
import '../../memory/presentation/add_memory_screen.dart';
import '../../memory/presentation/create_flow_ui.dart';

/// Album pagination is replaceable work. A result is accepted only when its
/// generation, album and cursor still describe the visible grid.
class ImportAssetRequestContext {
  const ImportAssetRequestContext({
    required this.generation,
    required this.albumId,
    required this.cursor,
    required this.kind,
  });

  final int generation;
  final String albumId;
  final int cursor;
  final ImportAssetRequestKind kind;
}

enum ImportAssetRequestKind { count, page }

/// A stable nearby-search source derived from the GPS metadata of one or more
/// selected photos. It never decides where the memory is saved; it only makes
/// sure that every distinct selected area contributes place suggestions.
@visibleForTesting
class ImportGpsGroup {
  const ImportGpsGroup({
    required this.latitude,
    required this.longitude,
    required this.photos,
  });

  final double latitude;
  final double longitude;
  final List<PhotoMeta> photos;

  ImportGpsGroup add(PhotoMeta photo) => ImportGpsGroup(
    latitude: latitude,
    longitude: longitude,
    photos: [...photos, photo],
  );
}

/// Collapses nearby selected photos into one candidate lookup while retaining
/// independent, far-away locations such as Ankara and Istanbul.
@visibleForTesting
List<ImportGpsGroup> groupImportGpsMetas(
  Iterable<PhotoMeta> metas, {
  double radiusMeters = 1000,
}) {
  final ordered = metas.where((meta) => meta.hasLocation).toList()
    ..sort((left, right) {
      final byDate = left.takenAt.compareTo(right.takenAt);
      return byDate != 0 ? byDate : left.assetId.compareTo(right.assetId);
    });
  final groups = <ImportGpsGroup>[];

  for (final photo in ordered) {
    final groupIndex = groups.indexWhere(
      (group) =>
          LocationService.distanceBetween(
            group.latitude,
            group.longitude,
            photo.lat!,
            photo.lon!,
          ) <=
          radiusMeters,
    );
    if (groupIndex == -1) {
      groups.add(
        ImportGpsGroup(
          latitude: photo.lat!,
          longitude: photo.lon!,
          photos: [photo],
        ),
      );
    } else {
      groups[groupIndex] = groups[groupIndex].add(photo);
    }
  }
  return groups;
}

class _ImportCandidateSuggestion {
  const _ImportCandidateSuggestion({
    required this.candidate,
    required this.sourcePhotoCount,
    this.sourceGroupCount = 1,
  });

  final PoiMatchCandidate candidate;
  final int sourcePhotoCount;
  final int sourceGroupCount;

  _ImportCandidateSuggestion mergeSource(ImportGpsGroup group) =>
      _ImportCandidateSuggestion(
        candidate: candidate,
        sourcePhotoCount: sourcePhotoCount + group.photos.length,
        sourceGroupCount: sourceGroupCount + 1,
      );
}

class _ImportCandidateGroupResult {
  const _ImportCandidateGroupResult({
    required this.group,
    required this.candidates,
    required this.failed,
  });

  final ImportGpsGroup group;
  final List<PoiMatchCandidate> candidates;
  final bool failed;
}

/// Deliberately small screen-local request identity seam. It is annotated for
/// tests, but is not exported by a public feature barrel or route contract.
@visibleForTesting
class ImportAssetRequestGate {
  int _generation = 0;
  String? _albumId;

  ImportAssetRequestContext beginAlbum(String albumId) {
    _albumId = albumId;
    return ImportAssetRequestContext(
      generation: ++_generation,
      albumId: albumId,
      cursor: 0,
      kind: ImportAssetRequestKind.count,
    );
  }

  ImportAssetRequestContext page(String albumId, int cursor) =>
      ImportAssetRequestContext(
        generation: _generation,
        albumId: albumId,
        cursor: cursor,
        kind: ImportAssetRequestKind.page,
      );

  bool accepts(ImportAssetRequestContext request, {int? cursor}) =>
      request.generation == _generation &&
      request.albumId == _albumId &&
      (cursor == null || request.cursor == cursor);

  void invalidate() {
    _generation += 1;
    _albumId = null;
  }
}

class ImportMemoriesScreen extends ConsumerStatefulWidget {
  const ImportMemoriesScreen({super.key});

  @override
  ConsumerState<ImportMemoriesScreen> createState() =>
      _ImportMemoriesScreenState();
}

class _ImportMemoriesScreenState extends ConsumerState<ImportMemoriesScreen>
    with WidgetsBindingObserver {
  final ScrollController _scrollController = ScrollController();
  final Map<String, AssetEntity> _selectedAssets = {};
  final ImportAssetRequestGate _assetRequests = ImportAssetRequestGate();

  bool _checkingPermission = true;
  bool _mediaLocationRequestAttempted = false;
  bool _mediaLocationDenied = false;
  PhotoLibraryAccess _photoAccess = PhotoLibraryAccess.unavailable;
  bool _permissionRequested = false;
  bool _requestingPermission = false;
  bool _managingLimitedAccess = false;
  bool _openingPhotoAccessSettings = false;
  bool _photoLibraryWasBackgrounded = false;
  bool _loadingAlbums = false;
  bool _loadingMoreAssets = false;
  bool _assetLoadFailed = false;
  bool _preparingImport = false;
  bool _loadingCandidates = false;
  bool _hasMoreAssets = true;

  List<AssetPathEntity> _albums = [];
  int _selectedAlbumIndex = 0;
  int _albumAssetCount = 0;
  final List<AssetEntity> _assets = [];

  List<PhotoMeta> _selectedMetas = [];
  DateTime? _prefillDate;
  List<ImportGpsGroup> _gpsGroups = [];
  int _radiusMeters = 1000;
  int _failedCandidateGroupCount = 0;
  String? _importError;

  List<_ImportCandidateSuggestion> _candidates = [];
  int _selectedCandidateIndex = 0;
  ResolvedPoiSelection? _manualSelection;
  int _candidateRequestSerial = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scrollController.addListener(_handleScroll);
    _checkPermission();
  }

  @override
  void dispose() {
    _candidateRequestSerial++;
    _assetRequests.invalidate();
    WidgetsBinding.instance.removeObserver(this);
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    super.dispose();
  }

  bool get _isResolvingStep => _selectedMetas.isNotEmpty;

  bool get _hasLimitedPhotoAccess => _photoAccess == PhotoLibraryAccess.limited;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _photoLibraryWasBackgrounded = true;
      return;
    }
    if (state == AppLifecycleState.resumed &&
        _photoLibraryWasBackgrounded &&
        !_isResolvingStep) {
      _photoLibraryWasBackgrounded = false;
      unawaited(_refreshPhotoAccessAfterExternalChange());
    }
  }

  AssetPathEntity? get _selectedAlbum {
    if (_albums.isEmpty || _selectedAlbumIndex >= _albums.length) return null;
    return _albums[_selectedAlbumIndex];
  }

  Future<void> _checkPermission() async {
    setState(() => _checkingPermission = true);
    final access = await _readPhotoAccess();
    if (!mounted) return;

    setState(() {
      _photoAccess = access;
      _checkingPermission = false;
    });

    if (_hasPermission) {
      await _loadAlbums();
    }
  }

  bool get _hasPermission => _photoAccess.canRead;

  // Android can report a denied status before its first runtime request.
  bool get _isPermissionPrimer =>
      _photoAccess == PhotoLibraryAccess.notDetermined ||
      (defaultTargetPlatform == TargetPlatform.android &&
          _photoAccess == PhotoLibraryAccess.denied &&
          !_permissionRequested);

  // The iOS explanation presents a single action that opens the system prompt.
  bool get _locksPermissionPrimer =>
      defaultTargetPlatform == TargetPlatform.iOS &&
      (_isPermissionPrimer || _requestingPermission);

  Future<void> _requestPermission() async {
    if (_requestingPermission || !_isPermissionPrimer) return;
    setState(() => _requestingPermission = true);
    try {
      final service = ref.read(photoLibraryServiceProvider);
      await service.requestPermission();
      _mediaLocationRequestAttempted = true;
      final access = await _readPhotoAccess();
      if (!mounted) return;
      setState(() {
        _photoAccess = access;
        _permissionRequested = true;
      });
      if (_hasPermission) await _loadAlbums();
    } catch (_) {
      if (mounted) {
        setState(() => _photoAccess = PhotoLibraryAccess.unavailable);
      }
    } finally {
      if (mounted) setState(() => _requestingPermission = false);
    }
  }

  Future<PhotoLibraryAccess> _readPhotoAccess() async {
    try {
      return await ref.read(photoLibraryServiceProvider).accessLevel();
    } catch (_) {
      // A query failure offers a retry without opening the system prompt.
      return PhotoLibraryAccess.unavailable;
    }
  }

  Future<void> _openPhotoAccessSettings() async {
    if (_openingPhotoAccessSettings || _managingLimitedAccess) return;
    setState(() => _openingPhotoAccessSettings = true);
    try {
      final service = ref.read(photoLibraryServiceProvider);
      if (_hasLimitedPhotoAccess) {
        await service.openFullAccessSettings();
      } else {
        await service.openAccessSettings();
      }
      if (mounted) await _refreshPhotoAccessAfterExternalChange();
    } catch (_) {
      _showPhotoAccessActionError();
    } finally {
      if (mounted) setState(() => _openingPhotoAccessSettings = false);
    }
  }

  void _showPhotoAccessActionError() {
    if (!mounted) return;
    AppFeedback.showStatus(
      context,
      kind: AppFeedbackKind.error,
      title: context.l10n.commonTryAgainLater,
    );
  }

  Future<void> _manageLimitedPhotos() async {
    if (!_hasLimitedPhotoAccess ||
        _managingLimitedAccess ||
        _openingPhotoAccessSettings) {
      return;
    }
    setState(() => _managingLimitedAccess = true);
    try {
      await ref.read(photoLibraryServiceProvider).manageLimitedAccess();
      if (!mounted) return;
      await _refreshPhotoAccessAfterExternalChange();
    } catch (_) {
      _showPhotoAccessActionError();
    } finally {
      if (mounted) setState(() => _managingLimitedAccess = false);
    }
  }

  Future<void> _refreshPhotoAccessAfterExternalChange() async {
    if (_checkingPermission || _loadingAlbums || _requestingPermission) return;
    final access = await _readPhotoAccess();
    if (!mounted) return;
    final hasPermission = access.canRead;
    if (!hasPermission) {
      _assetRequests.invalidate();
      setState(() {
        _photoAccess = access;
        _albums = [];
        _assets.clear();
        _selectedAssets.clear();
        _albumAssetCount = 0;
        _hasMoreAssets = false;
      });
      _resetImportFlow();
      return;
    }

    setState(() => _photoAccess = access);
    await _reconcileSelectedAssets();
    if (!mounted) return;
    await _loadAlbums(preserveSelectedAlbum: true);
  }

  Future<void> _reconcileSelectedAssets() async {
    if (_selectedAssets.isEmpty) return;
    final service = ref.read(photoLibraryServiceProvider);
    final unavailableIds = <String>[];
    for (final id in _selectedAssets.keys.toList(growable: false)) {
      try {
        if (await service.getAssetById(id) == null) unavailableIds.add(id);
      } catch (_) {
        // Do not discard a valid selection merely because the library is
        // temporarily busy while it applies a system selection change.
      }
    }
    if (unavailableIds.isEmpty || !mounted) return;
    setState(() {
      for (final id in unavailableIds) {
        _selectedAssets.remove(id);
      }
    });
  }

  Future<void> _loadAlbums({bool preserveSelectedAlbum = false}) async {
    if (_loadingAlbums) return;
    setState(() => _loadingAlbums = true);

    final service = ref.read(photoLibraryServiceProvider);
    final previousAlbumId = preserveSelectedAlbum ? _selectedAlbum?.id : null;
    List<AssetPathEntity> albums;
    try {
      albums = await service.fetchAlbums();
    } catch (_) {
      if (mounted) setState(() => _loadingAlbums = false);
      return;
    }
    if (!mounted) return;

    setState(() {
      _albums = albums;
      final previousIndex = previousAlbumId == null
          ? -1
          : albums.indexWhere((album) => album.id == previousAlbumId);
      _selectedAlbumIndex = previousIndex >= 0 ? previousIndex : 0;
      _loadingAlbums = false;
    });

    if (albums.isNotEmpty) {
      await _reloadAssets();
    }
  }

  Future<void> _reloadAssets() async {
    final album = _selectedAlbum;
    if (album == null) return;
    final request = _assetRequests.beginAlbum(album.id);
    setState(() {
      _assets.clear();
      _albumAssetCount = 0;
      _hasMoreAssets = true;
      _loadingMoreAssets = true;
      _assetLoadFailed = false;
    });

    final service = ref.read(photoLibraryServiceProvider);
    int count;
    try {
      count = await service.getAlbumCount(album);
    } catch (_) {
      if (mounted && _assetRequests.accepts(request)) {
        setState(() {
          _loadingMoreAssets = false;
          _assetLoadFailed = true;
        });
      }
      return;
    }
    if (!mounted || !_assetRequests.accepts(request)) return;

    setState(() {
      _assets.clear();
      _albumAssetCount = count;
      _hasMoreAssets = true;
      _loadingMoreAssets = false;
      _assetLoadFailed = false;
    });

    await _loadMoreAssets(request: _assetRequests.page(request.albumId, 0));
  }

  Future<void> _loadMoreAssets({ImportAssetRequestContext? request}) async {
    final album = _selectedAlbum;
    if (album == null || _loadingMoreAssets || !_hasMoreAssets) return;

    final pageRequest =
        request ?? _assetRequests.page(album.id, _assets.length);
    if (!_assetRequests.accepts(pageRequest, cursor: _assets.length)) return;

    setState(() => _loadingMoreAssets = true);
    final service = ref.read(photoLibraryServiceProvider);
    List<AssetEntity> page;
    try {
      page = await service.fetchAssetsPage(
        album,
        start: pageRequest.cursor,
        size: 120,
      );
    } catch (_) {
      if (mounted &&
          _assetRequests.accepts(pageRequest, cursor: _assets.length)) {
        setState(() {
          _loadingMoreAssets = false;
          _assetLoadFailed = true;
        });
      }
      return;
    }
    if (!mounted ||
        !_assetRequests.accepts(pageRequest, cursor: _assets.length)) {
      return;
    }

    setState(() {
      _assets.addAll(page);
      _loadingMoreAssets = false;
      _hasMoreAssets = _assets.length < _albumAssetCount && page.isNotEmpty;
      _assetLoadFailed = false;
    });
  }

  void _handleScroll() {
    if (_scrollController.position.extentAfter < 600) {
      _loadMoreAssets();
    }
  }

  void _toggleAssetSelection(AssetEntity asset) {
    setState(() {
      if (_selectedAssets.containsKey(asset.id)) {
        _selectedAssets.remove(asset.id);
      } else {
        _selectedAssets[asset.id] = asset;
      }
    });
  }

  List<AssetEntity> _orderedSelectedAssets() {
    final selected = _selectedAssets.values.toList()
      ..sort((a, b) => a.createDateTime.compareTo(b.createDateTime));
    return selected;
  }

  Future<void> _prepareImport() async {
    if (_selectedAssets.isEmpty || _preparingImport) return;

    setState(() {
      _preparingImport = true;
      _importError = null;
      _manualSelection = null;
      _candidates = [];
      _selectedCandidateIndex = 0;
    });

    try {
      final assets = _orderedSelectedAssets();
      final photoLibrary = ref.read(photoLibraryServiceProvider);
      var locationGranted = await photoLibrary.hasMediaLocationPermission();
      if (!mounted) return;
      if (!locationGranted && !_mediaLocationRequestAttempted) {
        _mediaLocationRequestAttempted = true;
        // Requests both grants on first use; Android retains existing grants.
        await photoLibrary.requestPermission();
        locationGranted = await photoLibrary.hasMediaLocationPermission();
        if (!mounted) return;
      }
      _mediaLocationDenied = !locationGranted;
      final metas = await photoLibrary.readMetaBatch(assets);
      if (!mounted) return;

      if (metas.isEmpty) {
        setState(() {
          _preparingImport = false;
          _importError = context.l10n.importReadError;
        });
        return;
      }

      final gpsMetas = metas.where((meta) => meta.hasLocation).toList();
      final takenAts = metas.map((meta) => meta.takenAt).toList()..sort();
      final gpsGroups = groupImportGpsMetas(gpsMetas);

      setState(() {
        _selectedMetas = metas;
        _prefillDate = DateTime.fromMillisecondsSinceEpoch(takenAts.last);
        _gpsGroups = gpsGroups;
        _failedCandidateGroupCount = 0;
      });

      if (gpsGroups.isNotEmpty) {
        await _loadCandidates();
      } else {
        setState(() => _preparingImport = false);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _preparingImport = false;
        _importError = context.l10n.commonSomethingWentWrong;
      });
    }
  }

  Future<void> _loadCandidates() async {
    final groups = List<ImportGpsGroup>.from(_gpsGroups);
    if (groups.isEmpty) return;

    final requestSerial = ++_candidateRequestSerial;
    final radiusMeters = _radiusMeters;
    final languageCode = Localizations.localeOf(context).languageCode;

    setState(() {
      _loadingCandidates = true;
      _importError = null;
    });

    try {
      final results = await _loadCandidatesForGroups(
        groups,
        radiusMeters: radiusMeters,
        languageCode: languageCode,
      );
      if (!mounted ||
          requestSerial != _candidateRequestSerial ||
          _radiusMeters != radiusMeters ||
          !_sameGpsGroups(groups, _gpsGroups)) {
        return;
      }

      setState(() {
        _candidates = _mergeCandidateSuggestions(results);
        _failedCandidateGroupCount = results
            .where((result) => result.failed)
            .length;
        _selectedCandidateIndex = 0;
        _loadingCandidates = false;
        _preparingImport = false;
      });
    } catch (_) {
      if (!mounted ||
          requestSerial != _candidateRequestSerial ||
          _radiusMeters != radiusMeters ||
          !_sameGpsGroups(groups, _gpsGroups)) {
        return;
      }

      setState(() {
        _loadingCandidates = false;
        _preparingImport = false;
        _importError = context.l10n.commonSomethingWentWrong;
      });
    }
  }

  Future<List<_ImportCandidateGroupResult>> _loadCandidatesForGroups(
    List<ImportGpsGroup> groups, {
    required int radiusMeters,
    required String languageCode,
  }) async {
    final results = List<_ImportCandidateGroupResult?>.filled(
      groups.length,
      null,
    );
    var nextIndex = 0;
    final workerCount = groups.length < 2 ? groups.length : 2;

    Future<void> worker() async {
      while (nextIndex < groups.length) {
        final index = nextIndex++;
        final group = groups[index];
        try {
          final candidates = await ref
              .read(poiMatchServiceProvider)
              .findCandidates(
                group.latitude,
                group.longitude,
                radiusMeters: radiusMeters,
                languageCode: languageCode,
              );
          results[index] = _ImportCandidateGroupResult(
            group: group,
            candidates: candidates,
            failed: false,
          );
        } catch (_) {
          results[index] = _ImportCandidateGroupResult(
            group: group,
            candidates: const [],
            failed: true,
          );
        }
      }
    }

    await Future.wait(List.generate(workerCount, (_) => worker()));
    return results.whereType<_ImportCandidateGroupResult>().toList();
  }

  bool _sameGpsGroups(List<ImportGpsGroup> left, List<ImportGpsGroup> right) {
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index++) {
      if (left[index].latitude != right[index].latitude ||
          left[index].longitude != right[index].longitude ||
          left[index].photos.length != right[index].photos.length) {
        return false;
      }
    }
    return true;
  }

  List<_ImportCandidateSuggestion> _mergeCandidateSuggestions(
    List<_ImportCandidateGroupResult> results,
  ) {
    final merged = <String, _ImportCandidateSuggestion>{};
    for (final result in results) {
      for (final candidate in result.candidates) {
        final key = _candidateIdentity(candidate);
        final existing = merged[key];
        merged[key] = existing == null
            ? _ImportCandidateSuggestion(
                candidate: candidate,
                sourcePhotoCount: result.group.photos.length,
              )
            : existing.mergeSource(result.group);
      }
    }
    return merged.values.toList(growable: false);
  }

  String _candidateIdentity(PoiMatchCandidate candidate) {
    final poiId = candidate.poiId?.trim();
    if (poiId != null && poiId.isNotEmpty) return 'poi:$poiId';
    return 'coordinate:${candidate.name.toLowerCase()}:${candidate.lat.toStringAsFixed(4)}:${candidate.lon.toStringAsFixed(4)}';
  }

  Future<void> _pickManualLocation() async {
    final colors = AppColorTokens.of(context);
    final useDialog = MediaQuery.sizeOf(context).width >= 600;
    final resolved = useDialog
        ? await showAppDialog<ResolvedPoiSelection>(
            context: context,
            builder: (context) => Dialog(
              backgroundColor: colors.surface,
              insetPadding: const EdgeInsets.all(AppSpacing.xl),
              shape: RoundedRectangleBorder(borderRadius: AppRadius.borderXl),
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 720,
                  maxHeight: 760,
                ),
                child: const _ManualLocationPickerSheet(isDialog: true),
              ),
            ),
          )
        : await showAppModalBottomSheet<ResolvedPoiSelection>(
            context: context,
            isScrollControlled: true,
            backgroundColor: colors.surface,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(AppRadius.xl),
              ),
            ),
            builder: (_) => const _ManualLocationPickerSheet(),
          );

    if (resolved == null || !mounted) return;
    setState(() => _manualSelection = resolved);
  }

  Future<void> _openAddMemory() async {
    ResolvedPoiSelection? resolved = _manualSelection;
    if (resolved == null && _candidates.isNotEmpty) {
      try {
        resolved = await ref
            .read(poiMatchServiceProvider)
            .resolveCandidate(_candidates[_selectedCandidateIndex].candidate);
      } catch (_) {
        if (!mounted) return;
        setState(() => _importError = context.l10n.importMatchErrorTitle);
        return;
      }
    }

    if (resolved == null) {
      if (!mounted) return;
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.blocked,
        title: context.l10n.importChooseLocationFirst,
      );
      return;
    }

    if (!mounted) return;

    final result = await context.push<bool>(
      '/poi/${Uri.encodeComponent(resolved.poiId)}/memory/new',
      extra: AddMemoryScreenArgs(
        initialPhotos: _selectedMetas
            .map(
              (meta) =>
                  MemoryPhotoInput.asset(meta.assetId, takenAt: meta.takenAt),
            )
            .toList(),
        prefillDate: _prefillDate,
        prefillPoiName: resolved.poiName,
        prefillPlaceName: resolved.placeName,
      ),
    );

    if (!mounted) return;

    if (result == true) {
      _resetImportFlow(clearSelectedAssets: true);
    }
  }

  void _resetImportFlow({bool clearSelectedAssets = false}) {
    _candidateRequestSerial++;
    setState(() {
      _selectedMetas = [];
      _prefillDate = null;
      _gpsGroups = [];
      _radiusMeters = 1000;
      _failedCandidateGroupCount = 0;
      _importError = null;
      _candidates = [];
      _selectedCandidateIndex = 0;
      _manualSelection = null;
      _preparingImport = false;
      _loadingCandidates = false;
      if (clearSelectedAssets) {
        _selectedAssets.clear();
      }
    });
  }

  Future<bool> _handleBack() async {
    if (_isResolvingStep) {
      _resetImportFlow();
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);

    return PopScope(
      canPop: !_isResolvingStep && !_locksPermissionPrimer,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop && !_locksPermissionPrimer) {
          await _handleBack();
        }
      },
      child: Scaffold(
        backgroundColor: colors.appBackground,
        body: SafeArea(
          child: Column(
            children: [
              CreateFlowHeader(
                title: context.l10n.importTitle,
                leading: _locksPermissionPrimer
                    ? null
                    : EditorialIconButton(
                        icon: _isResolvingStep
                            ? Icons.arrow_back_rounded
                            : Icons.close_rounded,
                        tooltip: _isResolvingStep
                            ? MaterialLocalizations.of(
                                context,
                              ).backButtonTooltip
                            : MaterialLocalizations.of(
                                context,
                              ).closeButtonTooltip,
                        onPressed: () async {
                          final canPop = await _handleBack();
                          if (!mounted) return;
                          if (canPop) {
                            this.context.pop();
                          }
                        },
                      ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _isResolvingStep ? '2/2' : '1/2',
                      style: AppTypography.caption(colors.textMuted),
                    ),
                    const SizedBox(width: 8),
                    Visibility(
                      visible: _selectedAssets.isNotEmpty,
                      maintainAnimation: true,
                      maintainSize: true,
                      maintainState: true,
                      child: EditorialIconButton(
                        icon: Icons.cleaning_services_outlined,
                        size: 44,
                        tooltip: context.l10n.importClear,
                        onPressed: () {
                          if (_isResolvingStep) {
                            _resetImportFlow(clearSelectedAssets: true);
                          } else {
                            setState(() => _selectedAssets.clear());
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(child: _buildBody()),
            ],
          ),
        ),
        bottomNavigationBar: _buildBottomBar(),
      ),
    );
  }

  Widget _buildBody() {
    final Widget child;
    if (_checkingPermission) {
      child = AppStateView(
        key: const ValueKey('import-checking'),
        kind: AppStateKind.loading,
        title: context.l10n.importTitle,
        message: context.l10n.commonLoading,
      );
    } else if (!_hasPermission) {
      child = KeyedSubtree(
        key: const ValueKey('import-permission'),
        child: _buildPermissionRequest(),
      );
    } else if (_loadingAlbums && _albums.isEmpty) {
      child = AppStateView(
        key: const ValueKey('import-loading-albums'),
        kind: AppStateKind.loading,
        title: context.l10n.importChoosePhotosTitle,
        message: context.l10n.commonLoading,
      );
    } else if (_isResolvingStep) {
      child = KeyedSubtree(
        key: const ValueKey('import-resolve'),
        child: _buildResolveStep(),
      );
    } else {
      child = KeyedSubtree(
        key: const ValueKey('import-select'),
        child: _buildSelectionStep(),
      );
    }

    return MotionFadeSwitcher(
      duration: MotionDurations.skeletonSwap,
      beginOffsetY: 0.01,
      child: child,
    );
  }

  Widget _buildPermissionRequest() {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    final restricted = _photoAccess == PhotoLibraryAccess.restricted;
    final unavailable = _photoAccess == PhotoLibraryAccess.unavailable;

    return CreateFlowStateCard(
      icon: _isPermissionPrimer
          ? Icons.photo_library_outlined
          : Icons.no_photography_outlined,
      title: l10n.importPermissionTitle,
      subtitle: _isPermissionPrimer
          ? l10n.importPermissionSubtitle
          : restricted
          ? l10n.importPhotoAccessRestricted
          : unavailable
          ? l10n.importPhotoAccessUnavailable
          : l10n.importPhotoAccessDenied,
      accentColor: colors.visited,
      fillHeight: true,
      action: restricted
          ? null
          : EditorialPrimaryButton(
              label: _isPermissionPrimer
                  ? l10n.commonContinue
                  : unavailable
                  ? l10n.commonRetry
                  : l10n.importPhotoAccessSettings,
              icon: _isPermissionPrimer
                  ? Icons.arrow_forward_rounded
                  : unavailable
                  ? Icons.refresh_rounded
                  : Icons.settings_rounded,
              onPressed: _requestingPermission || _openingPhotoAccessSettings
                  ? null
                  : _isPermissionPrimer
                  ? _requestPermission
                  : unavailable
                  ? _checkPermission
                  : _openPhotoAccessSettings,
            ),
    );
  }

  Widget _buildSelectionStep() {
    final colors = AppColorTokens.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 840;
        final controls = _buildSelectionControls(colors);
        if (isWide) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1180),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.xl,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: 340,
                      child: SingleChildScrollView(child: controls),
                    ),
                    const SizedBox(width: AppSpacing.xl),
                    Expanded(child: _buildAssetGrid(colors)),
                  ],
                ),
              ),
            ),
          );
        }

        final horizontalPadding = constraints.maxWidth >= 600
            ? AppSpacing.xl
            : AppSpacing.md;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: CustomScrollView(
              controller: _scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    AppSpacing.sm,
                    horizontalPadding,
                    AppSpacing.md,
                  ),
                  sliver: SliverToBoxAdapter(child: controls),
                ),
                if (_assets.isEmpty)
                  SliverToBoxAdapter(
                    child: _buildAssetGrid(colors, fillEmptyHeight: false),
                  )
                else
                  ..._buildAssetSlivers(colors, horizontalPadding),
                const SliverToBoxAdapter(
                  child: SizedBox(height: AppSpacing.xl),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSelectionControls(AppColorTokens colors) {
    return AnimatedSectionReveal(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.importChoosePhotosTitle,
            style: AppTypography.sectionTitle(colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            context.l10n.importChoosePhotosSubtitle,
            style: AppTypography.body(colors.textSecondary),
          ),
          if (_hasLimitedPhotoAccess) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: colors.planned.withValues(alpha: 0.09),
                borderRadius: AppRadius.borderLg,
                border: Border.all(
                  color: colors.planned.withValues(alpha: 0.20),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.importLimitedPhotoAccessHint,
                    style: AppTypography.bodySmall(colors.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  EditorialPrimaryButton(
                    label: context.l10n.importManagePhotoSelection,
                    icon: Icons.add_photo_alternate_outlined,
                    expand: true,
                    onPressed:
                        _managingLimitedAccess || _openingPhotoAccessSettings
                        ? null
                        : _manageLimitedPhotos,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  EditorialSecondaryButton(
                    label: context.l10n.importPhotoAccessSettings,
                    icon: Icons.settings_rounded,
                    expand: true,
                    onPressed:
                        _openingPhotoAccessSettings || _managingLimitedAccess
                        ? null
                        : _openPhotoAccessSettings,
                  ),
                ],
              ),
            ),
          ],
          if (_albums.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              decoration: BoxDecoration(
                color: colors.surfaceRaised,
                borderRadius: AppRadius.borderLg,
                border: Border.all(color: colors.outlineSoft),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  value: _selectedAlbumIndex,
                  isExpanded: true,
                  dropdownColor: colors.surfaceRaised,
                  iconEnabledColor: colors.iconMuted,
                  style: AppTypography.body(colors.textPrimary),
                  items: List.generate(_albums.length, (index) {
                    return DropdownMenuItem<int>(
                      value: index,
                      child: Text(
                        _albums[index].isAll
                            ? context.l10n.importRecentAlbum
                            : _albums[index].name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }),
                  onChanged: (index) async {
                    if (index == null || index == _selectedAlbumIndex) return;
                    setState(() => _selectedAlbumIndex = index);
                    await _reloadAssets();
                  },
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          AnimatedContainer(
            key: ValueKey(_selectedAssets.length),
            duration: MotionDurations.card,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: _selectedAssets.isEmpty
                  ? colors.surfaceSoft
                  : colors.visited.withValues(alpha: 0.11),
              borderRadius: AppRadius.borderLg,
            ),
            child: Text(
              context.l10n.importPhotosSelected(_selectedAssets.length),
              style: AppTypography.bodySmall(
                _selectedAssets.isEmpty ? colors.textSecondary : colors.visited,
              ).copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssetGrid(AppColorTokens colors, {bool fillEmptyHeight = true}) {
    if (_assets.isEmpty) {
      return _assetLoadFailed
          ? CreateFlowStateCard(
              icon: Icons.error_outline_rounded,
              title: context.l10n.commonSomethingWentWrong,
              subtitle: context.l10n.commonTryAgainLater,
              fillHeight: fillEmptyHeight,
              action: EditorialSecondaryButton(
                label: context.l10n.commonRetry,
                onPressed: _reloadAssets,
              ),
            )
          : CreateFlowStateCard(
              icon: Icons.photo_library_outlined,
              title: context.l10n.importNoPhotosInAlbum,
              fillHeight: fillEmptyHeight,
            );
    }
    return CustomScrollView(
      controller: _scrollController,
      slivers: _buildAssetSlivers(colors, 0),
    );
  }

  List<Widget> _buildAssetSlivers(
    AppColorTokens colors,
    double horizontalPadding,
  ) {
    return [
      SliverLayoutBuilder(
        builder: (context, constraints) {
          final availableWidth =
              constraints.crossAxisExtent - horizontalPadding * 2;
          final rows = buildGalleryJustifiedRows(
            aspectRatios: _assets
                .map((asset) => asset.width / asset.height)
                .toList(growable: false),
            availableWidth: availableWidth,
            targetRowHeight: 124,
          );
          return SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            sliver: SliverList.builder(
              itemCount: rows.length * 2 - (rows.isEmpty ? 0 : 1),
              itemBuilder: (context, index) {
                if (index.isOdd) {
                  return const SizedBox(
                    height: GalleryJustifiedLayoutTokens.spacing,
                  );
                }
                final row = rows[index ~/ 2];
                return SizedBox(
                  height: row.height,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (
                        var cellIndex = 0;
                        cellIndex < row.cells.length;
                        cellIndex++
                      ) ...[
                        if (cellIndex > 0)
                          const SizedBox(
                            width: GalleryJustifiedLayoutTokens.spacing,
                          ),
                        SizedBox(
                          width: row.cells[cellIndex].width,
                          child: _buildAssetGridItem(
                            row.cells[cellIndex].index,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
      if (_loadingMoreAssets || _hasMoreAssets)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Center(
              child: CircularProgressIndicator(color: colors.accentWarm),
            ),
          ),
        ),
    ];
  }

  Widget _buildAssetGridItem(int index) {
    final asset = _assets[index];
    return _SelectableAssetTile(
      key: ValueKey('import-asset:${asset.id}'),
      asset: asset,
      selected: _selectedAssets.containsKey(asset.id),
      onTap: () => _toggleAssetSelection(asset),
    );
  }

  Widget _buildResolveStep() {
    final gpsCount = _selectedMetas.where((meta) => meta.hasLocation).length;
    final hasResolvedLocation =
        _manualSelection != null || _candidates.isNotEmpty;
    final colors = AppColorTokens.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final summary = _buildImportSummary(gpsCount, colors);
        final location = _buildLocationResolver(hasResolvedLocation, colors);
        return SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.xl,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1180),
              child: constraints.maxWidth >= 840
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 4, child: summary),
                        const SizedBox(width: AppSpacing.xl),
                        Expanded(flex: 6, child: location),
                      ],
                    )
                  : ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          summary,
                          const SizedBox(height: AppSpacing.xl),
                          location,
                        ],
                      ),
                    ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildImportSummary(int gpsCount, AppColorTokens colors) {
    return AnimatedSectionReveal(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.importSelectedPhotos,
            style: AppTypography.cardTitle(colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _selectedMetas.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
              itemBuilder: (context, index) {
                final asset = _selectedAssets[_selectedMetas[index].assetId];
                final ratio = asset == null || asset.height <= 0
                    ? AdaptivePhotoGeometry.fallbackAspectRatio
                    : asset.width / asset.height;
                final width = AdaptivePhotoGeometry.thumbnailWidth(
                  height: 92,
                  aspectRatio: ratio,
                  minWidth: 68,
                  maxWidth: 168,
                );
                return SizedBox(
                  width: width,
                  child: ClipRRect(
                    borderRadius: AppRadius.borderMd,
                    child: ImportAssetPreviewById(
                      assetId: _selectedMetas[index].assetId,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: AppRadius.borderLg,
            ),
            child: Column(
              children: [
                _MetaRow(
                  icon: Icons.photo_library_outlined,
                  label: context.l10n.importMetaPhotos,
                  value: '${_selectedMetas.length}',
                ),
                const SizedBox(height: AppSpacing.sm),
                _MetaRow(
                  icon: Icons.calendar_today_outlined,
                  label: context.l10n.importMetaDefaultDate,
                  value: _prefillDate == null
                      ? context.l10n.importToday
                      : LocaleFormatters.shortDate(context, _prefillDate!),
                ),
                const SizedBox(height: AppSpacing.sm),
                _MetaRow(
                  icon: Icons.location_on_outlined,
                  label: context.l10n.importMetaGpsPhotos,
                  value: '$gpsCount / ${_selectedMetas.length}',
                ),
                if (_gpsGroups.length > 1) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Divider(color: colors.dividerSoft),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    context.l10n.importMultipleGpsSuggestions(
                      _gpsGroups.length,
                    ),
                    style: AppTypography.bodySmall(colors.wishlist),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationResolver(
    bool hasResolvedLocation,
    AppColorTokens colors,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            Text(
              context.l10n.importChoosePlace,
              style: AppTypography.sectionTitle(colors.textPrimary),
            ),
            EditorialSecondaryButton(
              label: context.l10n.importChooseManually,
              icon: Icons.search_rounded,
              onPressed: _pickManualLocation,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        MotionFadeSwitcher(
          duration: MotionDurations.skeletonSwap,
          child: _manualSelection != null
              ? Padding(
                  key: ValueKey(_manualSelection!.poiId),
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _ResolvedLocationCard(selection: _manualSelection!),
                )
              : const SizedBox.shrink(key: ValueKey('no-manual-selection')),
        ),
        AnimatedSwitcher(
          duration: MotionDurations.skeletonSwap,
          child: KeyedSubtree(
            key: ValueKey(
              _preparingImport || _loadingCandidates
                  ? 'loading'
                  : _gpsGroups.isEmpty
                  ? 'no-gps'
                  : _importError != null
                  ? 'error'
                  : 'candidates-${_candidates.length}',
            ),
            child: _preparingImport || _loadingCandidates
                ? _buildLoadingCard()
                : _gpsGroups.isEmpty
                ? _buildNoGpsCard()
                : _importError != null
                ? _buildErrorCard()
                : _buildCandidateSection(),
          ),
        ),
        if (!hasResolvedLocation) const SizedBox(height: AppSpacing.xxs),
      ],
    );
  }

  Widget _buildLoadingCard() {
    final colors = AppColorTokens.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.borderLg,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: colors.visited,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              context.l10n.importMatchingPlaces,
              style: AppTypography.body(colors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoGpsCard() {
    final colors = AppColorTokens.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.borderLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.importNoGpsTitle,
            style: AppTypography.cardTitle(colors.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            _mediaLocationDenied
                ? context.l10n.importPhotoLocationPermissionMissing
                : context.l10n.importNoGpsSubtitle,
            style: AppTypography.body(colors.textSecondary),
          ),
          if (_mediaLocationDenied)
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: () => PhotoManager.openSetting(),
                  child: Text(context.l10n.commonSettings),
                ),
                TextButton(
                  onPressed: _preparingImport ? null : _prepareImport,
                  child: Text(context.l10n.commonRetry),
                ),
              ],
            ),
          const SizedBox(height: 14),
          PressableScale(
            pressedScale: 0.98,
            pressedOpacity: 0.88,
            child: FilledButton.icon(
              onPressed: _pickManualLocation,
              icon: const Icon(Icons.place),
              label: Text(context.l10n.importSelectLocation),
              style: FilledButton.styleFrom(backgroundColor: colors.planned),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard() {
    final colors = AppColorTokens.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.error.withValues(alpha: 0.08),
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: colors.error.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.importMatchErrorTitle,
            style: AppTypography.cardTitle(colors.error),
          ),
          const SizedBox(height: 6),
          Text(
            context.l10n.commonTryAgainLater,
            style: AppTypography.body(colors.textSecondary),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              PressableScale(
                pressedScale: 0.98,
                pressedOpacity: 0.82,
                child: OutlinedButton(
                  onPressed: _loadCandidates,
                  child: Text(context.l10n.commonRetry),
                ),
              ),
              PressableScale(
                pressedScale: 0.98,
                pressedOpacity: 0.82,
                child: OutlinedButton(
                  onPressed: _pickManualLocation,
                  child: Text(context.l10n.importPickManually),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCandidateSection() {
    final colors = AppColorTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [500, 1000, 3000].map((radius) {
            final selected = radius == _radiusMeters;
            return _RadiusChip(
              label: radius < 1000 ? '${radius}m' : '${radius ~/ 1000}km',
              selected: selected,
              onTap: () {
                setState(() => _radiusMeters = radius);
                _loadCandidates();
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        if (_failedCandidateGroupCount > 0) ...[
          Text(
            context.l10n.importSomeSuggestionsUnavailable,
            style: AppTypography.caption(colors.textSecondary),
          ),
          const SizedBox(height: 12),
        ],
        if (_candidates.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: AppRadius.borderLg,
            ),
            child: Text(
              context.l10n.importNoPlacesInRadius,
              style: AppTypography.body(colors.textSecondary),
            ),
          )
        else
          Column(
            children: List.generate(_candidates.length, (index) {
              final candidate = _candidates[index];
              final selected =
                  _manualSelection == null && index == _selectedCandidateIndex;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _CandidateTile(
                  candidate: candidate.candidate,
                  sourcePhotoCount: candidate.sourcePhotoCount,
                  sourceGroupCount: candidate.sourceGroupCount,
                  selected: selected,
                  onTap: () => setState(() {
                    _selectedCandidateIndex = index;
                    _manualSelection = null;
                  }),
                ),
              );
            }),
          ),
      ],
    );
  }

  Widget? _buildBottomBar() {
    if (!_hasPermission || _checkingPermission) return null;

    if (_isResolvingStep) {
      final canContinue = _manualSelection != null || _candidates.isNotEmpty;
      return CreateFlowStickyActionBar(
        child: EditorialPrimaryButton(
          label: context.l10n.importContinueToAddMemory,
          icon: Icons.arrow_forward_rounded,
          onPressed: canContinue ? _openAddMemory : null,
          expand: true,
        ),
      );
    }

    return CreateFlowStickyActionBar(
      child: EditorialPrimaryButton(
        label: _preparingImport
            ? context.l10n.importPreparing
            : context.l10n.importUsePhotos(_selectedAssets.length),
        icon: Icons.arrow_forward_rounded,
        onPressed: _selectedAssets.isEmpty || _preparingImport
            ? null
            : _prepareImport,
        isLoading: _preparingImport,
        expand: true,
      ),
    );
  }
}

class _SelectableAssetTile extends StatelessWidget {
  final AssetEntity asset;
  final bool selected;
  final VoidCallback onTap;

  const _SelectableAssetTile({
    super.key,
    required this.asset,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);

    return Semantics(
      button: true,
      selected: selected,
      label: selected
          ? context.l10n.importPhotosSelected(1)
          : context.l10n.importChoosePhotosTitle,
      child: PressableScale(
        child: GestureDetector(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: ImportAssetPreviewById(
                  key: ValueKey('asset-preview:${asset.id}'),
                  assetId: asset.id,
                ),
              ),
              AnimatedContainer(
                duration: MotionDurations.card,
                curve: MotionCurves.entrance,
                decoration: BoxDecoration(
                  borderRadius: AppRadius.borderMd,
                  border: selected
                      ? Border.all(color: colors.visited, width: 3)
                      : null,
                  color: selected
                      ? colors.visited.withValues(alpha: 0.22)
                      : Colors.transparent,
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: AnimatedContainer(
                  duration: MotionDurations.card,
                  curve: MotionCurves.entrance,
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: selected ? colors.visited : Colors.black45,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Icon(
                    selected ? Icons.check_rounded : Icons.circle_outlined,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

typedef ImportAssetPreviewLoader =
    Future<typed_data.Uint8List?> Function(String assetId);

/// Thumbnail loading is also replaceable work. Keeping the accepted result
/// tied to [assetId] prevents a reused grid State from painting a late image
/// for the previous tile.
class ImportAssetPreviewById extends StatefulWidget {
  final String assetId;
  final ImportAssetPreviewLoader? loader;

  const ImportAssetPreviewById({super.key, required this.assetId, this.loader});

  @override
  State<ImportAssetPreviewById> createState() => _ImportAssetPreviewByIdState();
}

class _ImportAssetPreviewByIdState extends State<ImportAssetPreviewById> {
  typed_data.Uint8List? _thumbnail;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _loadAsset();
  }

  @override
  void didUpdateWidget(covariant ImportAssetPreviewById oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.assetId != widget.assetId ||
        oldWidget.loader != widget.loader) {
      _thumbnail = null;
      _loadAsset();
    }
  }

  Future<void> _loadAsset() async {
    final generation = ++_loadGeneration;
    final assetId = widget.assetId;
    final thumbnail = await (widget.loader ?? _loadPlatformThumbnail)(assetId);
    if (!mounted ||
        generation != _loadGeneration ||
        assetId != widget.assetId) {
      return;
    }
    setState(() => _thumbnail = thumbnail);
  }

  Future<typed_data.Uint8List?> _loadPlatformThumbnail(String assetId) async {
    final asset = await AssetEntity.fromId(assetId);
    return asset?.thumbnailDataWithSize(const ThumbnailSize(240, 240));
  }

  @override
  Widget build(BuildContext context) {
    if (_thumbnail == null) {
      return CreateFlowPhotoPlaceholder(
        key: ValueKey('import-preview-loading:${widget.assetId}'),
      );
    }
    return Image.memory(
      _thumbnail!,
      key: ValueKey('import-preview-image:${widget.assetId}'),
      fit: BoxFit.cover,
    );
  }
}

class _MetaRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _MetaRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Row(
      children: [
        Icon(icon, size: 16, color: colors.textMuted),
        const SizedBox(width: 8),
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
            style: AppTypography.bodySmall(
              colors.textPrimary,
            ).copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _CandidateTile extends StatelessWidget {
  final PoiMatchCandidate candidate;
  final int sourcePhotoCount;
  final int sourceGroupCount;
  final bool selected;
  final VoidCallback onTap;

  const _CandidateTile({
    required this.candidate,
    required this.sourcePhotoCount,
    required this.sourceGroupCount,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return PressableScale(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedScale(
          scale: 1,
          duration: MotionDurations.card,
          curve: MotionCurves.entrance,
          child: AnimatedContainer(
            duration: MotionDurations.card,
            curve: MotionCurves.entrance,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: selected
                  ? colors.visited.withValues(alpha: 0.10)
                  : colors.surfaceRaised,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? colors.visited : colors.outlineSoft,
                width: selected ? 1.6 : 1,
              ),
              boxShadow: [
                if (selected)
                  BoxShadow(
                    color: colors.visited.withValues(alpha: 0.14),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
              ],
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: MotionDurations.card,
                  curve: MotionCurves.entrance,
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: (selected ? colors.visited : colors.planned)
                        .withValues(alpha: selected ? 0.18 : 0.12),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      if (selected)
                        BoxShadow(
                          color: colors.visited.withValues(alpha: 0.14),
                          blurRadius: 10,
                        ),
                    ],
                  ),
                  child: Icon(
                    _poiIcon(candidate.type),
                    color: selected ? colors.visited : colors.planned,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        candidate.name,
                        style: AppTypography.body(
                          colors.textPrimary,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        context.l10n.importCandidateSourcePhotos(
                          sourcePhotoCount,
                          sourceGroupCount,
                        ),
                        style: AppTypography.caption(colors.textMuted),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          if ((candidate.placeName ?? '').isNotEmpty)
                            candidate.placeName!,
                          context.l10n.poiTypeLabel(candidate.type),
                          LocaleFormatters.distance(
                            context,
                            candidate.distanceMeters,
                          ),
                        ].join(' - '),
                        style: AppTypography.caption(colors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    size: 22,
                    color: selected ? colors.visited : colors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _poiIcon(String type) {
    switch (type) {
      case 'monument':
        return Icons.account_balance;
      case 'museum':
        return Icons.museum;
      case 'religious':
        return Icons.mosque;
      case 'park':
        return Icons.park;
      case 'place_memory_anchor':
        return Icons.travel_explore_rounded;
      default:
        return Icons.place;
    }
  }
}

class _RadiusChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _RadiusChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return PressableScale(
      pressedScale: 0.98,
      pressedOpacity: 0.86,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: AnimatedContainer(
            duration: MotionDurations.card,
            curve: MotionCurves.entrance,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: selected
                  ? colors.visited.withValues(alpha: 0.16)
                  : colors.surfaceRaised,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected
                    ? colors.visited.withValues(alpha: 0.32)
                    : colors.outlineSoft,
              ),
              boxShadow: [
                if (selected)
                  BoxShadow(
                    color: colors.visited.withValues(alpha: 0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
              ],
            ),
            child: AnimatedDefaultTextStyle(
              duration: MotionDurations.card,
              curve: MotionCurves.entrance,
              style: TextStyle(
                color: selected ? colors.visited : colors.textSecondary,
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              ),
              child: Text(label),
            ),
          ),
        ),
      ),
    );
  }
}

class _ResolvedLocationCard extends StatelessWidget {
  final ResolvedPoiSelection selection;

  const _ResolvedLocationCard({required this.selection});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.planned.withValues(alpha: 0.09),
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: colors.planned.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(Icons.place, color: colors.planned),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  selection.poiName,
                  style: AppTypography.body(
                    colors.textPrimary,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
                if ((selection.placeName ?? '').isNotEmpty)
                  Text(
                    selection.placeName!,
                    style: AppTypography.caption(colors.textSecondary),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ManualLocationPickerSheet extends ConsumerStatefulWidget {
  final bool isDialog;

  const _ManualLocationPickerSheet({this.isDialog = false});

  @override
  ConsumerState<_ManualLocationPickerSheet> createState() =>
      _ManualLocationPickerSheetState();
}

class _ManualLocationPickerSheetState
    extends ConsumerState<_ManualLocationPickerSheet> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  int _locationRequestSerial = 0;

  bool _loading = true;
  bool _resolving = false;
  String? _error;
  List<Country> _countries = [];
  List<TravelDestination> _places = [];
  List<Poi> _pois = [];
  Country? _browsingCountry;
  TravelDestination? _browsingPlace;

  @override
  void initState() {
    super.initState();
    _loadInitialCountries();
  }

  @override
  void dispose() {
    _locationRequestSerial++;
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  int _nextLocationRequestSerial() => ++_locationRequestSerial;

  bool _isActiveLocationRequest(int requestSerial) {
    return mounted && requestSerial == _locationRequestSerial;
  }

  bool _isActiveSearchRequest(int requestSerial, String query) {
    return _isActiveLocationRequest(requestSerial) &&
        _controller.text.trim() == query;
  }

  Future<void> _loadInitialCountries({int? requestSerial}) async {
    final activeRequestSerial = requestSerial ?? _nextLocationRequestSerial();
    final repository = await ref.read(geoEntityRepositoryProvider.future);
    final countries = await repository.countries();
    if (!_isActiveLocationRequest(activeRequestSerial) ||
        _controller.text.trim().isNotEmpty) {
      return;
    }
    countries.sort((a, b) => a.name.compareTo(b.name));
    setState(() {
      _countries = countries;
      _places = [];
      _pois = [];
      _browsingCountry = null;
      _browsingPlace = null;
      _error = null;
      _loading = false;
    });
  }

  void _onQueryChanged(String query) {
    final requestSerial = _nextLocationRequestSerial();
    if (mounted) {
      setState(() {});
    }
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (!_isActiveLocationRequest(requestSerial)) return;
      unawaited(_search(query.trim(), requestSerial: requestSerial));
    });
  }

  Future<void> _search(String query, {int? requestSerial}) async {
    final q = query.trim();
    final serial = requestSerial ?? _nextLocationRequestSerial();
    if (q.isEmpty) {
      await _loadInitialCountries(requestSerial: serial);
      return;
    }
    if (!_isActiveSearchRequest(serial, q)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repository = await ref.read(geoEntityRepositoryProvider.future);
      final hits = await repository.immutableSearch(q, limit: 80);
      final userPois = await repository.userStore.searchUserPois(q, limit: 20);
      final projected = await repository.projectSearchHits(
        hits,
        userPois: userPois,
      );
      if (!_isActiveSearchRequest(serial, q)) return;
      setState(() {
        _countries = projected.countries.values.toList();
        _places = projected.destinations.values.toList();
        _pois = projected.pois.values.toList();
        _browsingCountry = null;
        _browsingPlace = null;
        _loading = false;
      });
    } catch (_) {
      if (!_isActiveSearchRequest(serial, q)) return;
      setState(() {
        _loading = false;
        _error = context.l10n.commonSomethingWentWrong;
      });
    }
  }

  Future<void> _browseCountry(Country country) async {
    final serial = _nextLocationRequestSerial();
    setState(() {
      _loading = true;
      _error = null;
      _browsingCountry = country;
      _browsingPlace = null;
      _countries = [];
      _places = [];
      _pois = [];
    });
    try {
      final repository = await ref.read(geoEntityRepositoryProvider.future);
      final places = await repository.destinations(country.id);
      places.sort((a, b) {
        final status = _statusRank(a.status).compareTo(_statusRank(b.status));
        if (status != 0) return status;
        final pop = b.population.compareTo(a.population);
        return pop != 0 ? pop : a.name.compareTo(b.name);
      });
      if (!_isActiveLocationRequest(serial) ||
          _browsingCountry?.id != country.id ||
          _browsingPlace != null) {
        return;
      }
      setState(() {
        _places = places.take(160).toList(growable: false);
        _loading = false;
      });
    } catch (_) {
      if (!_isActiveLocationRequest(serial) ||
          _browsingCountry?.id != country.id) {
        return;
      }
      setState(() {
        _loading = false;
        _error = context.l10n.commonSomethingWentWrong;
      });
    }
  }

  Future<void> _browsePlace(
    TravelDestination place, {
    int? requestSerial,
  }) async {
    final serial = requestSerial ?? _nextLocationRequestSerial();
    if (!_isActiveLocationRequest(serial)) return;
    setState(() {
      _loading = true;
      _error = null;
      _browsingPlace = place;
      _pois = [];
    });
    try {
      final repository = await ref.read(geoEntityRepositoryProvider.future);
      final pois = await repository.poisForDestination(place.id, limit: 500);
      pois.sort((a, b) {
        final rank = _poiRank(a).compareTo(_poiRank(b));
        return rank != 0 ? rank : a.name.compareTo(b.name);
      });
      if (!_isActiveLocationRequest(serial) || _browsingPlace?.id != place.id) {
        return;
      }
      setState(() {
        _places = [];
        _pois = pois.take(160).toList(growable: false);
        _loading = false;
      });
    } catch (_) {
      if (!_isActiveLocationRequest(serial) || _browsingPlace?.id != place.id) {
        return;
      }
      setState(() {
        _loading = false;
        _error = context.l10n.commonSomethingWentWrong;
      });
    }
  }

  int _statusRank(String status) {
    switch (status.trim().toLowerCase()) {
      case 'visited':
        return 0;
      case 'planned':
        return 1;
      case 'wishlist':
        return 2;
      default:
        return 3;
    }
  }

  int _poiRank(Poi poi) {
    if (poi.type == 'place_memory_anchor') return 9;
    if (poi.status == 'visited') return 0;
    return 1;
  }

  void _backOneLevel() {
    if (_browsingPlace != null && _browsingCountry != null) {
      final country = _browsingCountry!;
      _browseCountry(country);
      return;
    }
    _controller.clear();
    _onQueryChanged('');
  }

  Future<void> _resolveAndPop(
    Future<ResolvedPoiSelection> Function() loader,
  ) async {
    if (_resolving) return;
    setState(() => _resolving = true);

    try {
      final selection = await loader();
      if (!mounted) return;
      Navigator.of(context).pop(selection);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _resolving = false;
        _error = context.l10n.commonSomethingWentWrong;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;
    final localizedContent = ref.read(localizedContentServiceProvider);
    final locale = Localizations.localeOf(context);
    final colors = AppColorTokens.of(context);
    String? countryNameFor(String countryId) {
      for (final country in _countries) {
        if (country.id.toUpperCase() == countryId.toUpperCase()) {
          return localizedContent.countryDisplayName(country, locale);
        }
      }
      return null;
    }

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: viewInsets),
        child: DraggableScrollableSheet(
          initialChildSize: widget.isDialog ? 1 : 0.82,
          minChildSize: widget.isDialog ? 1 : 0.5,
          maxChildSize: widget.isDialog ? 1 : 0.95,
          expand: widget.isDialog,
          builder: (context, scrollController) {
            return Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Column(
                    children: [
                      Text(
                        context.l10n.importManualPickerTitle,
                        style: AppTypography.cardTitle(colors.textPrimary),
                      ),
                      SizedBox(height: 4),
                      Text(
                        context.l10n.importManualPickerSubtitle,
                        textAlign: TextAlign.center,
                        style: AppTypography.bodySmall(colors.textSecondary),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          onChanged: _onQueryChanged,
                          style: AppTypography.body(colors.textPrimary),
                          decoration: InputDecoration(
                            hintText: context.l10n.importManualPickerHint,
                            prefixIcon: const Icon(Icons.search),
                          ),
                        ),
                      ),
                      if (_controller.text.isNotEmpty) ...[
                        const SizedBox(width: AppSpacing.xs),
                        Semantics(
                          label: context.l10n.searchClear,
                          button: true,
                          child: IconButton(
                            icon: const Icon(Icons.close),
                            tooltip: context.l10n.searchClear,
                            onPressed: () {
                              _controller.clear();
                              _onQueryChanged('');
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (_resolving)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: CircularProgressIndicator(color: colors.visited),
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.error.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: colors.error.withValues(alpha: 0.22),
                        ),
                      ),
                      child: Text(
                        context.l10n.commonTryAgainLater,
                        style: AppTypography.bodySmall(colors.textSecondary),
                      ),
                    ),
                  ),
                Expanded(
                  child: _loading
                      ? AppStateView(
                          kind: AppStateKind.loading,
                          compact: true,
                          title: context.l10n.importChoosePlace,
                          message: context.l10n.commonLoading,
                        )
                      : ListView(
                          controller: scrollController,
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                          children: [
                            if (_browsingCountry != null) ...[
                              _PickerTile(
                                icon: Icons.arrow_back_rounded,
                                title: localizedContent.countryDisplayName(
                                  _browsingCountry!,
                                  locale,
                                ),
                                subtitle: _browsingPlace == null
                                    ? context.l10n.importManualPickerCountries
                                    : (_browsingPlace!.name),
                                onTap: _backOneLevel,
                              ),
                              const SizedBox(height: 12),
                            ],
                            if (_browsingPlace != null) ...[
                              _SectionTitle(
                                context.l10n.importManualPickerDestinations,
                              ),
                              const SizedBox(height: 8),
                              _PickerTile(
                                icon: Icons.check_circle_outline_rounded,
                                title: ref
                                    .watch(
                                      localizedPlaceNameProvider((
                                        place: _browsingPlace!,
                                        languageCode: locale.languageCode,
                                      )),
                                    )
                                    .maybeWhen(
                                      data: (value) => value,
                                      orElse: () => _browsingPlace!.name,
                                    ),
                                subtitle: countryNameFor(
                                  _browsingPlace!.countryId,
                                ),
                                onTap: () => _resolveAndPop(
                                  () => ref
                                      .read(poiMatchServiceProvider)
                                      .ensurePlacePoi(_browsingPlace!),
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                            if (_pois.isNotEmpty) ...[
                              _SectionTitle(
                                context.l10n.importManualPickerPois,
                              ),
                              const SizedBox(height: 8),
                              ..._pois.map((poi) {
                                final poiName = ref
                                    .watch(
                                      localizedPoiNameProvider((
                                        poi: poi,
                                        languageCode: locale.languageCode,
                                      )),
                                    )
                                    .maybeWhen(
                                      data: (value) => value,
                                      orElse: () => poi.name,
                                    );
                                return _PickerTile(
                                  icon: Icons.place,
                                  title: poiName,
                                  subtitle: context.l10n.poiTypeLabel(poi.type),
                                  onTap: () => _resolveAndPop(
                                    () => ref
                                        .read(poiMatchServiceProvider)
                                        .resolvePoiById(poi.id),
                                  ),
                                );
                              }),
                              const SizedBox(height: 12),
                            ],
                            if (_places.isNotEmpty) ...[
                              _SectionTitle(
                                context.l10n.importManualPickerDestinations,
                              ),
                              const SizedBox(height: 8),
                              ..._places.map((place) {
                                final placeName = ref
                                    .watch(
                                      localizedPlaceNameProvider((
                                        place: place,
                                        languageCode: locale.languageCode,
                                      )),
                                    )
                                    .maybeWhen(
                                      data: (value) => value,
                                      orElse: () => place.name,
                                    );
                                return _PickerTile(
                                  icon: Icons.travel_explore_rounded,
                                  title: placeName,
                                  subtitle: countryNameFor(place.countryId),
                                  onTap: () => _browsePlace(place),
                                );
                              }),
                              const SizedBox(height: 12),
                            ],
                            if (_countries.isNotEmpty) ...[
                              _SectionTitle(
                                context.l10n.importManualPickerCountries,
                              ),
                              const SizedBox(height: 8),
                              ..._countries.map((country) {
                                return _PickerTile(
                                  icon: Icons.flag,
                                  leadingText: CountryFlag.emoji(country.id),
                                  title: localizedContent.countryDisplayName(
                                    country,
                                    locale,
                                  ),
                                  subtitle: null,
                                  onTap: () => _browseCountry(country),
                                );
                              }),
                              const SizedBox(height: 12),
                            ],
                            if (_pois.isEmpty &&
                                _places.isEmpty &&
                                _countries.isEmpty)
                              Padding(
                                padding: EdgeInsets.only(top: 32),
                                child: Center(
                                  child: Text(
                                    context.l10n.importManualPickerNoResults,
                                    style: AppTypography.body(colors.textMuted),
                                  ),
                                ),
                              ),
                          ],
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String label;

  const _SectionTitle(this.label);

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Text(label, style: AppTypography.cardTitle(colors.textPrimary));
  }
}

class _PickerTile extends StatelessWidget {
  final IconData icon;
  final String? leadingText;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const _PickerTile({
    required this.icon,
    this.leadingText,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: PressableScale(
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          tileColor: colors.appBackgroundAlt,
          leading: CircleAvatar(
            backgroundColor: colors.planned.withValues(alpha: 0.12),
            child: leadingText == null
                ? Icon(icon, color: colors.planned, size: 18)
                : Text(leadingText!, style: const TextStyle(fontSize: 18)),
          ),
          title: Text(
            title,
            style: AppTypography.body(
              colors.textPrimary,
            ).copyWith(fontWeight: FontWeight.w600),
          ),
          subtitle: subtitle?.trim().isNotEmpty == true
              ? Text(
                  subtitle!,
                  style: AppTypography.caption(colors.textSecondary),
                )
              : null,
          trailing: DirectionalChevronIcon(color: colors.textMuted),
          onTap: onTap,
        ),
      ),
    );
  }
}
