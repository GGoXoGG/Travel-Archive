import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/design/app_design.dart';
import '../../../app/providers/content_providers.dart';
import '../../../app/providers/entity_providers.dart';
import '../../../app/providers/geographic_providers.dart';
import '../../../app/providers/offline_map_providers.dart';
import '../../../core/utils/country_flag.dart';
import '../../../core/poi/poi_category_catalog.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../memory/presentation/create_flow_ui.dart';
import '../../../l10n/app_localizations.dart';
import 'poi_ui.dart';

class AddPoiScreen extends ConsumerStatefulWidget {
  final String destinationId;
  final double? initialLat;
  final double? initialLon;

  const AddPoiScreen({
    super.key,
    required this.destinationId,
    this.initialLat,
    this.initialLon,
  });
  @override
  ConsumerState<AddPoiScreen> createState() => _AddPoiScreenState();
}

class _AddPoiScreenState extends ConsumerState<AddPoiScreen> {
  final _nameCtrl = TextEditingController();
  String _type = PoiCategoryCatalog.other;
  final _latCtrl = TextEditingController();
  final _lonCtrl = TextEditingController();
  bool _saving = false;
  String? _nameError;
  String? _coordinatesError;

  static const _types = PoiCategoryCatalog.orderedKeys;

  @override
  void initState() {
    super.initState();
    if (widget.initialLat != null && widget.initialLon != null) {
      _latCtrl.text = widget.initialLat!.toStringAsFixed(6);
      _lonCtrl.text = widget.initialLon!.toStringAsFixed(6);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _latCtrl.dispose();
    _lonCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() {
        _nameError = context.l10n.addPoiNameRequired;
        _coordinatesError = null;
      });
      return;
    }

    final lat = double.tryParse(_latCtrl.text.trim());
    final lon = double.tryParse(_lonCtrl.text.trim());
    if (lat == null ||
        lon == null ||
        lat < -90 ||
        lat > 90 ||
        lon < -180 ||
        lon > 180) {
      setState(() {
        _nameError = null;
        _coordinatesError = context.l10n.addPoiCoordinatesHint;
      });
      return;
    }

    if (!await _coordinatesBelongToSelectedDestination(lat: lat, lon: lon)) {
      if (!mounted) return;
      setState(() {
        _nameError = null;
        _coordinatesError =
            context.l10n.addPoiCoordinatesOutsideDestinationArea;
      });
      return;
    }

    setState(() {
      _nameError = null;
      _coordinatesError = null;
    });

    setState(() => _saving = true);
    try {
      final repository = await ref.read(geoEntityRepositoryProvider.future);
      final place = await repository.destination(widget.destinationId);
      if (place == null) {
        throw StateError('Destination not found in active geographic package');
      }
      await ref
          .read(userGeoStoreProvider)
          .createUserPoi(
            destinationStableId: place.id,
            countryIso2: place.countryId,
            name: _nameCtrl.text.trim(),
            lat: lat,
            lon: lon,
            categoryKey: _type,
          );
      if (mounted) {
        AppFeedback.showStatus(
          context,
          kind: AppFeedbackKind.saved,
          title: context.l10n.addPoiAdded,
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showStatus(
          context,
          kind: AppFeedbackKind.error,
          title: context.l10n.commonSomethingWentWrong,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Uses the precise offline destination rectangle whenever it exists.
  /// Destinations without a downloaded boundary use a bounded 35 km fallback
  /// around their catalog centre so an unrelated POI cannot be attached by
  /// accident.
  Future<bool> _coordinatesBelongToSelectedDestination({
    required double lat,
    required double lon,
  }) async {
    final offlineDestination = await ref
        .read(offlineMapRepositoryProvider)
        .destinationForId(widget.destinationId);
    if (offlineDestination != null &&
        offlineDestination.bounds.isGeographicallyValid) {
      final bounds = offlineDestination.bounds;
      return lat >= bounds.south &&
          lat <= bounds.north &&
          lon >= bounds.west &&
          lon <= bounds.east;
    }

    final repository = await ref.read(geoEntityRepositoryProvider.future);
    final place = await repository.destination(widget.destinationId);
    if (place == null) return false;
    return _haversineMeters(lat, lon, place.lat, place.lon) <= 35000;
  }

  double _haversineMeters(double lat1, double lon1, double lat2, double lon2) {
    const earthRadiusMeters = 6371000.0;
    final latitudeDelta = _degreesToRadians(lat2 - lat1);
    final longitudeDelta = _degreesToRadians(lon2 - lon1);
    final value =
        math.sin(latitudeDelta / 2) * math.sin(latitudeDelta / 2) +
        math.cos(_degreesToRadians(lat1)) *
            math.cos(_degreesToRadians(lat2)) *
            math.sin(longitudeDelta / 2) *
            math.sin(longitudeDelta / 2);
    return earthRadiusMeters *
        2 *
        math.atan2(math.sqrt(value), math.sqrt(1 - value));
  }

  double _degreesToRadians(double degrees) => degrees * math.pi / 180;

  Future<void> _selectCategory() async {
    final next = await showAppModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColorTokens.of(context).surfaceGlassLike,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (context) =>
          _PoiCategoryPickerSheet(types: _types, selectedType: _type),
    );
    if (!mounted || next == null || next == _type) return;
    setState(() => _type = next);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    final keyboardBottom = MediaQuery.viewInsetsOf(context).bottom;
    final locale = Localizations.localeOf(context);
    final placeAsync = ref.watch(destinationProvider(widget.destinationId));
    final place = placeAsync.maybeWhen(
      data: (value) => value,
      orElse: () => null,
    );
    final countryAsync = place == null
        ? null
        : ref.watch(countryProvider(place.countryId));
    final placeLabel = place == null
        ? widget.destinationId
        : ref
              .watch(
                localizedPlaceNameProvider((
                  place: place,
                  languageCode: locale.languageCode,
                )),
              )
              .maybeWhen(data: (value) => value, orElse: () => place.name);
    final countryLabel =
        countryAsync?.maybeWhen(
          data: (country) => country?.name ?? place?.countryId ?? '',
          orElse: () => place?.countryId ?? '',
        ) ??
        '';
    return Scaffold(
      backgroundColor: colors.appBackground,
      resizeToAvoidBottomInset: true,
      body: PoiBackground(
        child: SafeArea(
          child: Column(
            children: [
              CreateFlowHeader(
                title: l10n.addPoiTitle,
                leading: EditorialIconButton(
                  icon: Icons.close_rounded,
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: () => context.pop(),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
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
                      AnimatedSectionReveal(
                        child: _PoiLocationContextCard(
                          flag: CountryFlag.emoji(place?.countryId) ?? '🌐',
                          country: countryLabel,
                          destination: placeLabel,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AnimatedSectionReveal(
                        delay: AppMotion.revealDelay1,
                        child: PoiSectionCard(
                          icon: Icons.edit_location_alt_rounded,
                          title: l10n.addPoiNameLabel,
                          subtitle: l10n.addPoiNameHint,
                          child: TextField(
                            controller: _nameCtrl,
                            enabled: !_saving,
                            textInputAction: TextInputAction.next,
                            style: AppTypography.cardTitle(
                              colors.textPrimary,
                            ).copyWith(fontSize: 18),
                            decoration: InputDecoration(
                              hintText: l10n.addPoiNameHint,
                              errorText: _nameError,
                              prefixIcon: Icon(
                                Icons.place_rounded,
                                color: colors.iconMuted,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AnimatedSectionReveal(
                        delay: AppMotion.revealDelay2,
                        child: PoiSectionCard(
                          icon: Icons.category_rounded,
                          title: l10n.addPoiCategorySelect,
                          child: _PoiCategorySelector(
                            label: l10n.poiTypeLabel(_type),
                            icon: poiTypeIcon(_type),
                            color: poiTypeColor(context, _type),
                            enabled: !_saving,
                            onTap: _selectCategory,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AnimatedSectionReveal(
                        delay: AppMotion.revealDelay4,
                        child: PoiSectionCard(
                          icon: Icons.gps_fixed_rounded,
                          title: l10n.addPoiCoordinatesTitle,
                          subtitle: l10n.addPoiCoordinatesSuggestion,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _latCtrl,
                                      enabled: !_saving,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            signed: true,
                                            decimal: true,
                                          ),
                                      textInputAction: TextInputAction.next,
                                      style: AppTypography.body(
                                        colors.textPrimary,
                                      ),
                                      decoration: InputDecoration(
                                        labelText: l10n.addPoiLatitude,
                                        hintText: '41.0082',
                                        errorText: _coordinatesError,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: TextField(
                                      controller: _lonCtrl,
                                      enabled: !_saving,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            signed: true,
                                            decimal: true,
                                          ),
                                      textInputAction: TextInputAction.done,
                                      style: AppTypography.body(
                                        colors.textPrimary,
                                      ),
                                      decoration: InputDecoration(
                                        labelText: l10n.addPoiLongitude,
                                        hintText: '28.9784',
                                        errorText: _coordinatesError,
                                      ),
                                      onSubmitted: (_) {
                                        if (!_saving) _save();
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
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
            onPressed: _saving ? null : _save,
            isLoading: _saving,
            expand: true,
          ),
        ),
      ),
    );
  }
}

class _PoiLocationContextCard extends StatelessWidget {
  final String flag;
  final String country;
  final String destination;

  const _PoiLocationContextCard({
    required this.flag,
    required this.country,
    required this.destination,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return EditorialCard(
      child: Row(
        children: [
          SizedBox.square(
            dimension: 48,
            child: Center(
              child: Text(flag, style: const TextStyle(fontSize: 29)),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  country,
                  style: AppTypography.cardTitle(colors.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  destination,
                  style: AppTypography.bodySmall(colors.textSecondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PoiCategorySelector extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool enabled;
  final VoidCallback onTap;

  const _PoiCategorySelector({
    required this.label,
    required this.icon,
    required this.color,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return PressableScale(
      enabled: enabled,
      pressedScale: 0.98,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: AppRadius.borderMd,
          onTap: enabled ? onTap : null,
          child: AnimatedContainer(
            duration: MotionDurations.card,
            curve: MotionCurves.entrance,
            constraints: const BoxConstraints(minHeight: 54),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: AppRadius.borderMd,
              border: Border.all(color: color.withValues(alpha: 0.28)),
            ),
            child: Row(
              children: [
                Icon(icon, size: 20, color: color),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.buttonLabel(color),
                  ),
                ),
                Icon(Icons.expand_more_rounded, color: colors.iconMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PoiCategoryPickerSheet extends StatelessWidget {
  final List<String> types;
  final String selectedType;

  const _PoiCategoryPickerSheet({
    required this.types,
    required this.selectedType,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .72,
        ),
        child: ListView.separated(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          itemCount: types.length + 1,
          separatorBuilder: (_, index) => index == 0
              ? const SizedBox(height: AppSpacing.sm)
              : Divider(height: 1, color: colors.dividerSoft),
          itemBuilder: (context, index) {
            if (index == 0) {
              return Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.addPoiCategorySelect,
                      style: AppTypography.sectionTitle(colors.textPrimary),
                    ),
                  ),
                  EditorialIconButton(
                    icon: Icons.close_rounded,
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                    onPressed: () => Navigator.of(context).pop(),
                    size: 40,
                  ),
                ],
              );
            }
            final type = types[index - 1];
            final selected = type == selectedType;
            final color = poiTypeColor(context, type);
            return ListTile(
              contentPadding: EdgeInsets.zero,
              minTileHeight: 58,
              onTap: () => Navigator.of(context).pop(type),
              leading: PoiIconBadge(
                icon: poiTypeIcon(type),
                color: color,
                size: 38,
              ),
              title: Text(
                l10n.poiTypeLabel(type),
                style: AppTypography.body(colors.textPrimary),
              ),
              trailing: selected
                  ? Icon(Icons.check_circle_rounded, color: color)
                  : Icon(
                      Icons.radio_button_unchecked_rounded,
                      color: colors.iconMuted,
                    ),
            );
          },
        ),
      ),
    );
  }
}
