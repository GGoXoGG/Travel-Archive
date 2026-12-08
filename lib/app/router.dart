import 'design/app_display_regions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'design/app_motion.dart';
import 'navigation/app_route_contract.dart';
import 'navigation/app_destination_registry.dart';
import 'bottom_nav_shell.dart';
import '../core/performance/performance_navigator_observer.dart';
import '../core/widgets/motion_widgets.dart';
import '../core/utils/city_map_handoff.dart';
import '../features/globe/presentation/explore_screen.dart';
import '../features/country/presentation/country_screen.dart';
import '../features/country/presentation/country_map_screen.dart';
import '../features/travel_place/presentation/travel_place_screen.dart';
import '../features/travel_place/presentation/travel_place_map_screen.dart';
import '../features/geographic_info/presentation/geographic_information_screen.dart';
import '../features/poi/presentation/poi_screen.dart';
import '../features/poi/presentation/add_poi_screen.dart';
import '../features/memory/presentation/add_memory_screen.dart';
import '../features/memories/presentation/memories_screen.dart';
import '../features/memory/presentation/memory_detail_screen.dart';
import '../features/memory/presentation/quick_memory_hub_screen.dart';
import '../features/search/presentation/search_screen.dart';
import '../features/stats/presentation/destinations_screen.dart';
import '../features/stats/presentation/countries_screen.dart';
import '../features/stats/presentation/places_screen.dart';
import '../features/stats/presentation/stats_screen.dart';
import '../features/debug/presentation/debug_screen.dart';
import '../features/nearby/presentation/nearby_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/settings/presentation/about_screen.dart';
import '../features/settings/presentation/trash_screen.dart';
import '../features/offline_maps/presentation/downloaded_maps_screen.dart';
// Home and memory routes
import '../features/home/presentation/home_screen.dart';
import '../features/home/presentation/on_this_day_screen.dart';
import '../features/home/presentation/memory_feed_screen.dart';
import '../features/home/presentation/quick_add_memory_screen.dart';
import '../core/services/memory_creation_service.dart';
import '../features/home/presentation/backup_screen.dart';
import '../features/trips/presentation/trip_detail_screen.dart';
import '../features/trips/presentation/trips_screen.dart';
// Import routes
import '../features/import/presentation/import_memories_screen.dart';
// Onboarding
import '../features/onboarding/presentation/onboarding_screen.dart';
// Share Map
import '../features/share_map/presentation/share_map_screen.dart';
import '../features/gallery/presentation/gallery_screen.dart';
import '../features/gallery/presentation/gallery_viewer_contract.dart';
import '../features/gallery/presentation/gallery_viewer_screen.dart';
import '../features/travel_book_v2/presentation/travel_book_editor_screen.dart';
import '../features/travel_book_v2/presentation/travel_books_library_screen.dart';
import '../features/travel_book_v2/presentation/travel_book_studio_wizard.dart';
import '../features/travel_book_v2/presentation/travel_book_source_picker_screen.dart';
import '../features/travel_book_v2/domain/travel_book_source_spec.dart';

enum AppRouteMotion {
  topLevel(Duration.zero, Duration.zero),
  standard(AppMotion.standard, AppMotion.standard),
  emphasized(AppMotion.emphasized, AppMotion.standard),
  sharedElement(AppMotion.sharedElement, AppMotion.spatialBackCommit),
  media(AppMotion.photoHero, AppMotion.spatialBackCommit),
  form(AppMotion.emphasized, AppMotion.standard),
  spatial(AppMotion.sharedElement, AppMotion.spatialBackCommit);

  final Duration transitionDuration;
  final Duration reverseTransitionDuration;

  const AppRouteMotion(this.transitionDuration, this.reverseTransitionDuration);

  bool get usesSpatialBackCancellation => switch (this) {
    AppRouteMotion.sharedElement ||
    AppRouteMotion.media ||
    AppRouteMotion.spatial => true,
    _ => false,
  };
}

DateTime? _parseOnThisDayDate(String? raw) {
  if (raw == null || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(raw)) {
    return null;
  }
  final parsed = DateTime.tryParse(raw);
  return parsed != null && parsed.year == int.tryParse(raw.substring(0, 4))
      ? parsed
      : null;
}

class AppTransitionPage<T> extends Page<T> {
  final Widget child;
  final AppRouteMotion motion;
  final bool maintainState;
  final bool fullscreenDialog;
  final bool allowSnapshotting;
  final bool translucent;

  const AppTransitionPage({
    required this.child,
    required this.motion,
    this.maintainState = true,
    this.fullscreenDialog = false,
    this.allowSnapshotting = true,
    this.translucent = false,
    super.key,
    super.canPop,
    super.onPopInvoked,
    super.name,
    super.arguments,
    super.restorationId,
  });

  @override
  Route<T> createRoute(BuildContext context) {
    return AppMaterialPageRoute<T>(page: this);
  }
}

class AppMaterialPageRoute<T> extends PageRoute<T>
    with MaterialRouteTransitionMixin<T> {
  AppMaterialPageRoute({required AppTransitionPage<T> page})
    : super(
        settings: page,
        fullscreenDialog: page.fullscreenDialog,
        allowSnapshotting: page.allowSnapshotting,
      );

  AppTransitionPage<T> get page => settings as AppTransitionPage<T>;

  @override
  Duration get transitionDuration =>
      _effectiveDuration(page.motion.transitionDuration);

  @override
  Duration get reverseTransitionDuration =>
      _effectiveDuration(page.motion.reverseTransitionDuration);

  Duration _effectiveDuration(Duration normal) {
    if (normal == Duration.zero) return Duration.zero;
    final navigatorContext = navigator?.context;
    if (navigatorContext != null &&
        AppMotion.reduceMotionOf(navigatorContext)) {
      return AppMotion.schemeOf(
        navigatorContext,
      ).resolve(kind: AppMotionKind.effects).duration;
    }
    return normal;
  }

  // Android predictive back calls this hook. Cupertino edge-pop keeps its own
  // native settle path because non-spatial routes delegate straight to Flutter.
  @override
  void handleCancelBackGesture() {
    if (!page.motion.usesSpatialBackCancellation) {
      super.handleCancelBackGesture();
      return;
    }

    final animationController = controller;
    if (!isCurrent ||
        animationController == null ||
        animationController.isCompleted) {
      super.handleCancelBackGesture();
      return;
    }

    final range =
        animationController.upperBound - animationController.lowerBound;
    final remainingFraction = range == 0
        ? 0.0
        : ((animationController.upperBound - animationController.value) / range)
              .clamp(0.0, 1.0);
    final cancelDuration =
        _effectiveDuration(AppMotion.spatialBackCancel) * remainingFraction;

    if (cancelDuration == Duration.zero) {
      animationController.value = animationController.upperBound;
      navigator?.didStopUserGesture();
      return;
    }

    late final AnimationStatusListener stopGestureWhenSettled;
    stopGestureWhenSettled = (status) {
      if (status != AnimationStatus.completed &&
          status != AnimationStatus.dismissed) {
        return;
      }
      animationController.removeStatusListener(stopGestureWhenSettled);
      navigator?.didStopUserGesture();
    };
    animationController.addStatusListener(stopGestureWhenSettled);
    animationController.animateTo(
      animationController.upperBound,
      duration: cancelDuration,
      curve: AppMotion.gestureCancelCurve,
    );
  }

  @override
  Widget buildContent(BuildContext context) {
    return HeroMode(
      enabled: !AppMotion.reduceMotionOf(context),
      child: MotionEntranceScope(child: page.child),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final platform = Theme.of(context).platform;
    // A shared cover owns the spatial movement, while the two route scenes
    // still need a coordinated visibility transition. Keeping the destination
    // transparent at the beginning lets the source scene remain perceptually
    // continuous behind the Hero overlay; it also makes reverse and predictive
    // back the true inverse instead of revealing a black opaque route.
    if (page.motion == AppRouteMotion.sharedElement) {
      if (AppMotion.reduceMotionOf(context)) {
        return FadeTransition(opacity: animation, child: child);
      }
      return _AppSharedSceneRouteTransition(animation: animation, child: child);
    }
    final keepNativeTransition =
        platform == TargetPlatform.iOS ||
        platform == TargetPlatform.macOS ||
        page.motion == AppRouteMotion.media ||
        page.motion == AppRouteMotion.spatial;
    if (AppMotion.reduceMotionOf(context)) {
      if (page.motion == AppRouteMotion.topLevel) return child;
      return FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: AppMotion.opacityCurve,
          reverseCurve: AppMotion.opacityCurve,
        ),
        child: child,
      );
    }
    if (keepNativeTransition) {
      return super.buildTransitions(
        context,
        animation,
        secondaryAnimation,
        child,
      );
    }

    return switch (page.motion) {
      AppRouteMotion.topLevel => child,
      AppRouteMotion.standard => _AppClassifiedRouteTransition(
        animation: animation,
        beginScale: 0.99,
        child: child,
      ),
      AppRouteMotion.emphasized => _AppClassifiedRouteTransition(
        animation: animation,
        beginScale: 0.985,
        beginOffset: const Offset(0, 0.018),
        child: child,
      ),
      AppRouteMotion.form => _AppClassifiedRouteTransition(
        animation: animation,
        beginScale: 0.995,
        beginOffset: const Offset(0, 0.035),
        child: child,
      ),
      _ => child,
    };
  }

  @override
  bool get maintainState => page.maintainState;

  @override
  bool get opaque => !page.translucent;

  @override
  String get debugLabel => '${super.debugLabel}(${page.name})';
}

class _AppSharedSceneRouteTransition extends StatelessWidget {
  final Animation<double> animation;
  final Widget child;

  const _AppSharedSceneRouteTransition({
    required this.animation,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final opacity = CurvedAnimation(
      parent: animation,
      curve: const Interval(0.08, 0.68, curve: AppMotion.opacityCurve),
      reverseCurve: const Interval(0.22, 1, curve: AppMotion.opacityCurve),
    );
    return FadeTransition(opacity: opacity, child: child);
  }
}

class _AppClassifiedRouteTransition extends StatelessWidget {
  final Animation<double> animation;
  final double beginScale;
  final Offset beginOffset;
  final Widget child;

  const _AppClassifiedRouteTransition({
    required this.animation,
    required this.beginScale,
    this.beginOffset = Offset.zero,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: AppMotion.standardEnterCurve,
      reverseCurve: AppMotion.standardExitCurve,
    );
    final faded = FadeTransition(opacity: curved, child: child);
    final scaled = beginScale == 1
        ? faded
        : ScaleTransition(
            scale: Tween<double>(begin: beginScale, end: 1).animate(curved),
            child: faded,
          );
    if (beginOffset == Offset.zero) return scaled;
    return SlideTransition(
      position: Tween<Offset>(
        begin: beginOffset,
        end: Offset.zero,
      ).animate(curved),
      child: scaled,
    );
  }
}

Page<dynamic> _appPage(
  GoRouterState state,
  Widget child, {
  required AppRouteMotion motion,
  bool fullscreenDialog = false,
  bool allowSnapshotting = true,
  bool translucent = false,
  AppRouteContract contract = const AppRouteContract.pushed(),
}) {
  final registryFallback = AppDestinationRegistry.canonicalFallbackFor(
    state.uri.path,
  );
  final resolvedContract =
      contract.kind == AppRouteKind.pushedPage &&
          contract.fallbackLocation == null
      ? AppRouteContract.pushed(fallbackLocation: registryFallback)
      : contract.kind == AppRouteKind.fullscreenModal &&
            contract.fallbackLocation == null
      ? AppRouteContract.fullscreenModal(fallbackLocation: registryFallback)
      : contract;
  return AppTransitionPage<dynamic>(
    key: state.pageKey,
    name: state.uri.toString(),
    arguments: state.extra,
    restorationId: state.pageKey.value,
    motion: motion,
    fullscreenDialog: fullscreenDialog,
    allowSnapshotting: allowSnapshotting,
    translucent: translucent,
    child: AppRouteContractScope(
      contract: resolvedContract,
      child:
          child is BottomNavShell ||
              child is HomeScreen ||
              child is NearbyScreen
          ? child
          : AppContinuousRegion(child: child),
    ),
  );
}

final routerProvider = GoRouter(
  initialLocation: '/home',
  restorationScopeId: 'memory_map_router',
  observers: <NavigatorObserver>[PerformanceNavigatorObserver()],
  routes: [
    // First-launch onboarding
    GoRoute(
      path: '/onboarding',
      pageBuilder: (context, state) => _appPage(
        state,
        OnboardingScreen(replay: state.uri.queryParameters['replay'] == '1'),
        motion: AppRouteMotion.topLevel,
        contract: const AppRouteContract.standalone(),
      ),
    ),

    // Bottom navigation with tabs
    StatefulShellRoute(
      restorationScopeId: 'memory_map_shell',
      navigatorContainerBuilder: appShellNavigatorContainerBuilder,
      pageBuilder: (context, state, navigationShell) => _appPage(
        state,
        BottomNavShell(navigationShell: navigationShell),
        motion: AppRouteMotion.topLevel,
        allowSnapshotting: false,
        contract: const AppRouteContract.rootTab(),
      ),
      branches: [
        // Home and its memory routes
        StatefulShellBranch(
          restorationScopeId: 'memory_map_home_branch',
          observers: <NavigatorObserver>[PerformanceNavigatorObserver()],
          routes: [
            GoRoute(
              path: '/home',
              pageBuilder: (context, state) => _appPage(
                state,
                const HomeScreen(),
                motion: AppRouteMotion.topLevel,
                contract: const AppRouteContract.rootTab(),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          restorationScopeId: 'memory_map_globe_branch',
          observers: <NavigatorObserver>[PerformanceNavigatorObserver()],
          routes: [
            GoRoute(
              path: '/globe',
              pageBuilder: (context, state) => _appPage(
                state,
                const ExploreScreen(),
                motion: AppRouteMotion.topLevel,
                contract: const AppRouteContract.rootTab(),
                allowSnapshotting: false,
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          restorationScopeId: 'memory_map_memories_branch',
          observers: <NavigatorObserver>[PerformanceNavigatorObserver()],
          routes: [
            GoRoute(
              path: '/memories',
              pageBuilder: (context, state) => _appPage(
                state,
                const MemoriesScreen(),
                motion: AppRouteMotion.topLevel,
                contract: const AppRouteContract.rootTab(),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          restorationScopeId: 'memory_map_nearby_branch',
          observers: <NavigatorObserver>[PerformanceNavigatorObserver()],
          routes: [
            GoRoute(
              path: '/nearby',
              pageBuilder: (context, state) => _appPage(
                state,
                const NearbyScreen(),
                motion: AppRouteMotion.topLevel,
                contract: const AppRouteContract.rootTab(),
                allowSnapshotting: false,
              ),
            ),
          ],
        ),
      ],
    ),

    GoRoute(
      path: '/stats',
      pageBuilder: (context, state) =>
          _appPage(state, const StatsScreen(), motion: AppRouteMotion.standard),
    ),

    GoRoute(
      path: '/search',
      pageBuilder: (context, state) => _appPage(
        state,
        SearchScreen(
          selectPoi: state.uri.queryParameters['selectPoi'] == '1',
          createMemory: state.uri.queryParameters['createMemory'] == '1',
        ),
        motion: AppRouteMotion.standard,
      ),
    ),

    // Country map view
    GoRoute(
      path: '/country/:id/map',
      pageBuilder: (context, state) => _appPage(
        state,
        CountryMapScreen(
          countryId: state.pathParameters['id']!,
          openedFromList: state.uri.queryParameters['from'] == 'list',
          returnCountryId: state.uri.queryParameters['returnTo'],
        ),
        motion: AppRouteMotion.spatial,
        allowSnapshotting: false,
        translucent: state.extra is CityMapHandoff,
      ),
    ),

    // Country list view
    GoRoute(
      path: '/country/:id/info',
      pageBuilder: (context, state) => _appPage(
        state,
        GeographicInformationScreen.country(
          countryId: state.pathParameters['id']!,
        ),
        motion: AppRouteMotion.emphasized,
      ),
    ),

    GoRoute(
      path: '/country/:id',
      pageBuilder: (context, state) => _appPage(
        state,
        CountryScreen(
          countryId: state.pathParameters['id']!,
          openedFromMap: state.uri.queryParameters['from'] == 'map',
        ),
        motion: AppRouteMotion.spatial,
      ),
    ),

    // Destination map view
    GoRoute(
      path: '/country/:id/destination/:destinationId/map',
      pageBuilder: (context, state) {
        final handoff = state.extra is CityMapHandoff
            ? state.extra as CityMapHandoff
            : null;
        return _appPage(
          state,
          TravelPlaceMapScreen(
            countryId: state.pathParameters['id']!,
            placeId: Uri.decodeComponent(
              state.pathParameters['destinationId']!,
            ),
            initialPoiId: state.uri.queryParameters['poiId'],
            openedFromList: state.uri.queryParameters['from'] == 'list',
            handoff: handoff,
          ),
          // A handoff is a scene switch over the mounted Country platform
          // view. An opaque route hides that view and exposes a blank City
          // scaffold while the native map is still running below it.
          motion: handoff == null
              ? AppRouteMotion.spatial
              : AppRouteMotion.topLevel,
          allowSnapshotting: handoff == null,
          translucent: handoff != null,
        );
      },
    ),

    // Destination guide
    GoRoute(
      path: '/country/:id/destination/:destinationId/info',
      pageBuilder: (context, state) => _appPage(
        state,
        GeographicInformationScreen.destination(
          countryId: state.pathParameters['id']!,
          destinationId: Uri.decodeComponent(
            state.pathParameters['destinationId']!,
          ),
        ),
        motion: AppRouteMotion.emphasized,
      ),
    ),

    GoRoute(
      path: '/country/:id/destination/:destinationId',
      pageBuilder: (context, state) => _appPage(
        state,
        DestinationScreen(
          countryId: state.pathParameters['id']!,
          destinationId: Uri.decodeComponent(
            state.pathParameters['destinationId']!,
          ),
          openedFromMap: state.uri.queryParameters['from'] == 'map',
        ),
        motion: AppRouteMotion.spatial,
      ),
    ),

    // POI detail
    GoRoute(
      path: '/poi/:id',
      pageBuilder: (context, state) => _appPage(
        state,
        PoiScreen(
          poiId: Uri.decodeComponent(state.pathParameters['id']!),
          preview: state.extra is PoiDetailRouteArgs
              ? state.extra as PoiDetailRouteArgs
              : null,
        ),
        motion: AppRouteMotion.spatial,
      ),
    ),

    GoRoute(
      path: '/memory/:id',
      pageBuilder: (context, state) {
        final preview = state.extra is MemoryDetailRouteArgs
            ? state.extra as MemoryDetailRouteArgs
            : null;
        final coverPath = preview?.coverPath?.trim();
        final hasHeroHandoff = coverPath != null && coverPath.isNotEmpty;
        return _appPage(
          state,
          MemoryDetailScreen(
            memoryId: Uri.decodeComponent(state.pathParameters['id']!),
            heroOrigin: state.uri.queryParameters['origin'] ?? 'direct',
            preview: preview,
          ),
          motion: hasHeroHandoff
              ? AppRouteMotion.sharedElement
              : AppRouteMotion.standard,
          // A live Hero must not hand off to a rasterized route snapshot while
          // its destination image/provider is settling.
          allowSnapshotting: !hasHeroHandoff,
        );
      },
    ),

    GoRoute(
      path: '/memory/:id/edit',
      pageBuilder: (context, state) => _appPage(
        state,
        AddMemoryScreen.edit(
          memoryId: Uri.decodeComponent(state.pathParameters['id']!),
        ),
        motion: AppRouteMotion.form,
        contract: const AppRouteContract.fullscreenModal(),
      ),
    ),

    // Add memory
    GoRoute(
      path: '/poi/:poiId/memory/new',
      pageBuilder: (context, state) => _appPage(
        state,
        AddMemoryScreen(
          poiId: Uri.decodeComponent(state.pathParameters['poiId']!),
          args: state.extra is AddMemoryScreenArgs
              ? state.extra as AddMemoryScreenArgs
              : null,
        ),
        motion: AppRouteMotion.form,
        contract: const AppRouteContract.fullscreenModal(),
      ),
    ),

    // Quick add memory
    GoRoute(
      path: '/poi/:poiId/memory/quick',
      pageBuilder: (context, state) {
        final extra = state.extra as Map<String, String?>?;
        return _appPage(
          state,
          QuickAddMemoryScreen(
            poiId: Uri.decodeComponent(state.pathParameters['poiId']!),
            poiName: extra?['poiName'],
            placeName: extra?['placeName'],
          ),
          motion: AppRouteMotion.form,
          contract: const AppRouteContract.fullscreenModal(),
        );
      },
    ),

    GoRoute(
      path: '/destination/:destinationId/memory/quick',
      pageBuilder: (context, state) {
        final geoContext = state.extra is MemoryGeoContext
            ? state.extra as MemoryGeoContext
            : null;
        return _appPage(
          state,
          QuickAddMemoryScreen(
            geoContext: geoContext,
            placeName: geoContext?.snapshotName,
          ),
          motion: AppRouteMotion.form,
          contract: const AppRouteContract.fullscreenModal(),
        );
      },
    ),

    GoRoute(
      path: '/destination/:destinationId/memory/new',
      pageBuilder: (context, state) => _appPage(
        state,
        AddMemoryScreen(
          poiId: '',
          args: state.extra is AddMemoryScreenArgs
              ? state.extra as AddMemoryScreenArgs
              : null,
        ),
        motion: AppRouteMotion.form,
        contract: const AppRouteContract.fullscreenModal(),
      ),
    ),

    GoRoute(
      path: '/create-memory',
      pageBuilder: (context, state) => _appPage(
        state,
        const QuickMemoryHubScreen(),
        motion: AppRouteMotion.form,
        contract: const AppRouteContract.fullscreenModal(),
      ),
    ),

    // Backward-compatible alias for old notifications/session state. Public
    // product terminology uses /create-memory.
    GoRoute(
      path: '/quick-memory',
      redirect: (context, state) => '/create-memory',
    ),

    GoRoute(
      path: '/first-memory',
      pageBuilder: (context, state) => _appPage(
        state,
        AddMemoryScreen(
          poiId: '',
          args: state.extra is AddMemoryScreenArgs
              ? state.extra as AddMemoryScreenArgs
              : const AddMemoryScreenArgs(firstMemory: true),
        ),
        motion: AppRouteMotion.form,
        contract: const AppRouteContract.fullscreenModal(),
      ),
    ),

    // Add POI
    GoRoute(
      path: '/destination/:destinationId/poi/new',
      pageBuilder: (context, state) => _appPage(
        state,
        AddPoiScreen(
          destinationId: Uri.decodeComponent(
            state.pathParameters['destinationId']!,
          ),
          initialLat: double.tryParse(state.uri.queryParameters['lat'] ?? ''),
          initialLon: double.tryParse(state.uri.queryParameters['lon'] ?? ''),
        ),
        motion: AppRouteMotion.form,
        contract: const AppRouteContract.fullscreenModal(),
      ),
    ),
    if (kDebugMode)
      GoRoute(
        path: '/debug/db',
        pageBuilder: (context, state) => _appPage(
          state,
          const DebugScreen(),
          motion: AppRouteMotion.standard,
        ),
      ),

    GoRoute(
      path: '/settings',
      pageBuilder: (context, state) => _appPage(
        state,
        const SettingsScreen(),
        motion: AppRouteMotion.standard,
      ),
    ),

    GoRoute(
      path: '/about',
      pageBuilder: (context, state) =>
          _appPage(state, const AboutScreen(), motion: AppRouteMotion.standard),
    ),

    GoRoute(
      path: '/trash',
      pageBuilder: (context, state) =>
          _appPage(state, const TrashScreen(), motion: AppRouteMotion.standard),
    ),

    GoRoute(
      path: '/offline-maps',
      pageBuilder: (context, state) => _appPage(
        state,
        const DownloadedMapsScreen(),
        motion: AppRouteMotion.standard,
      ),
    ),

    // On This Day
    GoRoute(
      path: '/on-this-day',
      pageBuilder: (context, state) => _appPage(
        state,
        OnThisDayScreen(
          referenceDate: _parseOnThisDayDate(state.uri.queryParameters['date']),
        ),
        motion: AppRouteMotion.emphasized,
      ),
    ),

    // Memory timeline
    GoRoute(
      path: '/feed',
      pageBuilder: (context, state) {
        final start = _parseOnThisDayDate(state.uri.queryParameters['from']);
        final end = _parseOnThisDayDate(state.uri.queryParameters['to']);
        return _appPage(
          state,
          MemoryFeedScreen(
            startDate: start,
            endDateExclusive: end,
            periodLabel: state.uri.queryParameters['label'],
            categoryKey: state.uri.queryParameters['category'],
          ),
          motion: AppRouteMotion.standard,
        );
      },
    ),

    GoRoute(
      path: '/trips',
      pageBuilder: (context, state) => _appPage(
        state,
        TripsScreen(pickerMode: state.uri.queryParameters['pick'] == '1'),
        motion: AppRouteMotion.standard,
      ),
    ),

    GoRoute(
      path: '/trip/:tripId',
      pageBuilder: (context, state) => _appPage(
        state,
        TripDetailScreen(
          tripId: Uri.decodeComponent(state.pathParameters['tripId']!),
        ),
        motion: AppRouteMotion.sharedElement,
      ),
    ),

    GoRoute(
      path: '/trip/:tripId/book',
      pageBuilder: (context, state) => _appPage(
        state,
        TravelBookStudioWizardScreen(
          tripId: Uri.decodeComponent(state.pathParameters['tripId']!),
        ),
        motion: AppRouteMotion.form,
      ),
    ),

    GoRoute(
      path: '/travel-books',
      pageBuilder: (context, state) => _appPage(
        state,
        const TravelBooksLibraryScreen(),
        motion: AppRouteMotion.standard,
      ),
    ),

    GoRoute(
      path: '/travel-book/new',
      pageBuilder: (context, state) => _appPage(
        state,
        const TravelBookSourcePickerScreen(),
        motion: AppRouteMotion.form,
        contract: const AppRouteContract.fullscreenModal(
          fallbackLocation: '/travel-books',
        ),
      ),
    ),

    GoRoute(
      path: '/travel-book/new/configure',
      redirect: (context, state) =>
          state.extra is TravelBookSourceSpec ? null : '/travel-book/new',
      pageBuilder: (context, state) => _appPage(
        state,
        TravelBookStudioWizardScreen.fromSource(
          sourceSpec: state.extra! as TravelBookSourceSpec,
        ),
        motion: AppRouteMotion.form,
        contract: const AppRouteContract.fullscreenModal(
          fallbackLocation: '/travel-book/new',
        ),
      ),
    ),

    // Travel Book V2 project route
    GoRoute(
      path: '/travel-book/projects/:projectId',
      pageBuilder: (context, state) => _appPage(
        state,
        TravelBookEditorScreen(
          projectId: Uri.decodeComponent(state.pathParameters['projectId']!),
        ),
        motion: AppRouteMotion.media,
      ),
    ),

    GoRoute(
      path: '/gallery',
      pageBuilder: (context, state) => _appPage(
        state,
        GalleryScreen(
          countryId: state.uri.queryParameters['countryId'],
          placeId: state.uri.queryParameters['placeId'],
          poiId: state.uri.queryParameters['poiId'],
          tripId: state.uri.queryParameters['tripId'],
        ),
        motion: AppRouteMotion.standard,
      ),
    ),

    GoRoute(
      path: '/gallery/view',
      pageBuilder: (context, state) {
        final external = state.extra is PhotoViewerRouteArgs
            ? state.extra as PhotoViewerRouteArgs
            : null;
        return _appPage(
          state,
          GalleryViewerScreen(
            photoId: state.uri.queryParameters['photoId'] ?? '',
            scopedPhotoIds: (state.uri.queryParameters['photoIds'] ?? '')
                .split(',')
                .where((photoId) => photoId.trim().isNotEmpty)
                .toList(growable: false),
            externalPhotos: external?.photos ?? const <PhotoViewerItem>[],
            initialExternalIndex: external?.initialIndex ?? 0,
            coordinatesSourceRestore:
                state.uri.queryParameters['sourceRestore'] == 'gallery',
          ),
          motion: AppRouteMotion.media,
          contract: const AppRouteContract.fullscreenModal(),
        );
      },
    ),

    GoRoute(
      path: '/photos',
      redirect: (context, state) => Uri(
        path: '/gallery',
        queryParameters: state.uri.queryParameters.isEmpty
            ? null
            : state.uri.queryParameters,
      ).toString(),
    ),

    GoRoute(
      path: '/places',
      pageBuilder: (context, state) => _appPage(
        state,
        PlacesScreen(mode: state.uri.queryParameters['mode'] ?? 'visited'),
        motion: AppRouteMotion.standard,
      ),
    ),

    GoRoute(
      path: '/destinations',
      pageBuilder: (context, state) => _appPage(
        state,
        DestinationsScreen(mode: state.uri.queryParameters['mode'] ?? 'memory'),
        motion: AppRouteMotion.standard,
      ),
    ),

    GoRoute(
      path: '/countries',
      pageBuilder: (context, state) => _appPage(
        state,
        CountriesScreen(mode: state.uri.queryParameters['mode'] ?? 'memory'),
        motion: AppRouteMotion.standard,
      ),
    ),

    // Backup and restore
    GoRoute(
      path: '/backup',
      pageBuilder: (context, state) =>
          _appPage(state, const BackupScreen(), motion: AppRouteMotion.form),
    ),

    // Import memories
    GoRoute(
      path: '/import',
      pageBuilder: (context, state) => _appPage(
        state,
        const ImportMemoriesScreen(),
        motion: AppRouteMotion.form,
        contract: const AppRouteContract.fullscreenModal(),
      ),
    ),

    // Share Map
    GoRoute(
      path: '/share-map',
      pageBuilder: (context, state) => _appPage(
        state,
        const ShareMapScreen(),
        motion: AppRouteMotion.form,
        contract: const AppRouteContract.fullscreenModal(
          fallbackLocation: '/stats',
        ),
      ),
    ),
  ],
);

/// Router variant that starts at onboarding screen (first launch only).
/// Shares the same route definitions as the main router.
final onboardingRouterProvider = GoRouter(
  initialLocation: '/onboarding',
  restorationScopeId: 'memory_map_onboarding_router',
  observers: <NavigatorObserver>[PerformanceNavigatorObserver()],
  routes: routerProvider.configuration.routes,
);
