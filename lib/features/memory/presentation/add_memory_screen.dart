import 'dart:async';
import 'dart:io';
import 'dart:typed_data' as typed_data;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../../app/design/app_design.dart';
import '../../../app/providers/content_providers.dart';
import '../../../app/providers/dashboard_providers.dart';
import '../../../app/providers/database_providers.dart';
import '../../../app/providers/geographic_providers.dart';
import '../../../app/providers/operations_providers.dart';
import '../../../app/providers/settings_providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/daos/trip_dao.dart';
import '../../../core/models/memory_photo_input.dart';
import '../../../core/services/app_haptics.dart';
import '../../../core/services/memory_creation_service.dart';
import '../../../core/services/stat_drilldown_service.dart';
import '../../../core/services/status_propagation_service.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/status_propagation_l10n.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/adaptive_local_photo.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../application/memory_create_title_resolver.dart';
import 'create_flow_ui.dart';
import 'quick_memory_sheet.dart';
import '../../../core/widgets/app_dialog.dart';

class AddMemoryScreenArgs {
  final List<MemoryPhotoInput> initialPhotos;
  final DateTime? prefillDate;
  final String? prefillTitle;
  final String? prefillNote;
  final int? prefillRating;
  final String? prefillTripId;
  final String? prefillPoiName;
  final String? prefillPlaceName;
  final MemoryGeoContext? geoContext;
  final bool firstMemory;

  const AddMemoryScreenArgs({
    this.initialPhotos = const [],
    this.prefillDate,
    this.prefillTitle,
    this.prefillNote,
    this.prefillRating,
    this.prefillTripId,
    this.prefillPoiName,
    this.prefillPlaceName,
    this.geoContext,
    this.firstMemory = false,
  });
}

class AddMemoryScreen extends ConsumerStatefulWidget {
  final String poiId;
  final String? memoryId;
  final AddMemoryScreenArgs? args;

  const AddMemoryScreen({super.key, required this.poiId, this.args})
    : memoryId = null;

  const AddMemoryScreen.edit({super.key, required this.memoryId, this.args})
    : poiId = '';

  bool get isEditing => memoryId != null;

  @override
  ConsumerState<AddMemoryScreen> createState() => _AddMemoryScreenState();
}

class _AddMemoryScreenState extends ConsumerState<AddMemoryScreen> {
  final _titleController = TextEditingController();
  final _noteController = TextEditingController();
  final _titleFocusNode = FocusNode(debugLabel: 'memory-title');
  final _noteFocusNode = FocusNode(debugLabel: 'memory-note');

  late DateTime _selectedDate;
  late final DateTime _newMemoryDefaultDate;
  int _rating = 0;
  late List<MemoryPhotoInput> _selectedPhotos = [];
  List<MemoryDetailPhoto> _existingPhotos = const [];
  List<MemoryDetailPhoto> _deletedPhotos = [];
  bool _saving = false;
  bool _loadingExistingMemory = false;
  bool _existingLoadFailed = false;
  bool _showOptionalDetails = false;
  String _effectivePoiId = '';
  MemoryGeoContext? _effectiveGeoContext;
  bool get _firstMemory => widget.args?.firstMemory == true;
  String? _displayPoiName;
  String? _displayPlaceName;
  String? _draftPlaceId;
  String? _draftCountryId;
  List<Trip> _recentTrips = [];
  String? _selectedTripId;
  String? _selectedTripTitle;
  Timer? _draftSaveDebounce;
  Future<void> _draftWriteQueue = Future<void>.value();
  int _draftWriteGeneration = 0;
  bool _isDirty = false;
  bool _allowPop = false;
  bool _exitPromptOpen = false;

  @override
  void initState() {
    super.initState();
    _newMemoryDefaultDate = DateTime.now();
    _effectivePoiId = widget.poiId;
    _displayPoiName = widget.args?.prefillPoiName;
    final initialGeoContext = widget.args?.geoContext;
    _effectiveGeoContext = initialGeoContext;
    _draftPlaceId = initialGeoContext?.destinationStableId;
    _draftCountryId = initialGeoContext?.countryIso2;
    _displayPlaceName =
        widget.args?.prefillPlaceName ?? initialGeoContext?.snapshotName;
    _loadingExistingMemory = widget.isEditing;
    _selectedDate = widget.args?.prefillDate ?? _newMemoryDefaultDate;
    _selectedPhotos = List.of(widget.args?.initialPhotos ?? const []);
    if ((widget.args?.prefillTitle ?? '').isNotEmpty) {
      _titleController.text = widget.args!.prefillTitle!;
    }
    if ((widget.args?.prefillNote ?? '').isNotEmpty) {
      _noteController.text = widget.args!.prefillNote!;
    }
    _rating = widget.args?.prefillRating ?? 0;
    _selectedTripId = widget.args?.prefillTripId;
    _showOptionalDetails =
        _rating > 0 ||
        _selectedTripId != null ||
        (!_firstMemory &&
            !_isSameCalendarDay(_selectedDate, _newMemoryDefaultDate));
    _titleController.addListener(_handleTextInputChanged);
    _noteController.addListener(_handleTextInputChanged);
    _isDirty = !widget.isEditing && _hasDraftContent;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.isEditing) {
        _loadExistingMemory();
      } else {
        _loadDisplayNames();
        _loadTrips();
        if (_firstMemory && _hasDraftContent) _scheduleDraftSave();
      }
    });
  }

  @override
  void dispose() {
    _draftSaveDebounce?.cancel();
    _titleController.removeListener(_handleTextInputChanged);
    _noteController.removeListener(_handleTextInputChanged);
    _titleController.dispose();
    _noteController.dispose();
    _titleFocusNode.dispose();
    _noteFocusNode.dispose();
    super.dispose();
  }

  Future<void> _pickPhotos() async {
    final picker = ImagePicker();
    final images = await picker.pickMultiImage(imageQuality: 85);
    if (images.isEmpty || !mounted) return;

    setState(() {
      _selectedPhotos.addAll(
        images.map((image) => MemoryPhotoInput.file(image.path)),
      );
    });
    _scheduleDraftSave();
  }

  Future<void> _takePhoto() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
    );
    if (image == null || !mounted) return;

    setState(() {
      _selectedPhotos.add(MemoryPhotoInput.file(image.path));
    });
    _scheduleDraftSave();
  }

  Future<void> _loadDisplayNames() async {
    if (_effectivePoiId.trim().isEmpty) return;
    try {
      final repository = await ref.read(geoEntityRepositoryProvider.future);
      final localizedContent = ref.read(localizedContentServiceProvider);
      final poi = await repository.poi(_effectivePoiId);
      if (!mounted || poi == null) return;

      final locale = Localizations.localeOf(context);
      String? poiName = widget.args?.prefillPoiName;
      String? placeName = widget.args?.prefillPlaceName;

      poiName = await localizedContent.resolvePoiDisplayName(poi, locale);
      final place = await repository.destination(poi.travelPlaceId);
      if (place != null) {
        placeName = await localizedContent.resolvePlaceDisplayName(
          place,
          locale,
        );
        _draftPlaceId = place.id;
        _draftCountryId = place.countryId;
      }

      if (!mounted) return;
      setState(() {
        _displayPoiName = poiName;
        _displayPlaceName = placeName;
      });
    } catch (error, stack) {
      // Name resolution must never turn optional form content into a save
      // requirement. Commit can still use route context or the localized
      // generic memory title.
      debugPrint('AddMemoryScreen display-name lookup failed: $error\n$stack');
    }
  }

  Future<void> _changePoi() async {
    if (_firstMemory) {
      final selected =
          await showAppModalBottomSheet<({Poi? poi, MemoryGeoContext? geo})>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            builder: (sheetContext) => SizedBox(
              height: MediaQuery.sizeOf(sheetContext).height * .85,
              child: QuickMemorySheet(
                countryId: _draftCountryId,
                placeId: _draftPlaceId,
                selectionMode: true,
                onPlaceSelected: (poi, geo) =>
                    Navigator.of(sheetContext).pop((poi: poi, geo: geo)),
              ),
            ),
          );
      if (!mounted || selected == null) return;
      setState(() {
        _effectivePoiId = selected.poi?.id ?? '';
        _effectiveGeoContext = selected.geo;
        _displayPoiName = selected.poi?.name;
        _displayPlaceName = selected.geo?.snapshotName;
        _draftPlaceId =
            selected.poi?.travelPlaceId ?? selected.geo?.destinationStableId;
        _draftCountryId = selected.geo?.countryIso2;
        _isDirty = true;
      });
      await _loadDisplayNames();
      _scheduleDraftSave();
      return;
    }
    final pickerResult = await QuickMemorySheet.showPoiPicker(
      context,
      countryId: _draftCountryId,
      placeId: _draftPlaceId,
    );
    if (!mounted || pickerResult == null) return;
    final selected = pickerResult.selectedPoi;
    if (!mounted || selected.id == _effectivePoiId) return;
    setState(() {
      _effectivePoiId = selected.id;
      _displayPoiName = selected.name;
      _displayPlaceName = null;
      _draftPlaceId = selected.travelPlaceId;
      _draftCountryId = null;
      _isDirty = true;
    });
    await _loadDisplayNames();
    _scheduleDraftSave();
  }

  Future<void> _loadExistingMemory() async {
    final memoryId = widget.memoryId;
    if (memoryId == null) return;

    try {
      final memory = await ref
          .read(statDrilldownServiceProvider)
          .getMemoryDetail(memoryId);
      if (!mounted) return;
      if (memory == null) {
        AppFeedback.showStatus(
          context,
          kind: AppFeedbackKind.error,
          title: context.l10n.memoryDetailNotFound,
        );
        context.pop(false);
        return;
      }

      _titleController.text = memory.title ?? '';
      _noteController.text = memory.note ?? '';
      setState(() {
        _effectivePoiId = memory.poiId ?? '';
        _selectedDate = memory.entryDateTime;
        _rating = memory.rating ?? 0;
        _selectedTripId = memory.tripId;
        _selectedTripTitle = memory.tripTitle;
        _displayPoiName = memory.poiName;
        _displayPlaceName = memory.placeName;
        _draftPlaceId = memory.placeId;
        _draftCountryId = memory.countryId;
        _existingPhotos = memory.photos.toList(growable: true);
        _deletedPhotos = [];
        _loadingExistingMemory = false;
        _existingLoadFailed = false;
        // Existing values should never be hidden from the person editing them.
        // Creation still starts with the essential story fields and keeps the
        // supporting date, rating, and trip relationship progressively
        // disclosed.
        _showOptionalDetails = true;
        _isDirty = false;
      });
      await _loadTrips();
    } catch (e, stack) {
      debugPrint('AddMemoryScreen load edit error: $e\n$stack');
      if (!mounted) return;
      setState(() {
        _loadingExistingMemory = false;
        _existingLoadFailed = true;
      });
    }
  }

  Future<void> _loadTrips() async {
    final recentTrips = await ref
        .read(tripDaoProvider)
        .getRecentlyUsedTrips(limit: 5);
    if (!mounted) return;
    setState(() {
      _recentTrips = recentTrips;
      if (_selectedTripId != null &&
          (_selectedTripTitle == null || _selectedTripTitle!.trim().isEmpty)) {
        for (final trip in recentTrips) {
          if (trip.id == _selectedTripId) {
            _selectedTripTitle = trip.title;
            break;
          }
        }
      }
    });
  }

  Future<void> _createTrip() async {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    final controller = TextEditingController();
    final title = await showAppDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: colors.surfaceRaised,
        title: Text(
          l10n.tripNewDialogTitle,
          style: AppTypography.cardTitle(colors.textPrimary),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: AppTypography.body(colors.textPrimary),
          decoration: InputDecoration(
            hintText: l10n.tripTitleHint,
            hintStyle: AppTypography.body(colors.textMuted),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              context.l10n.commonCancel,
              style: AppTypography.buttonLabel(colors.textSecondary),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            style: FilledButton.styleFrom(
              backgroundColor: colors.primaryActionDark,
              foregroundColor: colors.primaryActionForeground,
            ),
            child: Text(l10n.commonCreate),
          ),
        ],
      ),
    );
    controller.dispose();
    if (!mounted || title == null || title.isEmpty) return;

    final tripId = IdGenerator.uuid();
    await ref
        .read(tripDaoProvider)
        .insertTrip(
          TripsCompanion.insert(
            id: tripId,
            title: title,
            createdAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
    if (!mounted) return;

    setState(() {
      _selectedTripId = tripId;
      _selectedTripTitle = title;
    });
    _scheduleDraftSave();
    await _loadTrips();
  }

  Future<void> _browseTrips() async {
    final selection = await context.push('/trips?pick=1');
    if (!mounted || selection == null) return;
    if (selection is TripSummary) {
      setState(() {
        _selectedTripId = selection.id;
        _selectedTripTitle = selection.title;
      });
      _scheduleDraftSave();
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked == null || !mounted) return;

    setState(() {
      _selectedDate = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _selectedDate.hour,
        _selectedDate.minute,
      );
    });
    _scheduleDraftSave();
  }

  Future<File?> _resolvePhotoFile(MemoryPhotoInput photo) async {
    if (photo.isFile) {
      return File(photo.filePath!);
    }

    final asset = await AssetEntity.fromId(photo.assetId!);
    return asset?.file;
  }

  Future<List<MemoryCreationPhotoInput>> _buildPhotoInputs() async {
    final inputs = <MemoryCreationPhotoInput>[];
    for (final photoInput in _selectedPhotos) {
      final sourceFile = await _resolvePhotoFile(photoInput);
      if (sourceFile == null) continue;
      inputs.add(
        MemoryCreationPhotoInput(
          sourcePath: sourceFile.path,
          createdAt:
              photoInput.takenAt ?? DateTime.now().millisecondsSinceEpoch,
          fingerprint: photoInput.fingerprint,
        ),
      );
    }
    return inputs;
  }

  bool get _hasDraftContent =>
      _titleController.text.trim().isNotEmpty ||
      _noteController.text.trim().isNotEmpty ||
      _rating > 0 ||
      _selectedPhotos.isNotEmpty ||
      (_selectedTripId?.trim().isNotEmpty ?? false) ||
      (!_firstMemory &&
          !_isSameCalendarDay(_selectedDate, _newMemoryDefaultDate));

  bool _isSameCalendarDay(DateTime left, DateTime right) {
    return left.year == right.year &&
        left.month == right.month &&
        left.day == right.day;
  }

  void _handleTextInputChanged() {
    // Text remains relevant to draft/exit state even though it is not needed
    // to enable saving.
    if (mounted) setState(() {});
    _scheduleDraftSave();
  }

  void _markDirty() {
    if (_loadingExistingMemory || _saving || _isDirty || !mounted) return;
    setState(() => _isDirty = true);
  }

  void _scheduleDraftSave() {
    if (_loadingExistingMemory || _saving) return;
    _markDirty();
    if (widget.isEditing) return;
    _draftSaveDebounce?.cancel();
    final generation = ++_draftWriteGeneration;
    _draftSaveDebounce = Timer(const Duration(milliseconds: 450), () {
      _draftWriteQueue = _draftWriteQueue
          .then((_) async {
            if (!mounted || generation != _draftWriteGeneration) return;
            await _persistDraft();
          })
          .catchError((Object error, StackTrace stack) {
            debugPrint('AddMemoryScreen draft queue error: $error\n$stack');
          });
    });
  }

  Future<void> _cancelAndDrainDraftWrites() async {
    _draftSaveDebounce?.cancel();
    _draftWriteGeneration++;
    await _draftWriteQueue;
  }

  Future<bool> _persistDraft() async {
    if (widget.isEditing) return false;
    final poiId = _effectivePoiId.trim();
    final draftService = ref.read(memoryDraftServiceProvider);
    final sessionService = ref.read(sessionServiceProvider);
    final geoContext = _effectiveGeoContext;
    if ((!_firstMemory && poiId.isEmpty && geoContext == null) ||
        !_hasDraftContent) {
      await draftService.clearDraft();
      await sessionService.updateDraftMemoryFlag(false);
      return true;
    }

    final saved = await draftService.saveDraft(
      poiId: poiId,
      placeId: _draftPlaceId,
      countryId: _draftCountryId,
      tripId: _selectedTripId,
      title: _titleController.text.trim().isEmpty
          ? null
          : _titleController.text.trim(),
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
      entryDateTime: _selectedDate.millisecondsSinceEpoch,
      rating: _rating > 0 ? _rating : null,
      photoInputs: List<MemoryPhotoInput>.unmodifiable(_selectedPhotos),
    );
    if (!saved) return false;
    await sessionService.updateDraftMemoryFlag(true);
    return true;
  }

  Future<void> _requestExit() async {
    if (_saving || _exitPromptOpen) return;

    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;
    final primaryFocus = FocusManager.instance.primaryFocus;
    if (keyboardVisible && primaryFocus?.hasFocus == true) {
      primaryFocus?.unfocus();
      return;
    }

    if (!_isDirty) {
      _finishPop(false);
      return;
    }

    _exitPromptOpen = true;
    var completingExit = false;
    try {
      final action = await showAppModalBottomSheet<_MemoryExitAction>(
        context: context,
        useSafeArea: true,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (sheetContext) {
          final l10n = sheetContext.l10n;
          final colors = AppColorTokens.of(sheetContext);
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.addMemoryUnsavedTitle,
                  style: AppTypography.sectionTitle(colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.addMemoryUnsavedBody,
                  style: AppTypography.body(colors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.md),
                if (!widget.isEditing)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.edit_note_rounded,
                      color: colors.planned,
                    ),
                    title: Text(l10n.addMemoryKeepDraft),
                    onTap: () => Navigator.of(
                      sheetContext,
                    ).pop(_MemoryExitAction.keepDraft),
                  ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.delete_outline_rounded,
                    color: colors.error,
                  ),
                  title: Text(
                    l10n.addMemoryDiscardChanges,
                    style: TextStyle(color: colors.error),
                  ),
                  onTap: () =>
                      Navigator.of(sheetContext).pop(_MemoryExitAction.discard),
                ),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: Text(l10n.commonCancel),
                  ),
                ),
              ],
            ),
          );
        },
      );
      if (!mounted || action == null) return;
      await _cancelAndDrainDraftWrites();
      if (!mounted) return;

      if (action == _MemoryExitAction.keepDraft) {
        final saved = await _persistDraft();
        if (!mounted) return;
        if (!saved) {
          throw StateError('Draft could not be persisted.');
        }
      } else if (!widget.isEditing) {
        final draftService = ref.read(memoryDraftServiceProvider);
        final sessionService = ref.read(sessionServiceProvider);
        await draftService.clearDraft();
        await sessionService.updateDraftMemoryFlag(false);
        if (!mounted) return;
      }
      completingExit = true;
      _finishPop(false);
    } catch (error, stack) {
      debugPrint('AddMemoryScreen exit error: $error\n$stack');
      if (!mounted) return;
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.commonSomethingWentWrong,
      );
    } finally {
      if (mounted && !completingExit) {
        _exitPromptOpen = false;
      }
    }
  }

  void _finishPop([Object? result]) {
    if (!mounted) return;
    setState(() {
      _isDirty = false;
      _allowPop = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.pop(_firstMemory && result is bool ? null : result);
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);

    try {
      await _cancelAndDrainDraftWrites();
      if (!mounted) return;
      if (!widget.isEditing && _titleController.text.trim().isEmpty) {
        // Keep the field visually optional. Resolve the place-led fallback
        // only at commit time so an untouched form becomes a useful memory
        // title without pretending the person typed it.
        await _loadDisplayNames();
        if (!mounted) return;
      }
      final memoryService = ref.read(memoryCreationServiceProvider);
      final editingMemoryId = widget.memoryId;
      var skippedDuplicatePhotoCount = 0;
      final normalizedTitle = _titleController.text.trim().isNotEmpty
          ? _titleController.text.trim()
          : editingMemoryId == null
          ? _automaticCreateTitle
          : null;
      final normalizedNote = _noteController.text.trim().isNotEmpty
          ? _noteController.text.trim()
          : null;
      final addedPhotos = await _buildPhotoInputs();
      PropagationResult? result;
      String? savedMemoryId;

      if (editingMemoryId == null) {
        final normalizedPoiId = _effectivePoiId.trim();
        final geoContext = _effectiveGeoContext;
        if (normalizedPoiId.isEmpty && geoContext == null) {
          throw StateError(
            'Cannot create a place-led memory without geographic context.',
          );
        }
        final creationResult = await memoryService.createMemory(
          MemoryCreationRequest(
            poiId: normalizedPoiId.isEmpty ? null : normalizedPoiId,
            tripId: _selectedTripId,
            title: normalizedTitle,
            note: normalizedNote,
            entryDateTime: _selectedDate.millisecondsSinceEpoch,
            rating: _rating > 0 ? _rating : null,
            photos: addedPhotos,
            clearDraftOnSuccess: true,
            geoContext: geoContext,
          ),
        );
        savedMemoryId = creationResult.memoryId;
        result = creationResult.propagationResult;
        skippedDuplicatePhotoCount = creationResult.skippedDuplicatePhotoCount;
      } else {
        final updateResult = await memoryService.updateMemory(
          MemoryUpdateRequest(
            memoryId: editingMemoryId,
            tripId: _selectedTripId,
            title: normalizedTitle,
            note: normalizedNote,
            entryDateTime: _selectedDate.millisecondsSinceEpoch,
            rating: _rating > 0 ? _rating : null,
            addedPhotos: addedPhotos,
            photoIdsToDelete: _deletedPhotos
                .map((photo) => photo.photoId)
                .toList(growable: false),
          ),
        );
        skippedDuplicatePhotoCount = updateResult.skippedDuplicatePhotoCount;
      }

      if (!mounted) return;
      if (editingMemoryId == null) {
        try {
          await ref.read(sessionServiceProvider).updateDraftMemoryFlag(false);
        } catch (error, stack) {
          debugPrint(
            'AddMemoryScreen draft flag cleanup error: $error\n$stack',
          );
        }
        if (!mounted) return;
      }

      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.memoryAdded,
        title: _firstMemory
            ? context.l10n.firstMemorySaved
            : result?.localizedMessage(context.l10n) ??
                  context.l10n.addMemorySaved,
        detail: skippedDuplicatePhotoCount == 0
            ? null
            : context.l10n.addMemoryDuplicatePhotosSkipped(
                skippedDuplicatePhotoCount,
              ),
      );
      AppHaptics.success();
      _finishPop(_firstMemory ? savedMemoryId : true);
    } catch (e, stack) {
      debugPrint('AddMemoryScreen save error: $e\n$stack');
      if (!mounted) return;

      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.commonSomethingWentWrong,
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  void _stageExistingPhotoRemoval(MemoryDetailPhoto photo) {
    final index = _existingPhotos.indexOf(photo);
    if (index < 0) return;
    setState(() {
      _existingPhotos.removeAt(index);
      if (!_deletedPhotos.any(
        (candidate) => candidate.photoId == photo.photoId,
      )) {
        _deletedPhotos.add(photo);
      }
    });
    _scheduleDraftSave();
    AppFeedback.showStatus(
      context,
      kind: AppFeedbackKind.saved,
      title: context.l10n.addMemoryPhotoWillBeRemoved,
      actionLabel: context.l10n.commonUndo,
      onAction: () {
        if (!mounted) return;
        setState(() {
          _deletedPhotos.removeWhere(
            (candidate) => candidate.photoId == photo.photoId,
          );
          _existingPhotos.insert(index.clamp(0, _existingPhotos.length), photo);
        });
        _scheduleDraftSave();
      },
    );
  }

  Widget _buildPhotoSection(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    return _MemorySectionCard(
      icon: Icons.photo_library_outlined,
      title: l10n.addMemoryPhotos,
      subtitle: l10n.addMemoryPhotoHelper,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _PhotoAddButton(
                  icon: Icons.photo_library,
                  label: l10n.addMemoryGallery,
                  onTap: _pickPhotos,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _PhotoAddButton(
                  icon: Icons.camera_alt,
                  label: l10n.addMemoryCamera,
                  onTap: _takePhoto,
                ),
              ),
            ],
          ),
          if (_existingPhotos.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.galleryViewerInfo,
              style: AppTypography.caption(
                colors.textSecondary,
              ).copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final photo in _existingPhotos)
                  ClipRRect(
                    key: ValueKey('existing-memory-photo-${photo.photoId}'),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: _ExistingPhotoPreview(
                      photo: photo,
                      onRemove: () => _stageExistingPhotoRemoval(photo),
                    ),
                  ),
              ],
            ),
          ],
          if (_selectedPhotos.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: List.generate(_selectedPhotos.length, (index) {
                final photo = _selectedPhotos[index];
                return Stack(
                  key: ValueKey('selected-memory-photo-$index'),
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: _SelectedPhotoPreview(photo: photo),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Semantics(
                        button: true,
                        label: l10n.commonRemove,
                        excludeSemantics: true,
                        child: SizedBox.square(
                          dimension: 48,
                          child: IconButton(
                            tooltip: l10n.commonRemove,
                            onPressed: () {
                              setState(() => _selectedPhotos.removeAt(index));
                              _scheduleDraftSave();
                            },
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.black.withValues(
                                alpha: 0.72,
                              ),
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.close_rounded, size: 20),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final args = widget.args;
    final colors = AppColorTokens.of(context);
    final keyboardBottom = MediaQuery.viewInsetsOf(context).bottom;

    return PopScope(
      canPop: _allowPop || (!_isDirty && !_saving),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_requestExit());
      },
      child: Scaffold(
        backgroundColor: colors.appBackground,
        resizeToAvoidBottomInset: true,
        body: AppContentFrame(
          role: AppContentRole.form,
          child: SafeArea(
            child: Column(
              children: [
                CreateFlowHeader(
                  title: widget.isEditing
                      ? l10n.commonEdit
                      : _firstMemory
                      ? l10n.firstMemoryTitle
                      : l10n.addMemoryTitle,
                  subtitle: _firstMemory
                      ? l10n.firstMemorySubtitle
                      : l10n.addMemorySubtitle,
                  leading: EditorialIconButton(
                    icon: Icons.close_rounded,
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                    onPressed: _requestExit,
                  ),
                ),
                Expanded(
                  child: MotionFadeSwitcher(
                    child: _loadingExistingMemory
                        ? AppStateView(
                            key: const ValueKey('add-memory-loading'),
                            kind: AppStateKind.loading,
                            title: l10n.commonLoading,
                            message: l10n.addMemorySubtitle,
                          )
                        : _existingLoadFailed
                        ? AppStateView(
                            key: const ValueKey('add-memory-error'),
                            kind: AppStateKind.error,
                            title: l10n.commonSomethingWentWrong,
                            message: l10n.commonTryAgainLater,
                            primaryActionLabel: l10n.commonRetry,
                            onPrimaryAction: () {
                              setState(() {
                                _loadingExistingMemory = true;
                                _existingLoadFailed = false;
                              });
                              unawaited(_loadExistingMemory());
                            },
                          )
                        : AbsorbPointer(
                            absorbing: _saving,
                            child: SingleChildScrollView(
                              key: const ValueKey('add-memory-form'),
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.lg,
                                AppSpacing.sm,
                                AppSpacing.lg,
                                AppSpacing.xxl,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (_firstMemory &&
                                      _effectivePoiId.isEmpty &&
                                      _effectiveGeoContext == null)
                                    EditorialSecondaryButton(
                                      label: l10n.firstMemoryWhere,
                                      icon: Icons.add_location_alt_outlined,
                                      expand: true,
                                      onPressed: _changePoi,
                                    ),
                                  if ((_displayPoiName ??
                                              args?.prefillPoiName ??
                                              '')
                                          .isNotEmpty ||
                                      (_displayPlaceName ??
                                              args?.prefillPlaceName ??
                                              '')
                                          .isNotEmpty)
                                    _LocationHeader(
                                      poiName:
                                          _displayPoiName ??
                                          args?.prefillPoiName,
                                      placeName:
                                          _displayPlaceName ??
                                          args?.prefillPlaceName,
                                      onChange: _changePoi,
                                    ),
                                  const SizedBox(height: AppSpacing.md),
                                  _buildPhotoSection(context),
                                  const SizedBox(height: AppSpacing.md),
                                  if (_firstMemory)
                                    ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      leading: const Icon(
                                        Icons.calendar_today_outlined,
                                      ),
                                      title: Text(
                                        MaterialLocalizations.of(
                                          context,
                                        ).formatFullDate(_selectedDate),
                                      ),
                                      trailing: const Icon(Icons.edit_outlined),
                                      onTap: _pickDate,
                                    ),
                                  _StoryComposer(
                                    titleController: _titleController,
                                    noteController: _noteController,
                                    titleFocusNode: _titleFocusNode,
                                    noteFocusNode: _noteFocusNode,
                                    sectionLabel: l10n.addMemoryStorySection,
                                    titleLabel: l10n.addMemoryTitleHint,
                                    noteLabel: l10n.addMemoryNoteHint,
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  EditorialSecondaryButton(
                                    label: l10n.addMemoryDetailsSection,
                                    icon: _showOptionalDetails
                                        ? Icons.expand_less_rounded
                                        : Icons.tune_rounded,
                                    expand: true,
                                    onPressed: () => setState(
                                      () => _showOptionalDetails =
                                          !_showOptionalDetails,
                                    ),
                                  ),
                                  if (_showOptionalDetails) ...[
                                    const SizedBox(height: AppSpacing.md),
                                    _MemorySectionCard(
                                      icon: Icons.tune_rounded,
                                      title: l10n.addMemoryDetailsSection,
                                      child: Column(
                                        children: [
                                          ListTile(
                                            contentPadding: EdgeInsets.zero,
                                            leading: Icon(
                                              Icons.calendar_today,
                                              color: colors.visited,
                                            ),
                                            title: Text(
                                              MaterialLocalizations.of(
                                                context,
                                              ).formatMediumDate(_selectedDate),
                                              style: AppTypography.cardTitle(
                                                colors.textPrimary,
                                              ),
                                            ),
                                            trailing: TextButton(
                                              onPressed: _pickDate,
                                              child: Text(
                                                l10n.addMemoryChangeDate,
                                                style:
                                                    AppTypography.buttonLabel(
                                                      colors.planned,
                                                    ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: AppSpacing.xs),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Icon(
                                                    Icons.star_outline,
                                                    color: colors.wishlist,
                                                    size: 20,
                                                  ),
                                                  const SizedBox(
                                                    width: AppSpacing.xs,
                                                  ),
                                                  Expanded(
                                                    child: Text(
                                                      l10n.addMemoryRating,
                                                      style:
                                                          AppTypography.bodySmall(
                                                            colors
                                                                .textSecondary,
                                                          ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(
                                                height: AppSpacing.xs,
                                              ),
                                              Row(
                                                children: List.generate(5, (
                                                  index,
                                                ) {
                                                  final selected =
                                                      index < _rating;
                                                  return Semantics(
                                                    button: true,
                                                    selected: selected,
                                                    label:
                                                        '${l10n.addMemoryRating}: ${index + 1}',
                                                    excludeSemantics: true,
                                                    child: PressableScale(
                                                      pressedScale: 0.9,
                                                      child: SizedBox.square(
                                                        dimension: 48,
                                                        child: IconButton(
                                                          onPressed: () {
                                                            setState(() {
                                                              _rating =
                                                                  _rating ==
                                                                      index + 1
                                                                  ? 0
                                                                  : index + 1;
                                                            });
                                                            _scheduleDraftSave();
                                                          },
                                                          icon: Icon(
                                                            selected
                                                                ? Icons.star
                                                                : Icons
                                                                      .star_border,
                                                            color: selected
                                                                ? colors
                                                                      .wishlist
                                                                : colors
                                                                      .iconMuted,
                                                            size: 28,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  );
                                                }),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    _MemorySectionCard(
                                      icon: Icons.luggage_rounded,
                                      title: l10n.tripLabel,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: EditorialSecondaryButton(
                                                  onPressed: _createTrip,
                                                  icon: Icons.add_rounded,
                                                  label: l10n.tripNew,
                                                  expand: true,
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: EditorialSecondaryButton(
                                                  onPressed: _browseTrips,
                                                  icon: Icons.search_rounded,
                                                  label: l10n.tripBrowse,
                                                  expand: true,
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (_selectedTripId != null &&
                                              _selectedTripTitle
                                                      ?.trim()
                                                      .isNotEmpty ==
                                                  true) ...[
                                            const SizedBox(height: 14),
                                            Container(
                                              width: double.infinity,
                                              padding: const EdgeInsets.all(14),
                                              decoration: BoxDecoration(
                                                color: colors.planned
                                                    .withValues(alpha: 0.12),
                                                borderRadius:
                                                    BorderRadius.circular(16),
                                                border: Border.all(
                                                  color: colors.planned
                                                      .withValues(alpha: 0.24),
                                                ),
                                              ),
                                              child: Row(
                                                children: [
                                                  Icon(
                                                    Icons.luggage_rounded,
                                                    color: colors.planned,
                                                  ),
                                                  const SizedBox(width: 10),
                                                  Expanded(
                                                    child: Text(
                                                      _selectedTripTitle!
                                                          .trim(),
                                                      style:
                                                          AppTypography.cardTitle(
                                                            colors.textPrimary,
                                                          ),
                                                    ),
                                                  ),
                                                  TextButton(
                                                    onPressed: () {
                                                      setState(() {
                                                        _selectedTripId = null;
                                                        _selectedTripTitle =
                                                            null;
                                                      });
                                                      _scheduleDraftSave();
                                                    },
                                                    child: Text(
                                                      l10n.commonRemove,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                          if (_recentTrips.isNotEmpty) ...[
                                            Text(
                                              l10n.tripRecent,
                                              style: AppTypography.caption(
                                                colors.textMuted,
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 8,
                                              children: _recentTrips.map((
                                                trip,
                                              ) {
                                                final selected =
                                                    _selectedTripId == trip.id;
                                                return CreateFlowPill(
                                                  label: trip.title,
                                                  selected: selected,
                                                  accentColor: colors.planned,
                                                  onTap: () {
                                                    setState(() {
                                                      if (selected) {
                                                        _selectedTripId = null;
                                                        _selectedTripTitle =
                                                            null;
                                                      } else {
                                                        _selectedTripId =
                                                            trip.id;
                                                        _selectedTripTitle =
                                                            trip.title;
                                                      }
                                                    });
                                                    _scheduleDraftSave();
                                                  },
                                                );
                                              }).toList(),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: AnimatedPadding(
          duration: AppMotion.medium,
          curve: AppMotion.componentCurve,
          padding: EdgeInsets.only(bottom: keyboardBottom),
          child: CreateFlowStickyActionBar(
            child: EditorialPrimaryButton(
              label: _saving ? l10n.quickAddSaving : l10n.addMemorySave,
              icon: Icons.check_rounded,
              onPressed:
                  _saving ||
                      _loadingExistingMemory ||
                      (_firstMemory &&
                          _effectivePoiId.isEmpty &&
                          _effectiveGeoContext == null)
                  ? null
                  : _save,
              isLoading: _saving,
              expand: true,
            ),
          ),
        ),
      ),
    );
  }

  String get _automaticCreateTitle {
    return resolveMemoryCreateTitle(
      poiName: _displayPoiName ?? widget.args?.prefillPoiName,
      placeName: _displayPlaceName ?? widget.args?.prefillPlaceName,
      snapshotName: _effectiveGeoContext?.snapshotName,
      fallbackTitle: context.l10n.quickAddDefaultTitle,
    );
  }
}

enum _MemoryExitAction { keepDraft, discard }

class _LocationHeader extends StatelessWidget {
  final String? poiName;
  final String? placeName;
  final VoidCallback? onChange;

  const _LocationHeader({this.poiName, this.placeName, this.onChange});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);

    return CreateFlowContextCard(
      icon: Icons.place_rounded,
      title: poiName ?? context.l10n.addMemorySelectedLocation,
      subtitle: placeName,
      trailing: onChange == null
          ? null
          : TextButton(
              onPressed: onChange,
              child: Text(context.l10n.addMemoryChangeDate),
            ),
      accentColor: colors.visited,
    );
  }
}

class _StoryComposer extends StatelessWidget {
  final TextEditingController titleController;
  final TextEditingController noteController;
  final FocusNode titleFocusNode;
  final FocusNode noteFocusNode;
  final String sectionLabel;
  final String titleLabel;
  final String noteLabel;

  const _StoryComposer({
    required this.titleController,
    required this.noteController,
    required this.titleFocusNode,
    required this.noteFocusNode,
    required this.sectionLabel,
    required this.titleLabel,
    required this.noteLabel,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    InputDecoration decoration() => InputDecoration(
      filled: true,
      fillColor: colors.surfaceSoft.withValues(alpha: .46),
      contentPadding: const EdgeInsets.all(AppSpacing.md),
      border: OutlineInputBorder(
        borderRadius: AppRadius.borderMd,
        borderSide: BorderSide(color: colors.outlineSoft),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppRadius.borderMd,
        borderSide: BorderSide(color: colors.outlineSoft),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppRadius.borderMd,
        borderSide: BorderSide(color: colors.accentWarm, width: 1.6),
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: colors.outlineSoft),
        boxShadow: AppShadows.softCard,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              sectionLabel,
              style: AppTypography.sectionTitle(colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              titleLabel,
              style: AppTypography.caption(
                colors.textSecondary,
              ).copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.xs),
            TextField(
              controller: titleController,
              focusNode: titleFocusNode,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => noteFocusNode.requestFocus(),
              style: AppTypography.cardTitle(
                colors.textPrimary,
              ).copyWith(fontSize: 18),
              decoration: decoration(),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              noteLabel,
              style: AppTypography.caption(
                colors.textSecondary,
              ).copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.xs),
            TextField(
              controller: noteController,
              focusNode: noteFocusNode,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              minLines: 5,
              maxLines: 12,
              style: AppTypography.body(colors.textPrimary),
              decoration: decoration(),
            ),
          ],
        ),
      ),
    );
  }
}

class _MemorySectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget child;

  const _MemorySectionCard({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return CreateFlowSectionCard(
      icon: icon,
      title: title,
      subtitle: subtitle,
      child: child,
    );
  }
}

class _ExistingPhotoPreview extends StatelessWidget {
  final MemoryDetailPhoto photo;
  final VoidCallback onRemove;

  const _ExistingPhotoPreview({required this.photo, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final thumbnailPath = photo.thumbnailPath?.trim();
    final path = thumbnailPath != null && thumbnailPath.isNotEmpty
        ? thumbnailPath
        : photo.localPath;
    final file = File(path);
    return Stack(
      children: [
        AdaptiveLocalPhotoThumbnail(
          imagePath: file.path,
          measurementPath: photo.localPath,
          height: 118,
          errorBuilder: (context, error, stackTrace) {
            return CreateFlowPhotoPlaceholder(
              width: 118,
              height: 118,
              icon: Icons.broken_image_rounded,
            );
          },
        ),
        Positioned(
          top: 4,
          right: 4,
          child: Semantics(
            button: true,
            label: context.l10n.commonRemove,
            excludeSemantics: true,
            child: SizedBox.square(
              dimension: 48,
              child: IconButton(
                tooltip: context.l10n.commonRemove,
                onPressed: onRemove,
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black.withValues(alpha: 0.72),
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.close_rounded, size: 20),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SelectedPhotoPreview extends StatefulWidget {
  final MemoryPhotoInput photo;

  const _SelectedPhotoPreview({required this.photo});

  @override
  State<_SelectedPhotoPreview> createState() => _SelectedPhotoPreviewState();
}

class _SelectedPhotoPreviewState extends State<_SelectedPhotoPreview> {
  AssetEntity? _asset;

  @override
  void initState() {
    super.initState();
    _loadAsset();
  }

  Future<void> _loadAsset() async {
    if (!widget.photo.isAsset) return;
    final asset = await AssetEntity.fromId(widget.photo.assetId!);
    if (!mounted) return;
    setState(() => _asset = asset);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.photo.isFile) {
      return AdaptiveLocalPhotoThumbnail(
        imagePath: widget.photo.filePath!,
        measurementPath: widget.photo.filePath!,
        height: 118,
      );
    }

    if (_asset == null) {
      return const CreateFlowPhotoPlaceholder(width: 118, height: 118);
    }

    return FutureBuilder<typed_data.Uint8List?>(
      future: _asset!.thumbnailDataWithSize(const ThumbnailSize(420, 240)),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data == null) {
          return const CreateFlowPhotoPlaceholder(width: 118, height: 118);
        }

        final aspectRatio = _asset!.width > 0 && _asset!.height > 0
            ? _asset!.width / _asset!.height
            : AdaptivePhotoGeometry.fallbackAspectRatio;
        final width = AdaptivePhotoGeometry.thumbnailWidth(
          height: 118,
          aspectRatio: aspectRatio,
          minWidth: 82,
          maxWidth: 206,
        );
        return Image.memory(
          snapshot.data!,
          width: width,
          height: 118,
          fit: BoxFit.cover,
        );
      },
    );
  }
}

class _PhotoAddButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PhotoAddButton({
    required this.icon,
    required this.label,
    required this.onTap,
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
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Ink(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceSoft.withValues(alpha: 0.48),
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: colors.outlineSoft),
              ),
              child: Row(
                children: [
                  Icon(icon, color: colors.visited, size: 20),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      label,
                      style: AppTypography.bodySmall(colors.textSecondary),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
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
