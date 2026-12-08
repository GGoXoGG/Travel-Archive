import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as mgl;

import '../../../../app/design/app_design.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/services/osm_identity_resolver.dart';
import '../../../../core/poi/poi_category_catalog.dart';
import '../../../../core/utils/locale_formatters.dart';
import '../../../../core/widgets/editorial_widgets.dart';
import '../../../../core/widgets/app_state_widgets.dart';
import '../../../../core/widgets/app_modal_sheet.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../place_map/application/place_map_actions_controller.dart';
import '../travel_place_ui.dart';
import 'travel_place_map_basics.dart';

const travelMapAddPoiTypes = PoiCategoryCatalog.orderedKeys;

class TravelMapAddPoiResult {
  final String poiId;
  final PlaceMapPoiCreateAction action;

  const TravelMapAddPoiResult({required this.poiId, required this.action});
}

class TravelMapPoiSuggestionChoice {
  final TravelMapPoiSuggestion? suggestion;

  const TravelMapPoiSuggestionChoice.suggestion(this.suggestion);
  const TravelMapPoiSuggestionChoice.manual() : suggestion = null;
}

class TravelMapPoiSuggestionSheet extends StatelessWidget {
  final List<TravelMapPoiSuggestion> suggestions;

  const TravelMapPoiSuggestionSheet({super.key, required this.suggestions});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.travelMapChoosePlaceTitle,
                style: AppTypography.cardTitle(colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                context.l10n.travelMapChoosePlaceBody,
                style: AppTypography.bodySmall(colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.md),
              for (final suggestion in suggestions) ...[
                Material(
                  color: colors.surfaceSoft.withValues(alpha: 0.58),
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    onTap: () => Navigator.of(
                      context,
                    ).pop(TravelMapPoiSuggestionChoice.suggestion(suggestion)),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Row(
                        children: [
                          TravelPlaceIconBadge(
                            icon: travelPlaceTypeIcon(suggestion.type),
                            color: travelPlaceTypeColor(
                              context,
                              suggestion.type,
                            ),
                            size: 38,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  suggestion.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.buttonLabel(
                                    colors.textPrimary,
                                  ),
                                ),
                                Text(
                                  '${context.l10n.poiTypeLabel(suggestion.type)} · '
                                  '${LocaleFormatters.distance(context, suggestion.distanceMeters)}',
                                  style: AppTypography.caption(
                                    colors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: colors.iconMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
              EditorialSecondaryButton(
                label: context.l10n.addPoiTitle,
                icon: Icons.add_location_alt_rounded,
                onPressed: () => Navigator.of(
                  context,
                ).pop(const TravelMapPoiSuggestionChoice.manual()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TravelMapAddPoiSheet extends ConsumerStatefulWidget {
  final TravelDestination place;
  final mgl.LatLng initialPoint;
  final OsmIdentity? tileOsmIdentity;
  final String? initialName;
  final String? initialType;

  const TravelMapAddPoiSheet({
    super.key,
    required this.place,
    required this.initialPoint,
    this.tileOsmIdentity,
    this.initialName,
    this.initialType,
  });

  @override
  ConsumerState<TravelMapAddPoiSheet> createState() =>
      _TravelMapAddPoiSheetState();
}

class _TravelMapAddPoiSheetState extends ConsumerState<TravelMapAddPoiSheet> {
  late final TextEditingController _nameCtrl;
  late mgl.LatLng _point;
  late TapToAddOsmIdentityContext _tapIdentityContext;
  String _type = PoiCategoryCatalog.other;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName);
    _point = widget.initialPoint;
    _type = PoiCategoryCatalog.canonicalize(
      widget.initialType ?? PoiCategoryCatalog.other,
    );
    _tapIdentityContext = TapToAddOsmIdentityContext.fromTappedFeature(
      widget.tileOsmIdentity,
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _nameCtrl.text.trim();
    final type = _type;
    final point = _point;
    const action = PlaceMapPoiCreateAction.saveOnly;
    if (name.isEmpty) {
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.blocked,
        title: context.l10n.addPoiNameRequired,
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final poiId = await ref
          .read(placeMapActionsControllerProvider)
          .createUserPoi(
            place: widget.place,
            name: name,
            type: type,
            lat: point.latitude,
            lon: point.longitude,
            action: action,
            tileOsmIdentity: _tapIdentityContext.identity,
          );
      if (!mounted) return;
      Navigator.of(
        context,
      ).pop(TravelMapAddPoiResult(poiId: poiId, action: action));
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: context.l10n.commonSomethingWentWrong,
      );
    }
  }

  Future<void> _selectCategory() async {
    final next = await showAppModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColorTokens.of(context).surfaceGlassLike,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (_) => _TravelMapPoiCategoryPicker(selectedType: _type),
    );
    if (!mounted || next == null || next == _type) return;
    setState(() => _type = next);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      top: false,
      child: AnimatedPadding(
        duration: AppMotion.medium,
        curve: AppMotion.componentCurve,
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.md + bottomInset,
        ),
        child: SingleChildScrollView(
          reverse: true,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: EditorialCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            backgroundColor: colors.surfaceGlassLike,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.l10n.addPoiTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.cardTitle(colors.textPrimary),
                      ),
                    ),
                    EditorialIconButton(
                      icon: Icons.close_rounded,
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).closeButtonTooltip,
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(),
                      size: 42,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _nameCtrl,
                  autofocus: true,
                  enabled: !_saving,
                  style: AppTypography.body(colors.textPrimary),
                  decoration: InputDecoration(
                    labelText: context.l10n.addPoiNameLabel,
                    hintText: context.l10n.addPoiNameHint,
                    labelStyle: AppTypography.caption(colors.textSecondary),
                    hintStyle: AppTypography.bodySmall(colors.textMuted),
                    filled: true,
                    fillColor: colors.surfaceSoft.withValues(alpha: 0.54),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      borderSide: BorderSide(color: colors.outlineSoft),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      borderSide: BorderSide(color: colors.outlineSoft),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      borderSide: BorderSide(
                        color: colors.accentWarm,
                        width: 1.4,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _TravelMapPoiCategorySelector(
                  label: context.l10n.poiTypeLabel(_type),
                  icon: travelPlaceTypeIcon(_type),
                  color: travelPlaceTypeColor(context, _type),
                  enabled: !_saving,
                  onTap: _selectCategory,
                ),
                const SizedBox(height: AppSpacing.lg),
                EditorialPrimaryButton(
                  label: _saving
                      ? context.l10n.quickAddSaving
                      : context.l10n.addMemorySave,
                  icon: Icons.check_rounded,
                  onPressed: _saving ? null : _save,
                  isLoading: _saving,
                  expand: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TravelMapPoiCategorySelector extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool enabled;
  final VoidCallback onTap;

  const _TravelMapPoiCategorySelector({
    required this.label,
    required this.icon,
    required this.color,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Semantics(
      button: true,
      enabled: enabled,
      label: context.l10n.addPoiCategorySelect,
      child: Material(
        color: colors.surfaceSoft.withValues(alpha: .54),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: enabled ? onTap : null,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: colors.outlineSoft),
            ),
            child: Row(
              children: [
                TravelPlaceIconBadge(icon: icon, color: color, size: 38),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.body(colors.textPrimary),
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

class _TravelMapPoiCategoryPicker extends StatelessWidget {
  final String selectedType;

  const _TravelMapPoiCategoryPicker({required this.selectedType});

  @override
  Widget build(BuildContext context) {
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
          itemCount: travelMapAddPoiTypes.length + 1,
          separatorBuilder: (_, index) => index == 0
              ? const SizedBox(height: AppSpacing.sm)
              : Divider(height: 1, color: colors.dividerSoft),
          itemBuilder: (context, index) {
            if (index == 0) {
              return Row(
                children: [
                  Expanded(
                    child: Text(
                      context.l10n.addPoiCategorySelect,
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
            final type = travelMapAddPoiTypes[index - 1];
            final selected = type == selectedType;
            final color = travelPlaceTypeColor(context, type);
            return ListTile(
              contentPadding: EdgeInsets.zero,
              minTileHeight: 58,
              onTap: () => Navigator.of(context).pop(type),
              leading: TravelPlaceIconBadge(
                icon: travelPlaceTypeIcon(type),
                color: color,
                size: 38,
              ),
              title: Text(
                context.l10n.poiTypeLabel(type),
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
