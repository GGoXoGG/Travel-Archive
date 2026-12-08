import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_earth_globe/flutter_earth_globe.dart';
import 'package:flutter_earth_globe/flutter_earth_globe_controller.dart';
import 'package:flutter_earth_globe/point.dart';
import 'package:flutter_earth_globe/globe_coordinates.dart';
import 'package:flutter_earth_globe/sphere_style.dart';
import 'package:flutter_earth_globe/misc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/content_providers.dart';
import '../../../app/providers/database_providers.dart';
import '../../../app/providers/entity_providers.dart';
import '../../../app/providers/geographic_providers.dart';
import '../../../app/design/app_design.dart';
import '../../../core/database/app_database.dart';
import '../../../core/map_engine/performance/map_engine_prewarmer.dart';
import '../../../core/services/localized_content_service.dart';
import '../../../core/utils/status_propagation_l10n.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../l10n/app_localizations.dart';

class GlobeScreen extends ConsumerStatefulWidget {
  const GlobeScreen({super.key});
  @override
  ConsumerState<GlobeScreen> createState() => _GlobeScreenState();
}

class _GlobeScreenState extends ConsumerState<GlobeScreen> {
  late FlutterEarthGlobeController _ctrl;
  final Set<String> _addedPointIds = {};
  bool _isZooming = false;

  @override
  void initState() {
    super.initState();
    _ctrl = FlutterEarthGlobeController(
      rotationSpeed: 0.04,
      zoom: 0.3,
      isBackgroundFollowingSphereRotation: false,
      isZoomEnabled: true,
      minZoom: -0.3,
      maxZoom: 2.5,
      // Reuse the verified daytime texture shipped with the Atlas.
      surface: const AssetImage('assets/globe/textures/earth_day.jpg'),
      // Night texture with visible city lights.
      nightSurface: const AssetImage('assets/globe/textures/earth_night.jpg'),
      // Star field background
      background: const AssetImage('assets/globe/textures/stars_bg.png'),
      // Day/night cycle — real-time sun position
      isDayNightCycleEnabled: true,
      dayNightMode: DayNightMode.textureSwap,
      useRealTimeSunPosition: true,
      dayNightBlendFactor: 0.25,
      // Atmospheric glow
      showAtmosphere: true,
      atmosphereColor: const Color(0xFF4A90D9),
      atmosphereBlur: 30.0,
      atmosphereThickness: 0.03,
      atmosphereOpacity: 0.25,
      // 3D surface lighting
      surfaceLightingEnabled: true,
      lightAngle: -45.0,
      lightIntensity: 0.65,
      ambientLight: 0.6,
      // Sphere shadow + gradient
      sphereStyle: const SphereStyle(
        showShadow: true,
        shadowColor: Color.fromARGB(150, 30, 100, 200),
        shadowBlurSigma: 30,
      ),
    );
  }

  void _syncMarkers(
    List<Country> countries,
    LocalizedContentService localizedContent,
    Locale locale,
  ) {
    if (_isZooming) return;
    // Remove old points
    for (final id in _addedPointIds.toList()) {
      _ctrl.removePoint(id);
    }
    _addedPointIds.clear();

    for (final c in countries) {
      final isV = c.status == 'visited';
      final isP = c.status == 'planned';
      final isW = c.status == 'wishlist';
      if (!isV && !isP && !isW) continue; // only marked countries

      final Color color;
      final double size;
      if (isV) {
        color = AppColorTokens.of(context).visited.withValues(alpha: 0.82);
        size = 6.8;
      } else if (isP) {
        color = AppColorTokens.of(context).planned.withValues(alpha: 0.78);
        size = 6.1;
      } else {
        color = AppColorTokens.of(context).wishlist.withValues(alpha: 0.8);
        size = 6.1;
      }

      _ctrl.addPoint(
        Point(
          id: c.id,
          coordinates: GlobeCoordinates(c.lat, c.lon),
          label: localizedContent.countryDisplayName(c, locale),
          isLabelVisible: false,
          style: PointStyle(color: color, size: size),
          onTap: () => _onCountryTap(c),
        ),
      );
      _addedPointIds.add(c.id);
    }
  }

  Future<void> _onCountryTap(Country country) async {
    if (_isZooming) return;
    setState(() => _isZooming = true);

    // The 420 ms globe focus transition is useful cover for the first native
    // MapLibre initialization. Keep Home startup clean and warm only after the
    // user has committed to opening a country map.
    unawaited(MapEnginePrewarmer.request(reason: 'atlas_country_selected'));

    final reduceMotion = AppMotion.reduceMotionOf(context);
    final focusDuration = reduceMotion ? Duration.zero : AppMotion.globeFocus;
    _ctrl.focusOnCoordinates(
      GlobeCoordinates(country.lat, country.lon),
      animate: !reduceMotion,
      duration: focusDuration,
    );

    if (focusDuration > Duration.zero) {
      await Future<void>.delayed(focusDuration);
    }
    if (!mounted) return;
    await context.push('/country/${country.id}/map');
    if (mounted) setState(() => _isZooming = false);
  }

  void _showPicker() {
    showAppModalBottomSheet(
      context: context,
      backgroundColor: AppColorTokens.of(context).surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder: (_) => const _CountryPickerSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);
    final localizedContent = ref.read(localizedContentServiceProvider);
    final countriesAsync = ref.watch(allCountriesProvider);
    return Scaffold(
      backgroundColor: AppColorTokens.of(context).appBackground,
      body: Stack(
        children: [
          countriesAsync.when(
            data: (countries) {
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => _syncMarkers(countries, localizedContent, locale),
              );
              return Center(
                child: FlutterEarthGlobe(
                  controller: _ctrl,
                  radius: MediaQuery.of(context).size.width * 0.42,
                ),
              );
            },
            loading: () => Center(
              child: CircularProgressIndicator(
                color: AppColorTokens.of(context).visited,
              ),
            ),
            error: (_, _) => Center(
              child: Text(
                context.l10n.commonSomethingWentWrong,
                style: TextStyle(color: AppColorTokens.of(context).error),
              ),
            ),
          ),
          // Top bar
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Text(
                    l10n.appTitle,
                    style: TextStyle(
                      color: AppColorTokens.of(context).textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: Icon(
                      Icons.search,
                      color: AppColorTokens.of(context).textSecondary,
                    ),
                    onPressed: () => context.push('/search'),
                  ),
                ],
              ),
            ),
          ),
          // Stats
          countriesAsync.when(
            data: (cs) {
              final v = cs.where((c) => c.status == 'visited').length;
              return Positioned(
                bottom: 100,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColorTokens.of(
                        context,
                      ).surface.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColorTokens.of(context).outlineStrong,
                        width: 0.5,
                      ),
                    ),
                    child: Text(
                      l10n.statsCoverageSummary(v, cs.length),
                      style: TextStyle(
                        color: AppColorTokens.of(context).visited,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
          // Bottom actions
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    AppColorTokens.of(context).appBackground,
                    AppColorTokens.of(
                      context,
                    ).appBackground.withValues(alpha: 0.8),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _Btn(
                      icon: Icons.favorite,
                      label: l10n.globeMarkVisited,
                      color: AppColorTokens.of(context).visited,
                      onTap: _showPicker,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Btn(
                      icon: Icons.camera_alt,
                      label: l10n.poiAddMemory,
                      color: AppColorTokens.of(context).planned,
                      onTap: () => context.push('/search'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Btn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _Btn({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColorTokens.of(context).surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColorTokens.of(context).outlineStrong,
              width: 0.5,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CountryPickerSheet extends ConsumerStatefulWidget {
  const _CountryPickerSheet();
  @override
  ConsumerState<_CountryPickerSheet> createState() =>
      _CountryPickerSheetState();
}

class _CountryPickerSheetState extends ConsumerState<_CountryPickerSheet> {
  String _s = '';
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);
    final localizedContent = ref.read(localizedContentServiceProvider);
    final ca = ref.watch(allCountriesProvider);
    final manualCountryVisitsAsync = ref.watch(manualCountryVisitIso2sProvider);
    final manualCountryVisits =
        manualCountryVisitsAsync.value ?? const <String>{};
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.9,
      minChildSize: 0.5,
      expand: false,
      builder: (ctx, sc) {
        return Column(
          children: [
            const SizedBox(height: 4),
            Text(
              l10n.globeMarkCountryVisited,
              style: TextStyle(
                color: AppColorTokens.of(context).textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                onChanged: (v) => setState(() => _s = v),
                style: TextStyle(color: AppColorTokens.of(context).textPrimary),
                decoration: InputDecoration(
                  hintText: l10n.globeSearchCountryHint,
                  prefixIcon: Icon(
                    Icons.search,
                    color: AppColorTokens.of(context).textMuted,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ca.when(
                data: (cs) {
                  final f = _s.isEmpty
                      ? cs
                      : cs
                            .where(
                              (c) => localizedContent
                                  .countryDisplayName(c, locale)
                                  .toLowerCase()
                                  .contains(_s.toLowerCase()),
                            )
                            .toList();
                  return ListView.builder(
                    controller: sc,
                    itemCount: f.length,
                    itemBuilder: (_, i) {
                      final c = f[i];
                      final isManualVisit = manualCountryVisits.contains(c.id);
                      return ListTile(
                        leading: Icon(
                          isManualVisit
                              ? Icons.check_circle
                              : Icons.circle_outlined,
                          color: isManualVisit
                              ? AppColorTokens.of(context).visited
                              : AppColorTokens.of(context).textMuted,
                        ),
                        title: Text(
                          localizedContent.countryDisplayName(c, locale),
                          style: TextStyle(
                            color: isManualVisit
                                ? AppColorTokens.of(context).visited
                                : AppColorTokens.of(context).textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          c.id,
                          style: TextStyle(
                            color: AppColorTokens.of(context).textMuted,
                            fontSize: 12,
                          ),
                        ),
                        onTap: !manualCountryVisitsAsync.hasValue
                            ? null
                            : () async {
                                final l10n = context.l10n;
                                final repository = await ref.read(
                                  geoEntityRepositoryProvider.future,
                                );
                                final geoCountry = await repository
                                    .immutableCountry(c.id);
                                if (geoCountry == null) return;
                                final service = ref.read(
                                  statusPropagationProvider,
                                );
                                final wasManual = await service
                                    .hasManualCountryVisit(geoCountry.stableId);
                                final result = await service
                                    .setManualCountryVisited(
                                      countryStableId: geoCountry.stableId,
                                      countryIso2: geoCountry.iso2,
                                      visited: !wasManual,
                                    );
                                if (ctx.mounted) Navigator.pop(ctx);
                                if (!context.mounted) return;
                                final message = result.localizedMessage(l10n);
                                if (message != null) {
                                  AppFeedback.showStatus(
                                    context,
                                    kind: result.blocked
                                        ? AppFeedbackKind.blocked
                                        : AppFeedbackKind.visited,
                                    title: message,
                                  );
                                }
                              },
                      );
                    },
                  );
                },
                loading: () => Center(
                  child: CircularProgressIndicator(
                    color: AppColorTokens.of(context).visited,
                  ),
                ),
                error: (_, _) =>
                    Center(child: Text(context.l10n.commonSomethingWentWrong)),
              ),
            ),
          ],
        );
      },
    );
  }
}
