import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design/app_design.dart';
import '../../../app/providers/content_providers.dart';
import '../../../app/providers/entity_providers.dart';
import '../../../core/accessibility/app_semantics.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/country_flag.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../l10n/app_localizations.dart';

/// Native, full-height country browser for Atlas.
///
/// The browser intentionally mirrors the map's three product states rather
/// than exposing database language. A marked country is recognisable before a
/// user reads a line of text; flags aid scanability without becoming the sole
/// status signal.
class AtlasAccessibleBrowser extends ConsumerStatefulWidget {
  final String? selectedCountryId;
  final ValueChanged<Country> onOpenCountry;
  final ValueChanged<Country>? onOpenCountryInfo;
  final ValueChanged<Country> onShowOnMap;
  final ValueChanged<Country> onSelected;
  final bool embedded;

  const AtlasAccessibleBrowser({
    super.key,
    required this.selectedCountryId,
    required this.onOpenCountry,
    this.onOpenCountryInfo,
    required this.onShowOnMap,
    required this.onSelected,
    this.embedded = false,
  });

  @override
  ConsumerState<AtlasAccessibleBrowser> createState() =>
      _AtlasAccessibleBrowserState();
}

class _AtlasAccessibleBrowserState
    extends ConsumerState<AtlasAccessibleBrowser> {
  String _query = '';
  String? _status;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    final locale = Localizations.localeOf(context);
    final localizedContent = ref.read(localizedContentServiceProvider);
    final countries = ref.watch(atlasCountriesProvider);

    return Material(
      color: colors.appBackground,
      child: SafeArea(
        top: !widget.embedded,
        child: FocusTraversalGroup(
          policy: WidgetOrderTraversalPolicy(),
          child: countries.when(
            loading: () => AppStateView(
              kind: AppStateKind.loading,
              title: l10n.a11yCountryListTitle,
              message: l10n.commonLoading,
            ),
            error: (error, _) {
              if (kDebugMode) {
                debugPrint(
                  '[AtlasAccessibleBrowser] country source failure '
                  'type=${error.runtimeType}',
                );
              }
              return AppStateView(
                kind: AppStateKind.error,
                title: l10n.commonSomethingWentWrong,
                message: l10n.commonTryAgainLater,
                primaryActionLabel: l10n.commonRetry,
                onPrimaryAction: () => ref.invalidate(atlasCountriesProvider),
              );
            },
            data: (items) {
              final filtered =
                  items
                      .where((country) {
                        final name = localizedContent.countryDisplayName(
                          country,
                          locale,
                        );
                        final matchesText =
                            _query.trim().isEmpty ||
                            name.toLowerCase().contains(
                              _query.trim().toLowerCase(),
                            );
                        return matchesText &&
                            (_status == null || country.status == _status);
                      })
                      .toList(growable: false)
                    ..sort((a, b) {
                      final selectedA = a.id == widget.selectedCountryId
                          ? 0
                          : 1;
                      final selectedB = b.id == widget.selectedCountryId
                          ? 0
                          : 1;
                      if (selectedA != selectedB) return selectedA - selectedB;
                      final statusA = _statusRank(a.status);
                      final statusB = _statusRank(b.status);
                      if (statusA != statusB) return statusA - statusB;
                      return localizedContent
                          .countryDisplayName(a, locale)
                          .compareTo(
                            localizedContent.countryDisplayName(b, locale),
                          );
                    });

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.xs,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: AppSemanticHeading(
                            label: l10n.a11yCountryListTitle,
                            child: Text(
                              l10n.a11yCountryListTitle,
                              style: AppTypography.sectionTitle(
                                colors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                        Text(
                          l10n.a11yCountryListSummary(filtered.length),
                          style: AppTypography.caption(colors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: TextField(
                      autofocus: false,
                      onChanged: (value) => setState(() => _query = value),
                      textInputAction: TextInputAction.search,
                      style: AppTypography.body(colors.textPrimary),
                      decoration: InputDecoration(
                        hintText: l10n.a11yBrowseCountries,
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: colors.iconMuted,
                        ),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: MaterialLocalizations.of(
                                  context,
                                ).deleteButtonTooltip,
                                onPressed: () => setState(() => _query = ''),
                                icon: const Icon(Icons.clear_rounded),
                              ),
                      ),
                    ),
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.sm,
                    ),
                    child: Row(
                      children: [
                        _AtlasStatusFilter(
                          label: l10n.statsVisited,
                          color: colors.visited,
                          selected: _status == 'visited',
                          onTap: () => _toggleStatus('visited'),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        _AtlasStatusFilter(
                          label: l10n.statsWishlist,
                          color: colors.wishlist,
                          selected: _status == 'wishlist',
                          onTap: () => _toggleStatus('wishlist'),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        _AtlasStatusFilter(
                          label: l10n.statsPlanned,
                          color: colors.planned,
                          selected: _status == 'planned',
                          onTap: () => _toggleStatus('planned'),
                        ),
                      ],
                    ),
                  ),
                  AppSemanticStatus(
                    label: l10n.a11yCountryListSummary(filtered.length),
                    liveRegion: true,
                    child: const SizedBox.shrink(),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? AppStateView(
                            kind: AppStateKind.empty,
                            title: l10n.a11yCountryListTitle,
                            message: l10n.commonTryAgainLater,
                          )
                        : ListView.separated(
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.lg,
                              AppSpacing.xs,
                              AppSpacing.lg,
                              AppSpacing.xxl,
                            ),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: AppSpacing.sm),
                            itemBuilder: (context, index) {
                              final country = filtered[index];
                              return StaggeredRevealItem(
                                index: index,
                                maxAnimatedItems: 8,
                                child: _AtlasCountryRow(
                                  country: country,
                                  name: localizedContent.countryDisplayName(
                                    country,
                                    locale,
                                  ),
                                  selected:
                                      country.id == widget.selectedCountryId,
                                  onShowOnMap: () {
                                    widget.onSelected(country);
                                    widget.onShowOnMap(country);
                                  },
                                  onOpen: () {
                                    widget.onSelected(country);
                                    widget.onOpenCountry(country);
                                  },
                                  onOpenInfo: widget.onOpenCountryInfo == null
                                      ? null
                                      : () {
                                          widget.onSelected(country);
                                          widget.onOpenCountryInfo!(country);
                                        },
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _toggleStatus(String status) {
    setState(() => _status = _status == status ? null : status);
  }
}

int _statusRank(String status) => switch (status) {
  'visited' => 0,
  'wishlist' => 1,
  'planned' => 2,
  _ => 3,
};

class _AtlasStatusFilter extends StatelessWidget {
  const _AtlasStatusFilter({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final foreground = AppContentContrastColors.foregroundOn(color);
    return PressableScale(
      pressedScale: 0.96,
      child: Material(
        color: selected ? color : colors.surfaceRaised,
        borderRadius: AppRadius.borderPill,
        child: InkWell(
          borderRadius: AppRadius.borderPill,
          onTap: onTap,
          child: AnimatedContainer(
            duration: MotionDurations.card,
            curve: MotionCurves.entrance,
            constraints: const BoxConstraints(minHeight: 42),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: AppRadius.borderPill,
              border: Border.all(color: selected ? color : colors.outlineSoft),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.circle_rounded,
                  size: 10,
                  color: selected ? foreground : color,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  label,
                  style: AppTypography.buttonLabel(
                    selected ? foreground : colors.textSecondary,
                  ).copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AtlasCountryRow extends StatelessWidget {
  const _AtlasCountryRow({
    required this.country,
    required this.name,
    required this.selected,
    required this.onShowOnMap,
    required this.onOpen,
    this.onOpenInfo,
  });

  final Country country;
  final String name;
  final bool selected;
  final VoidCallback onShowOnMap;
  final VoidCallback onOpen;
  final VoidCallback? onOpenInfo;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    final statusColor = switch (country.status) {
      'visited' => colors.visited,
      'planned' => colors.planned,
      'wishlist' => colors.wishlist,
      _ => colors.textMuted,
    };
    final statusLabel = switch (country.status) {
      'visited' => l10n.statsVisited,
      'planned' => l10n.statsPlanned,
      'wishlist' => l10n.statsWishlist,
      _ => l10n.countryNotVisitedState,
    };
    final marked =
        country.status == 'visited' ||
        country.status == 'planned' ||
        country.status == 'wishlist';
    // Keep status visible without turning marked countries into heavy opaque
    // blocks. Every marked state uses the same light-tint treatment.
    final background = marked
        ? statusColor.withValues(alpha: 0.18)
        : selected
        ? colors.selectedSurface
        : colors.surfaceRaised;
    final foreground = colors.textPrimary;
    final secondary = marked ? statusColor : colors.textSecondary;
    final flag = CountryFlag.emoji(country.id);

    return Semantics(
      button: true,
      selected: selected,
      label: '$name. $statusLabel',
      hint: l10n.a11yShowOnMap,
      value: selected ? l10n.a11ySelected : null,
      child: Material(
        color: background,
        borderRadius: AppRadius.borderLg,
        child: InkWell(
          borderRadius: AppRadius.borderLg,
          onTap: onShowOnMap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 76),
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.sm,
              AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              borderRadius: AppRadius.borderLg,
              border: Border.all(
                color: marked
                    ? statusColor.withValues(alpha: 0.38)
                    : colors.outlineSoft,
                width: selected ? 1.5 : 1,
              ),
              boxShadow: selected || marked ? AppShadows.softCard : null,
            ),
            child: Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: marked
                        ? statusColor.withValues(alpha: 0.14)
                        : colors.surfaceSoft,
                    borderRadius: AppRadius.borderMd,
                  ),
                  child: SizedBox.square(
                    dimension: 44,
                    child: Center(
                      child: Text(
                        flag ?? '🌍',
                        style: const TextStyle(fontSize: 25),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: AppTypography.cardTitle(foreground)),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        statusLabel,
                        style: AppTypography.caption(secondary),
                      ),
                    ],
                  ),
                ),
                Semantics(
                  button: onOpenInfo != null,
                  label: l10n.geographicInfoCta,
                  child: IconButton(
                    tooltip: l10n.geographicInfoCta,
                    onPressed: onOpenInfo,
                    icon: Icon(
                      Icons.info_outline_rounded,
                      color: marked ? statusColor : colors.iconMuted,
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: l10n.a11yOpenCountry,
                  child: IconButton(
                    tooltip: l10n.a11yOpenCountry,
                    onPressed: onOpen,
                    icon: Icon(
                      Icons.arrow_outward_rounded,
                      color: marked ? statusColor : colors.iconMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
