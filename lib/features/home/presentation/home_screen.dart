import '../../../app/design/app_display_regions.dart';
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/design/app_design.dart';
import '../../../app/shell_bottom_chrome_metrics.dart';
import '../../../app/navigation/navigation_transaction_coordinator.dart';
import '../../../app/providers/dashboard_providers.dart';
import '../../../app/providers/database_providers.dart';
import '../../../app/providers/geographic_providers.dart';
import '../../../app/providers/entity_providers.dart';
import '../../../app/providers/operations_providers.dart';
import '../../../app/providers/settings_providers.dart';
import '../../../app/providers/travel_book_providers.dart';
import '../../../core/services/on_this_day_service.dart';
import '../../../core/services/memory_feed_service.dart';
import '../../../core/services/session_service.dart';
import '../../../core/services/memory_creation_service.dart';
import '../../../core/services/stats_service.dart';
import '../../../core/database/app_database.dart';
import '../../../core/performance/performance_diagnostics.dart';
import '../../../core/performance/startup_performance_probe.dart';
import '../../../core/utils/locale_formatters.dart';
import '../../../core/widgets/memory_hero.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../memory/application/create_memory_entry_flow.dart';
import '../../memory/presentation/add_memory_screen.dart';
import '../../memory/presentation/create_memory_sheet.dart';
import '../../memory/presentation/memory_detail_screen.dart';
import '../../../l10n/app_localizations.dart';
import '../application/home_dashboard_refresh_coordinator.dart';
import '../application/home_travel_book_preview_selector.dart';
import '../domain/home_cards.dart';
import 'home_editorial_widgets.dart';

const Object _homeDashboardUnset = Object();

class HomeDashboardData {
  final int totalMemories;
  final int memoriesThisMonth;
  final int totalTrips;
  final int visitedCountries;
  final int plannedCountries;
  final int wishlistCountries;
  final int visitedDestinations;
  final String? mostVisitedCountryId;
  final String? mostVisitedCountry;
  final DateTime? mostActiveMonthDate;
  final int activeDays;
  final String? topContinent;
  final List<OnThisDayMemory> onThisDayMemories;
  final List<FeedMemory> recentMemories;
  final List<Country> wishlistItems;
  final AppSession? session;
  final bool hasDraft;
  final int nearbyCount;
  final bool hasLocationPermission;
  final bool locDeniedForever;

  const HomeDashboardData({
    required this.totalMemories,
    required this.memoriesThisMonth,
    required this.totalTrips,
    required this.visitedCountries,
    required this.plannedCountries,
    required this.wishlistCountries,
    required this.visitedDestinations,
    required this.mostVisitedCountryId,
    required this.mostVisitedCountry,
    required this.mostActiveMonthDate,
    required this.activeDays,
    required this.topContinent,
    required this.onThisDayMemories,
    required this.recentMemories,
    required this.wishlistItems,
    required this.session,
    required this.hasDraft,
    this.nearbyCount = 0,
    this.hasLocationPermission = false,
    this.locDeniedForever = false,
  });

  bool get hasNoData =>
      totalMemories == 0 &&
      totalTrips == 0 &&
      visitedCountries == 0 &&
      plannedCountries == 0 &&
      wishlistCountries == 0 &&
      recentMemories.isEmpty &&
      onThisDayMemories.isEmpty &&
      !hasDraft &&
      session == null;

  HomeDashboardData copyWith({
    int? totalMemories,
    int? memoriesThisMonth,
    int? totalTrips,
    int? visitedCountries,
    int? plannedCountries,
    int? wishlistCountries,
    int? visitedDestinations,
    String? mostVisitedCountryId,
    String? mostVisitedCountry,
    DateTime? mostActiveMonthDate,
    int? activeDays,
    String? topContinent,
    List<OnThisDayMemory>? onThisDayMemories,
    List<FeedMemory>? recentMemories,
    List<Country>? wishlistItems,
    Object? session = _homeDashboardUnset,
    bool? hasDraft,
    int? nearbyCount,
    bool? hasLocationPermission,
    bool? locDeniedForever,
  }) {
    return HomeDashboardData(
      totalMemories: totalMemories ?? this.totalMemories,
      memoriesThisMonth: memoriesThisMonth ?? this.memoriesThisMonth,
      totalTrips: totalTrips ?? this.totalTrips,
      visitedCountries: visitedCountries ?? this.visitedCountries,
      plannedCountries: plannedCountries ?? this.plannedCountries,
      wishlistCountries: wishlistCountries ?? this.wishlistCountries,
      visitedDestinations: visitedDestinations ?? this.visitedDestinations,
      mostVisitedCountryId: mostVisitedCountryId ?? this.mostVisitedCountryId,
      mostVisitedCountry: mostVisitedCountry ?? this.mostVisitedCountry,
      mostActiveMonthDate: mostActiveMonthDate ?? this.mostActiveMonthDate,
      activeDays: activeDays ?? this.activeDays,
      topContinent: topContinent ?? this.topContinent,
      onThisDayMemories: onThisDayMemories ?? this.onThisDayMemories,
      recentMemories: recentMemories ?? this.recentMemories,
      wishlistItems: wishlistItems ?? this.wishlistItems,
      session: identical(session, _homeDashboardUnset)
          ? this.session
          : session as AppSession?,
      hasDraft: hasDraft ?? this.hasDraft,
      nearbyCount: nearbyCount ?? this.nearbyCount,
      hasLocationPermission:
          hasLocationPermission ?? this.hasLocationPermission,
      locDeniedForever: locDeniedForever ?? this.locDeniedForever,
    );
  }
}

String? _continentFromId(String? countryId) {
  final iso = countryId?.trim().toUpperCase();
  if (iso == null || iso.isEmpty) return null;

  const europe = {
    'AL',
    'AD',
    'AT',
    'BA',
    'BE',
    'BG',
    'BY',
    'CH',
    'CY',
    'CZ',
    'DE',
    'DK',
    'EE',
    'ES',
    'FI',
    'FR',
    'GB',
    'GR',
    'HR',
    'HU',
    'IE',
    'IS',
    'IT',
    'LI',
    'LT',
    'LU',
    'LV',
    'MC',
    'MD',
    'ME',
    'MK',
    'MT',
    'NL',
    'NO',
    'PL',
    'PT',
    'RO',
    'RS',
    'RU',
    'SE',
    'SI',
    'SK',
    'SM',
    'UA',
    'VA',
    'XK',
  };
  const asia = {
    'AE',
    'AF',
    'AM',
    'AZ',
    'BD',
    'BH',
    'BN',
    'BT',
    'CN',
    'GE',
    'HK',
    'ID',
    'IL',
    'IN',
    'IQ',
    'IR',
    'JO',
    'JP',
    'KG',
    'KH',
    'KP',
    'KR',
    'KW',
    'KZ',
    'LA',
    'LB',
    'LK',
    'MM',
    'MN',
    'MO',
    'MV',
    'MY',
    'NP',
    'OM',
    'PH',
    'PK',
    'PS',
    'QA',
    'SA',
    'SG',
    'SY',
    'TH',
    'TJ',
    'TL',
    'TM',
    'TR',
    'TW',
    'UZ',
    'VN',
    'YE',
  };
  const africa = {
    'AO',
    'BF',
    'BI',
    'BJ',
    'BW',
    'CD',
    'CF',
    'CG',
    'CI',
    'CM',
    'CV',
    'DJ',
    'DZ',
    'EG',
    'EH',
    'ER',
    'ET',
    'GA',
    'GH',
    'GM',
    'GN',
    'GQ',
    'GW',
    'KE',
    'KM',
    'LR',
    'LS',
    'LY',
    'MA',
    'MG',
    'ML',
    'MR',
    'MU',
    'MW',
    'MZ',
    'NA',
    'NE',
    'NG',
    'RW',
    'SC',
    'SD',
    'SL',
    'SN',
    'SO',
    'SS',
    'ST',
    'SZ',
    'TD',
    'TG',
    'TN',
    'TZ',
    'UG',
    'ZA',
    'ZM',
    'ZW',
  };
  const northAmerica = {
    'AG',
    'BB',
    'BS',
    'BZ',
    'CA',
    'CR',
    'CU',
    'DM',
    'DO',
    'GD',
    'GT',
    'HN',
    'HT',
    'JM',
    'KN',
    'LC',
    'MX',
    'NI',
    'PA',
    'SV',
    'TT',
    'US',
    'VC',
  };
  const southAmerica = {
    'AR',
    'BO',
    'BR',
    'CL',
    'CO',
    'EC',
    'GY',
    'PE',
    'PY',
    'SR',
    'UY',
    'VE',
  };
  const oceania = {
    'AU',
    'FJ',
    'FM',
    'KI',
    'MH',
    'NR',
    'NZ',
    'PG',
    'PW',
    'SB',
    'TO',
    'TV',
    'VU',
    'WS',
  };

  if (europe.contains(iso)) return 'europe';
  if (asia.contains(iso)) return 'asia';
  if (africa.contains(iso)) return 'africa';
  if (northAmerica.contains(iso)) return 'north_america';
  if (southAmerica.contains(iso)) return 'south_america';
  if (oceania.contains(iso)) return 'oceania';
  return null;
}

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, this.initialSmartCardRotationSeed});

  @visibleForTesting
  final int? initialSmartCardRotationSeed;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  HomeDashboardData? _data;
  bool _loading = true;
  bool _loadFailed = false;
  String? _languageCode;
  ProviderSubscription<String>? _tabSubscription;
  ProviderSubscription<int>? _dashboardRefreshSubscription;
  ProviderSubscription<AsyncValue<int>>? _geoRevisionSubscription;
  StreamSubscription<void>? _dbSubscription;
  bool _isHomeTabActive = false;
  bool _dashboardDirtyWhileInactive = false;
  bool _firstUsefulHomeReportScheduled = false;
  bool _firstUsefulHomeReported = false;
  int _dashboardRequestRevision = 0;
  int _travelBookRefreshSeed = DateTime.now().microsecondsSinceEpoch;
  late int _smartCardRotationSeed;
  final HomeDashboardRefreshCoordinator _dashboardRefreshCoordinator =
      HomeDashboardRefreshCoordinator();
  static const CreateMemoryEntryFlow _createMemoryEntryFlow =
      CreateMemoryEntryFlow();

  final HomeContinueCardHydrationGate _continueCardHydrationGate =
      HomeContinueCardHydrationGate();

  @override
  void initState() {
    super.initState();
    _smartCardRotationSeed =
        widget.initialSmartCardRotationSeed ?? math.Random().nextInt(1 << 30);
    WidgetsBinding.instance.addObserver(this);
    _isHomeTabActive = ref.read(currentTabProvider) == 'home';
    _tabSubscription = ref.listenManual<String>(currentTabProvider, (
      previous,
      next,
    ) {
      final isActive = next == 'home';
      if (_isHomeTabActive == isActive) return;
      _isHomeTabActive = isActive;
      if (isActive && mounted) {
        setState(() => _smartCardRotationSeed++);
        final trigger = _activationRefreshTrigger();
        unawaited(
          _requestDashboardLoad(
            trigger,
            reason: trigger == HomeDashboardRefreshTrigger.dataChanged
                ? 'tab_activated_dirty'
                : 'tab_activated',
          ),
        );
      }
    });
    _dashboardRefreshSubscription = ref.listenManual<int>(
      homeDashboardRefreshSignalProvider,
      (previous, next) {
        if (previous == next) return;
        if (!_isHomeTabActive) {
          _dashboardDirtyWhileInactive = true;
          return;
        }
        if (mounted) {
          unawaited(
            _requestDashboardLoad(
              HomeDashboardRefreshTrigger.dataChanged,
              reason: 'explicit_refresh_signal',
            ),
          );
        }
      },
    );
    _geoRevisionSubscription = ref.listenManual<AsyncValue<int>>(
      homeUserGeoRevisionProvider,
      (previous, next) {
        if (!next.hasValue || previous?.hasValue != true) return;
        if (previous!.requireValue == next.requireValue) return;
        if (!_isHomeTabActive) {
          _dashboardDirtyWhileInactive = true;
          return;
        }
        if (mounted) {
          unawaited(
            _requestDashboardLoad(
              HomeDashboardRefreshTrigger.dataChanged,
              reason: 'geo_hierarchy_changed',
            ),
          );
        }
      },
    );

    final db = ref.read(databaseProvider);
    _dbSubscription = db
        .tableUpdates(
          TableUpdateQuery.onAllTables([
            db.memoryEntries,
            db.photos,
            db.trips,
            db.memoryDrafts,
          ]),
        )
        .listen((_) {
          if (!_isHomeTabActive) {
            _dashboardDirtyWhileInactive = true;
            return;
          }
          if (mounted) {
            unawaited(
              _requestDashboardLoad(
                HomeDashboardRefreshTrigger.dataChanged,
                reason: 'memory_trip_draft_table_changed',
              ),
            );
          }
        });
  }

  HomeDashboardRefreshTrigger _activationRefreshTrigger() {
    if (!_dashboardDirtyWhileInactive) {
      return HomeDashboardRefreshTrigger.passive;
    }
    _dashboardDirtyWhileInactive = false;
    return HomeDashboardRefreshTrigger.dataChanged;
  }

  @override
  void dispose() {
    _dbSubscription?.cancel();
    _tabSubscription?.close();
    _dashboardRefreshSubscription?.close();
    _geoRevisionSubscription?.close();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isHomeTabActive && mounted) {
      final trigger = _activationRefreshTrigger();
      unawaited(
        _requestDashboardLoad(
          trigger,
          reason: trigger == HomeDashboardRefreshTrigger.dataChanged
              ? 'lifecycle_resume_dirty'
              : 'lifecycle_resume',
        ),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextLanguageCode = Localizations.localeOf(context).languageCode;
    if (_languageCode == nextLanguageCode && _data != null) return;
    _languageCode = nextLanguageCode;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final trigger = _data == null
          ? HomeDashboardRefreshTrigger.initial
          : HomeDashboardRefreshTrigger.dataChanged;
      unawaited(
        _requestDashboardLoad(
          trigger,
          reason: _data == null ? 'initial' : 'locale_changed',
        ),
      );
    });
  }

  Future<void> _requestDashboardLoad(
    HomeDashboardRefreshTrigger trigger, {
    required String reason,
  }) {
    final invalidatesOlderSnapshot =
        trigger == HomeDashboardRefreshTrigger.dataChanged ||
        trigger == HomeDashboardRefreshTrigger.manual;
    if (invalidatesOlderSnapshot) {
      _dashboardRequestRevision++;
    }
    final requestRevision = _dashboardRequestRevision;
    return _dashboardRefreshCoordinator.run(
      trigger: trigger,
      load: () => _loadData(
        requestRevision: requestRevision,
        reason: reason,
        forceContinueHydration:
            trigger == HomeDashboardRefreshTrigger.initial ||
            trigger == HomeDashboardRefreshTrigger.dataChanged ||
            trigger == HomeDashboardRefreshTrigger.manual,
        showLoading: _data == null,
        preserveGeoMetadata: _data != null,
      ),
    );
  }

  Future<void> _loadData({
    required int requestRevision,
    required String reason,
    required bool forceContinueHydration,
    required bool showLoading,
    required bool preserveGeoMetadata,
  }) async {
    final sw = Stopwatch()..start();
    final performanceSpan = PerformanceDiagnostics.begin(
      'screen_data',
      'home_dashboard',
      fields: <String, Object?>{
        'trigger': reason,
        'requestRevision': requestRevision,
        'coldSurface': _data == null,
      },
    );
    if (mounted) {
      setState(() {
        _loading = showLoading;
        _loadFailed = false;
      });
    }

    final db = ref.read(databaseProvider);
    final draftService = ref.read(memoryDraftServiceProvider);
    final onThisDayService = ref.read(onThisDayServiceProvider);
    final memoryFeedService = ref.read(memoryFeedServiceProvider);
    final sessionService = ref.read(sessionServiceProvider);

    try {
      final now = DateTime.now();
      final monthStart = DateTime(now.year, now.month);
      final thirtyDaysAgo = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(const Duration(days: 29));

      // Keep Home's first useful user-owned snapshot independent of geo package
      // activation. Scalar subqueries preserve the useful indexes while one
      // SQLite invocation replaces the previous seven dashboard calls.
      final aggregateFuture = db
          .customSelect(
            '''SELECT
             (SELECT COUNT(*) FROM memory_entries) AS total_memories,
             (SELECT COUNT(*) FROM memory_entries
                WHERE entry_date_time >= ?1) AS memories_this_month,
             (SELECT COUNT(*) FROM trips) AS total_trips,
             (SELECT STRFTIME('%Y-%m', entry_date_time / 1000,
                              'unixepoch','localtime')
                FROM memory_entries
                GROUP BY 1 ORDER BY COUNT(*) DESC, 1 DESC LIMIT 1)
                AS most_active_month,
             (SELECT COUNT(DISTINCT DATE(entry_date_time / 1000,
                                         'unixepoch','localtime'))
                FROM memory_entries WHERE entry_date_time >= ?2) AS active_days,
             (SELECT g.country_iso2
                FROM memory_geo_links g
                JOIN memory_entries m ON m.id=g.memory_id
                GROUP BY g.country_iso2
                ORDER BY COUNT(*) DESC,g.country_iso2 ASC LIMIT 1)
                AS most_visited_country_id''',
            variables: <Variable<Object>>[
              Variable.withInt(monthStart.millisecondsSinceEpoch),
              Variable.withInt(thirtyDaysAgo.millisecondsSinceEpoch),
            ],
          )
          .getSingle();

      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        onThisDayService.getOnThisDayMemories(limit: 5),
        memoryFeedService.getMemoryFeed(limit: 8),
        aggregateFuture,
        sessionService.restoreSession(),
        draftService.hasDraft(),
      ]);
      final aggregate = results[2] as QueryRow;
      final mostVisitedCountryId = aggregate.readNullable<String>(
        'most_visited_country_id',
      );
      final previousGeo = preserveGeoMetadata ? _data : null;
      final dashboardData = HomeDashboardData(
        totalMemories: aggregate.read<int>('total_memories'),
        memoriesThisMonth: aggregate.read<int>('memories_this_month'),
        totalTrips: aggregate.read<int>('total_trips'),
        // Stable Country relation IDs live in geo_core while memory links keep
        // ISO2 snapshots. Do not mix those identity domains in the startup SQL;
        // the repository hydration below owns hierarchical/canonical geo stats.
        visitedCountries: previousGeo?.visitedCountries ?? 0,
        plannedCountries: previousGeo?.plannedCountries ?? 0,
        wishlistCountries: previousGeo?.wishlistCountries ?? 0,
        visitedDestinations: previousGeo?.visitedDestinations ?? 0,
        mostVisitedCountryId: mostVisitedCountryId,
        mostVisitedCountry: null,
        mostActiveMonthDate: _monthFromKey(
          aggregate.readNullable<String>('most_active_month'),
        ),
        activeDays: aggregate.read<int>('active_days'),
        topContinent: _continentFromId(mostVisitedCountryId),
        onThisDayMemories: results[0] as List<OnThisDayMemory>,
        recentMemories: results[1] as List<FeedMemory>,
        wishlistItems: previousGeo?.wishlistItems ?? const <Country>[],
        session: results[3] as AppSession?,
        hasDraft: results[4] as bool,
      );

      if (!mounted || requestRevision != _dashboardRequestRevision) return;
      setState(() {
        _data = dashboardData;
        _loading = false;
        _loadFailed = false;
      });
      sw.stop();
      performanceSpan.finish(
        fields: <String, Object?>{
          'outcome': 'ready',
          'durationMs': sw.elapsedMilliseconds,
          'memoryCount': dashboardData.totalMemories,
          'recentCount': dashboardData.recentMemories.length,
        },
      );
      if (kDebugMode || kProfileMode) {
        debugPrint(
          'HomeDashboardData load reason=$reason '
          'revision=$requestRevision durationMs=${sw.elapsedMilliseconds}',
        );
      }
      if (!_firstUsefulHomeReportScheduled && !_firstUsefulHomeReported) {
        _firstUsefulHomeReportScheduled = true;
        unawaited(_reportFirstUsefulHomeAfterFrame());
      }

      unawaited(_hydrateHomeCountryMetadata(requestRevision));
      unawaited(
        _hydrateContinueCard(
          dashboardData.session,
          force: forceContinueHydration,
        ),
      );
    } catch (e, st) {
      sw.stop();
      performanceSpan.finish(error: e);
      if (kDebugMode || kProfileMode) {
        debugPrint(
          'HomeDashboardData load error reason=$reason '
          'revision=$requestRevision error=$e\n$st',
        );
      }
      if (!mounted || requestRevision != _dashboardRequestRevision) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  Future<void> _hydrateHomeCountryMetadata(int requestRevision) async {
    try {
      final repository = await ref.read(geoEntityRepositoryProvider.future);
      final results = await Future.wait<Object>([
        ref.read(allCountriesProvider.future),
        repository.visitedDestinationCount(),
      ]);
      final countries = results[0] as List<Country>;
      final visitedDestinations = results[1] as int;
      if (!mounted || requestRevision != _dashboardRequestRevision) return;
      final current = _data;
      if (current == null) return;
      Country? mostVisited;
      final wishlist = <Country>[];
      var visitedCountries = 0;
      var plannedCountries = 0;
      var wishlistCountries = 0;
      for (final country in countries) {
        if (country.id == current.mostVisitedCountryId) mostVisited = country;
        switch (country.status) {
          case 'visited':
            visitedCountries++;
          case 'planned':
            plannedCountries++;
          case 'wishlist':
            wishlistCountries++;
            wishlist.add(country);
        }
      }
      setState(() {
        _data = current.copyWith(
          mostVisitedCountry: mostVisited?.name,
          visitedCountries: visitedCountries,
          plannedCountries: plannedCountries,
          wishlistCountries: wishlistCountries,
          visitedDestinations: visitedDestinations,
          wishlistItems: List<Country>.unmodifiable(wishlist),
        );
      });
    } catch (error, stackTrace) {
      debugPrint('Home country metadata hydration failed: $error\n$stackTrace');
    }
  }

  Future<void> _reportFirstUsefulHomeAfterFrame() async {
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || _data == null || _firstUsefulHomeReported) return;
    _firstUsefulHomeReported = true;
    await StartupPerformanceProbe.mark('first_useful_home');
    await StartupPerformanceProbe.reportFirstUsefulHome();
  }

  Future<void> _refreshData() {
    // Previously opened books reveal a different inside page only when the
    // person explicitly refreshes Home. Rebuilds caused by unrelated cards or
    // text-scale changes must never make this visual jump around.
    if (mounted) {
      setState(() {
        _travelBookRefreshSeed++;
        _smartCardRotationSeed++;
      });
    }
    return _requestDashboardLoad(
      HomeDashboardRefreshTrigger.manual,
      reason: 'manual_refresh',
    );
  }

  DateTime? _monthFromKey(String? monthKey) {
    if (monthKey == null || !RegExp(r'^\d{4}-\d{2}$').hasMatch(monthKey)) {
      return null;
    }

    final parts = monthKey.split('-');
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null || month < 1 || month > 12) {
      return null;
    }

    return DateTime(year, month);
  }

  Future<void> _hydrateContinueCard(
    AppSession? dashboardSession, {
    required bool force,
  }) async {
    if (_data == null) return;
    if (!_continueCardHydrationGate.shouldHydrate(
      dashboardSession,
      force: force,
    )) {
      return;
    }

    final db = ref.read(databaseProvider);
    final sessionService = ref.read(sessionServiceProvider);

    try {
      await sessionService.validateSession(db);
      final refreshedSession = await sessionService.restoreSession();

      if (!mounted || _data == null) return;
      _continueCardHydrationGate.markHydrated(refreshedSession);
      final currentData = _data!;
      if (HomeContinueCardSignature.fromSession(currentData.session) ==
          HomeContinueCardSignature.fromSession(refreshedSession)) {
        return;
      }
      setState(() {
        _data = currentData.copyWith(session: refreshedSession);
      });
    } catch (e) {
      debugPrint('Home continue card hydration error: $e');
    }
  }

  HomeInsightCardData _selectInsightCard(
    HomeDashboardData data,
    StatsDashboardData? stats,
    AppLocalizations l10n,
  ) {
    final fallback = HomeInsightCardData(
      kind: HomeInsightKind.thisMonth,
      title: l10n.homeInsightCardThisMonthTitle,
      primaryValue: data.memoriesThisMonth.toString(),
      primaryUnit: l10n.homeInsightCardMemoryUnit(data.memoriesThisMonth),
      subtitle: data.memoriesThisMonth > 0
          ? l10n.homeInsightCardThisMonthSubtitle
          : l10n.homeInsightCardNoNewMemories,
      visual: HomeInsightVisual.bars,
      barValues: [0, 0, 1, 0, 1, 0, math.max(data.memoriesThisMonth, 1)],
    );

    if (stats == null) return fallback;

    final candidates = <HomeInsightCardData>[
      HomeInsightCardData(
        kind: HomeInsightKind.thisMonth,
        title: l10n.homeInsightCardThisMonthTitle,
        primaryValue: stats.memoriesThisMonth.toString(),
        primaryUnit: l10n.homeInsightCardMemoryUnit(stats.memoriesThisMonth),
        subtitle: stats.memoriesThisMonth > 0
            ? l10n.homeInsightCardThisMonthSubtitle
            : l10n.homeInsightCardNoNewMemories,
        visual: HomeInsightVisual.bars,
        barValues: _monthlyBarValues(stats, data.memoriesThisMonth),
      ),
    ];

    if (stats.topDestinations.isNotEmpty &&
        stats.topDestinations.first.count > 0) {
      final topDestination = stats.topDestinations.first;
      candidates.add(
        HomeInsightCardData(
          kind: HomeInsightKind.topDestination,
          title: l10n.homeInsightCardTopDestinationTitle,
          primaryValue: topDestination.title,
          subtitle: l10n.homeInsightCardTopDestinationSubtitle(
            topDestination.count,
          ),
          visual: HomeInsightVisual.destination,
        ),
      );
    }

    if (stats.visitedCountries > 0 && stats.worldCountryCount > 0) {
      final percent = (stats.worldCoverage * 100).round();
      candidates.add(
        HomeInsightCardData(
          kind: HomeInsightKind.worldProgress,
          title: l10n.homeInsightCardWorldProgressTitle,
          primaryValue: stats.visitedCountries.toString(),
          primaryUnit: l10n.homeAtlasMetricCountries,
          subtitle: l10n.homeInsightCardWorldProgressSubtitle(percent),
          visual: HomeInsightVisual.world,
          progressPercent: percent,
        ),
      );
    }

    return selectHomeInsightForRotation(
      eligibleInsights: candidates,
      rotationSeed: _smartCardRotationSeed,
      fallback: fallback,
    );
  }

  List<int> _monthlyBarValues(StatsDashboardData stats, int fallbackValue) {
    final timeline = stats.monthlyTimeline
        .map((item) => item.count)
        .where((count) => count >= 0)
        .toList(growable: false);
    if (timeline.isNotEmpty) {
      return timeline.length > 8
          ? timeline.sublist(timeline.length - 8)
          : timeline;
    }
    return [0, 0, 1, 0, 1, 0, math.max(fallbackValue, 1)];
  }

  HomeSuggestionCardData _selectSuggestionCard(
    HomeDashboardData data,
    TravelBookProject? featuredBook,
    int featuredBookPageCount,
    AppLocalizations l10n,
  ) {
    final fallback = HomeSuggestionCardData(
      kind: data.totalMemories == 0
          ? HomeSuggestionKind.firstMemory
          : HomeSuggestionKind.importPrompt,
      title: data.totalMemories == 0
          ? l10n.homeSuggestionFirstTitle
          : l10n.homeSuggestionImportTitle,
      headline: data.totalMemories == 0
          ? l10n.homeSuggestionFirstHeadline
          : l10n.homeSuggestionImportHeadline,
      subtitle: data.totalMemories == 0
          ? l10n.homeSuggestionFirstSubtitle
          : l10n.homeSuggestionImportSubtitle,
      ctaLabel: l10n.homeSuggestionImportCta,
      visual: HomeSuggestionVisual.import,
      route: '/import',
    );

    final candidates = <HomeSuggestionCardData>[];

    if (data.hasDraft) {
      candidates.add(
        HomeSuggestionCardData(
          kind: HomeSuggestionKind.draft,
          title: l10n.homeSuggestionDraftTitle,
          headline: l10n.homeSuggestionDraftHeadline,
          subtitle: l10n.homeSuggestionDraftSubtitle,
          ctaLabel: l10n.homeSuggestionDraftCta,
          visual: HomeSuggestionVisual.draft,
        ),
      );
    }

    final session = data.session;
    final lastCountryId = session?.lastCountryId?.trim();
    final lastPlaceId = session?.lastPlaceId?.trim();
    if (lastCountryId != null &&
        lastCountryId.isNotEmpty &&
        lastPlaceId != null &&
        lastPlaceId.isNotEmpty) {
      candidates.add(
        HomeSuggestionCardData(
          kind: HomeSuggestionKind.lastPlace,
          title: l10n.homeContinueLastVisitedLabel,
          headline: l10n.homeContinueLastVisitedTitle,
          subtitle: l10n.homeContinueLastVisitedSubtitle,
          ctaLabel: l10n.homeSuggestionLastPlaceCta,
          visual: HomeSuggestionVisual.memory,
          route: homeLastPlaceMapRoute(
            countryId: lastCountryId,
            placeId: lastPlaceId,
          ),
        ),
      );
    }

    if (featuredBook != null) {
      candidates.add(
        HomeSuggestionCardData(
          kind: HomeSuggestionKind.travelBook,
          title: l10n.homeSuggestionTravelBookTitle,
          headline: featuredBook.title,
          subtitle: l10n.homeTravelBookPageCount(featuredBookPageCount),
          ctaLabel: l10n.homeSuggestionTravelBookCta,
          visual: HomeSuggestionVisual.travelBook,
          route:
              '/travel-book/projects/${Uri.encodeComponent(featuredBook.id)}',
        ),
      );
    }

    candidates.add(fallback);
    return selectHomeSuggestion(
      eligibleSuggestions: candidates,
      rotationSeed: _smartCardRotationSeed,
      fallback: fallback,
    );
  }

  void _handleSuggestionTap(HomeSuggestionCardData suggestion) {
    if (suggestion.kind == HomeSuggestionKind.draft) {
      _openDraft(context, ref, () {
        unawaited(_refreshData());
      });
      return;
    }

    context.push(suggestion.route ?? '/import');
  }

  Future<void> _startCreateMemory() async {
    final transactions = AppNavigationTransactionScope.of(context);
    await _createMemoryEntryFlow.launch(
      context: context,
      transactions: transactions,
      showChooser: showCreateMemorySheet,
      startRoute: (context, location) {
        if (location == '/nearby' || location == '/globe') {
          GoRouter.of(context).go(location);
        } else {
          unawaited(GoRouter.of(context).push<void>(location));
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    final data = _data;
    final travelBookProjectsAsync = ref.watch(allTravelBookProjectsProvider);
    final travelBookProjects = travelBookProjectsAsync.maybeWhen(
      data: (items) => items,
      orElse: () => const <TravelBookProject>[],
    );
    final featuredBook = travelBookProjects.isEmpty
        ? null
        : travelBookProjects.first;
    final featuredBookPagesAsync = featuredBook == null
        ? null
        : ref.watch(travelBookPagesProvider(featuredBook.id));
    final featuredBookPages =
        featuredBookPagesAsync?.maybeWhen(
          data: (items) => items,
          orElse: () => const <TravelBookPage>[],
        ) ??
        const <TravelBookPage>[];
    final featuredBookSelection = featuredBook == null
        ? null
        : selectHomeTravelBookPage(
            projectId: featuredBook.id,
            pages: featuredBookPages,
            refreshSeed: _travelBookRefreshSeed,
            preferSpread: context.isCompactLandscape,
          );
    final featuredBookPage = featuredBookSelection?.page;
    final featuredBookSecondPage = featuredBookSelection?.secondPage;
    final stats = ref
        .watch(travelStatsProvider)
        .maybeWhen(data: (value) => value, orElse: () => null);
    final countries = ref
        .watch(allCountriesProvider)
        .maybeWhen(data: (items) => items, orElse: () => const <Country>[]);
    final heroMemory = data?.recentMemories.isNotEmpty == true
        ? data!.recentMemories.first
        : null;
    final recentMemories = data == null
        ? const <FeedMemory>[]
        // The latest memory may also be the hero. Keeping it in this list is
        // intentional: with a single memory, skipping the hero made the
        // "Recent memories" section incorrectly render its empty state.
        : data.recentMemories.take(5).toList(growable: false);
    final localeName = LocaleFormatters.localeName(context);
    final insight = data == null ? null : _selectInsightCard(data, stats, l10n);
    final suggestion = data == null
        ? null
        : _selectSuggestionCard(
            data,
            featuredBook,
            featuredBookPages.length,
            l10n,
          );
    final atlasCountries =
        stats?.visitedCountries ?? data?.visitedCountries ?? 0;
    final atlasDestinations =
        stats?.totalDestinations ?? data?.visitedDestinations ?? 0;
    final atlasPlaces = stats?.totalPlaces ?? 0;
    final atlasExploredPercent = stats == null
        ? 0
        : (stats.worldCoverage * 100).round().clamp(0, 100).toInt();
    return Scaffold(
      backgroundColor: colors.appBackground,
      body: AppMultiRegionContent(
        supporting: insight == null || suggestion == null
            ? null
            : SafeArea(
                child: SingleChildScrollView(
                  child: HomeSmartCardsRow(
                    insight: insight,
                    suggestion: suggestion,
                    onInsightTap: () => context.push('/stats'),
                    onSuggestionTap: () => _handleSuggestionTap(suggestion),
                  ),
                ),
              ),
        primary: AppContentFrame(
          role: AppContentRole.wide,
          child: RefreshIndicator(
            onRefresh: _refreshData,
            color: colors.primaryActionDark,
            backgroundColor: colors.surfaceRaised,
            child: CustomScrollView(
              physics: appAdaptiveScrollPhysics(
                context,
                parent: const AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                SliverToBoxAdapter(
                  child: HomeEditorialHeader(
                    greeting: l10n.homeEditorialGreeting,
                    subtitle: l10n.homeEditorialSubtitle,
                    searchTooltip: l10n.homeSearchTooltip,
                    settingsTooltip: l10n.homeSettingsTooltip,
                    onSearch: () => context.push('/search'),
                    onSettings: () => context.push('/settings'),
                  ),
                ),
                if (_loading && data != null)
                  SliverToBoxAdapter(
                    child: LinearProgressIndicator(
                      minHeight: 2,
                      color: colors.primaryActionDark,
                      backgroundColor: Colors.transparent,
                    ),
                  ),
                if (_loadFailed && data != null)
                  SliverToBoxAdapter(
                    child: AppStateBanner(
                      kind: AppStateKind.error,
                      message: l10n.commonTryAgainLater,
                      actionLabel: l10n.commonRetry,
                      onAction: _refreshData,
                    ),
                  ),
                if (_loading && data == null)
                  const SliverToBoxAdapter(child: HomeEditorialSkeleton())
                else if (_loadFailed && data == null)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: AppStateView(
                      kind: AppStateKind.error,
                      title: l10n.commonSomethingWentWrong,
                      message: l10n.commonTryAgainLater,
                      primaryActionLabel: l10n.commonRetry,
                      onPrimaryAction: _refreshData,
                    ),
                  )
                else if (data != null) ...[
                  SliverToBoxAdapter(
                    child: HomeAdaptiveLead(
                      primary: AnimatedSectionReveal(
                        child: HomeHeroMemoryCard(
                          memory: heroMemory,
                          badgeLabel: l10n.homeHeroLatestBadge,
                          viewLabel: l10n.homeHeroViewMemory,
                          emptyTitle: l10n.homeHeroEmptyTitle,
                          emptySubtitle: l10n.homeHeroEmptySubtitle,
                          emptyCtaLabel: l10n.createMemorySheetTitle,
                          localeName: localeName,
                          onMemoryTap: heroMemory == null
                              ? null
                              : () async {
                                  final coverPath =
                                      heroMemory.firstPhotoPath ??
                                      heroMemory.firstThumbnailPath;
                                  unawaited(
                                    precacheMemoryDetailCover(
                                      context,
                                      path: coverPath,
                                      aspectRatio:
                                          heroMemory.firstPhotoAspectRatio,
                                    ),
                                  );
                                  await context.push(
                                    '/memory/${Uri.encodeComponent(heroMemory.id)}'
                                    '?origin=$homeHeroMemoryOrigin',
                                    extra: MemoryDetailRouteArgs(
                                      coverPath: coverPath,
                                      coverAspectRatio:
                                          heroMemory.firstPhotoAspectRatio,
                                    ),
                                  );
                                },
                          onEmptyCta: _startCreateMemory,
                        ),
                      ),
                      supporting: AnimatedSectionReveal(
                        delay: AppMotion.revealDelay1,
                        child: HomeSmartCardsRow(
                          insight: insight!,
                          suggestion: suggestion!,
                          onInsightTap: () => context.push('/stats'),
                          onSuggestionTap: () =>
                              _handleSuggestionTap(suggestion),
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: AnimatedSectionReveal(
                      delay: AppMotion.revealDelay2,
                      child: HomeRecentMemoriesStrip(
                        memories: recentMemories,
                        title: context.l10n.homeRecentMemoriesTitle,
                        actionLabel: context.l10n.commonViewAll,
                        emptyTitle: l10n.homeRecentEmptyTitle,
                        emptySubtitle: l10n.homeRecentEmptySubtitle,
                        localeName: localeName,
                        onViewAll: () => context.push('/feed'),
                        onMemoryTap: (memory) async {
                          final coverPath =
                              memory.firstPhotoPath ??
                              memory.firstThumbnailPath;
                          unawaited(
                            precacheMemoryDetailCover(
                              context,
                              path: coverPath,
                              aspectRatio: memory.firstPhotoAspectRatio,
                            ),
                          );
                          await context.push(
                            '/memory/${Uri.encodeComponent(memory.id)}'
                            '?origin=$homeRecentMemoryOrigin',
                            extra: MemoryDetailRouteArgs(
                              coverPath: coverPath,
                              coverAspectRatio: memory.firstPhotoAspectRatio,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  if (data.onThisDayMemories.isNotEmpty)
                    SliverToBoxAdapter(
                      child: AnimatedSectionReveal(
                        delay: AppMotion.revealDelay3,
                        child: _HomeOnThisDayCard(
                          memories: data.onThisDayMemories,
                          onTap: () => context.push('/on-this-day'),
                        ),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: AnimatedSectionReveal(
                      delay: AppMotion.revealDelay3,
                      child: HomeAtlasCard(
                        ctaLabel: l10n.navGlobe,
                        shareLabel: l10n.shareMapShare,
                        countriesLabel: l10n.homeAtlasMetricCountries,
                        destinationsLabel: l10n.homeAtlasMetricDestinations,
                        placesLabel: l10n.homeAtlasMetricPlaces,
                        exploredLabel: l10n.homeAtlasMetricExplored,
                        countriesCount: atlasCountries,
                        destinationsCount: atlasDestinations,
                        placesCount: atlasPlaces,
                        exploredPercent: atlasExploredPercent,
                        countries: countries,
                        onTap: () => context.go('/globe'),
                        onShare: () => context.push('/share-map'),
                      ),
                    ),
                  ),
                  if (data.hasDraft &&
                      suggestion.kind != HomeSuggestionKind.draft)
                    SliverToBoxAdapter(
                      child: AnimatedSectionReveal(
                        delay: AppMotion.revealDelay4,
                        child: HomeDraftCompactCard(
                          title: l10n.homeDraftCompactTitle,
                          subtitle: l10n.homeDraftCompactSubtitle,
                          onTap: () => _openDraft(context, ref, () {
                            unawaited(_refreshData());
                          }),
                        ),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: AnimatedSectionReveal(
                      delay: AppMotion.revealDelay4,
                      child: HomeTravelBookCallout(
                        project: featuredBook,
                        page: featuredBookPage,
                        secondPage: featuredBookSecondPage,
                        pageCount: featuredBookPages.length,
                        isLoading:
                            featuredBook == null &&
                            travelBookProjectsAsync.isLoading,
                        sectionTitle: l10n.homeTravelBooksTitle,
                        emptyTitle: l10n.homeTravelBookEmptyTitle,
                        emptySubtitle: l10n.homeTravelBookEmptySubtitle,
                        loadingLabel: l10n.commonLoading,
                        openBookLabel: l10n.homeTravelBookOpen,
                        allBooksLabel: l10n.homeTravelBooksAll,
                        createBookLabel: l10n.homeTravelBookCreate,
                        pageCountLabel: l10n.homeTravelBookPageCount,
                        onOpenBook: featuredBook == null
                            ? null
                            : () => context.push(
                                '/travel-book/projects/${Uri.encodeComponent(featuredBook.id)}',
                              ),
                        onOpenAllBooks: () => context.push('/travel-books'),
                        onCreateBook: () => context.push('/travel-book/new'),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: math.max(
                        context.isCompactLandscape ? 76.0 : 124.0,
                        ShellChromeScope.of(context).protectedBottomInset +
                            AppSpacing.lg,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeOnThisDayCard extends StatelessWidget {
  final List<OnThisDayMemory> memories;
  final VoidCallback onTap;

  const _HomeOnThisDayCard({required this.memories, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    final first = memories.first;
    final displayTitle = first.displayTitle.isEmpty
        ? l10n.quickAddDefaultTitle
        : first.displayTitle;
    final photoPath = first.firstThumbnailPath ?? first.firstPhotoPath;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Semantics(
        button: true,
        label: '${l10n.onThisDayTitle}. $displayTitle',
        child: PressableScale(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: AppRadius.borderLg,
              child: Ink(
                decoration: BoxDecoration(
                  color: colors.surfaceRaised,
                  borderRadius: AppRadius.borderLg,
                  border: Border.all(color: colors.outlineSoft),
                  boxShadow: AppShadows.softCard,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final textScale = MediaQuery.textScalerOf(context).scale(1);
                    final useWideLayout =
                        constraints.maxWidth >= 380 && textScale <= 1.35;
                    return useWideLayout
                        ? _wideContent(
                            context,
                            colors: colors,
                            photoPath: photoPath,
                            title: displayTitle,
                          )
                        : _stackedContent(
                            context,
                            colors: colors,
                            photoPath: photoPath,
                            title: displayTitle,
                          );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _wideContent(
    BuildContext context, {
    required AppColorTokens colors,
    required String? photoPath,
    required String title,
  }) {
    final l10n = context.l10n;
    return Row(
      children: [
        _media(
          colors: colors,
          photoPath: photoPath,
          width: photoPath == null || photoPath.isEmpty ? 92 : 112,
          height: 124,
          borderRadius: const BorderRadiusDirectional.horizontal(
            start: Radius.circular(AppRadius.lg),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  l10n.onThisDayTitle,
                  style: AppTypography.cardTitle(colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  l10n.homeOnThisDayCount(memories.length),
                  style: AppTypography.bodySmall(colors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption(colors.textMuted),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(end: AppSpacing.md),
          child: Icon(Icons.arrow_forward_rounded, color: colors.iconMuted),
        ),
      ],
    );
  }

  Widget _stackedContent(
    BuildContext context, {
    required AppColorTokens colors,
    required String? photoPath,
    required String title,
  }) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (photoPath != null && photoPath.isNotEmpty)
          _media(
            colors: colors,
            photoPath: photoPath,
            width: double.infinity,
            height: 148,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.lg),
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (photoPath == null || photoPath.isEmpty) ...[
                Icon(
                  Icons.history_rounded,
                  size: 30,
                  color: colors.primaryActionDark,
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.onThisDayTitle,
                      style: AppTypography.cardTitle(colors.textPrimary),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      l10n.homeOnThisDayCount(memories.length),
                      style: AppTypography.bodySmall(colors.textSecondary),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption(colors.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Icon(Icons.arrow_forward_rounded, color: colors.iconMuted),
            ],
          ),
        ),
      ],
    );
  }

  Widget _media({
    required AppColorTokens colors,
    required String? photoPath,
    required double width,
    required double height,
    required BorderRadiusGeometry borderRadius,
  }) {
    if (photoPath == null || photoPath.isEmpty) {
      return SizedBox(
        width: width,
        height: height,
        child: Icon(
          Icons.history_rounded,
          size: 34,
          color: colors.primaryActionDark,
        ),
      );
    }
    return ClipRRect(
      borderRadius: borderRadius,
      child: Image.file(
        File(photoPath),
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => SizedBox(
          width: width,
          height: height,
          child: Icon(
            Icons.history_rounded,
            size: 34,
            color: colors.primaryActionDark,
          ),
        ),
      ),
    );
  }
}

Future<void> _openDraft(
  BuildContext context,
  WidgetRef ref,
  VoidCallback onRefresh,
) async {
  final draftService = ref.read(memoryDraftServiceProvider);
  final draft = await draftService.loadDraft();
  final poiId = draft?.poiId?.trim();
  if (draft == null || draft.isEmpty) {
    await draftService.clearDraft();
    onRefresh();
    return;
  }

  if (!context.mounted) return;
  // The draft route can either commit (which clears the row) or discard it.
  // Wait for both outcomes before rebuilding Home so the continuation card
  // never lingers after the editor has changed the persisted draft state.
  final needsPlaceEditor = poiId == null || poiId.isEmpty;
  MemoryGeoContext? geoContext;
  if (needsPlaceEditor && draft.placeId != null) {
    final repo = await ref.read(geoEntityRepositoryProvider.future);
    final place = await repo.destination(draft.placeId!);
    if (place != null) {
      geoContext = MemoryGeoContext(
        destinationStableId: place.id,
        countryIso2: place.countryId,
        snapshotName: place.name,
        snapshotLat: place.lat,
        snapshotLon: place.lon,
        snapshotCategoryKey: 'destination',
      );
    }
  }
  if (!context.mounted) return;
  final result = await context.push<Object>(
    needsPlaceEditor
        ? '/first-memory'
        : '/poi/${Uri.encodeComponent(poiId)}/memory/new',
    extra: AddMemoryScreenArgs(
      firstMemory: needsPlaceEditor,
      geoContext: geoContext,
      initialPhotos: draft.photoInputs,
      prefillDate: draft.entryDateTime == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(draft.entryDateTime!),
      prefillTitle: draft.title,
      prefillNote: draft.note,
      prefillRating: draft.rating,
      prefillTripId: draft.tripId,
    ),
  );
  if (context.mounted) {
    onRefresh();
    if (result is String && result.isNotEmpty) {
      context.push('/memory/${Uri.encodeComponent(result)}');
    }
  }
}
