import 'dart:async';

import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../geography/vnext/geo_entity_repository.dart';
import '../geography/vnext/geo_models.dart';
import '../poi/poi_category_catalog.dart';
import 'visited_geography_service.dart';

class TravelStatsService {
  final AppDatabase _db;
  final Future<GeoEntityRepository> Function()? _geoRepositoryLoader;

  TravelStatsService(
    this._db, {
    Future<GeoEntityRepository> Function()? geoRepositoryLoader,
  }) : _geoRepositoryLoader = geoRepositoryLoader;

  Stream<StatsDashboardData> watchDashboardData() {
    late final StreamController<StatsDashboardData> controller;
    StreamSubscription? subscription;
    var active = false;
    var loading = false;
    var reloadPending = false;

    Future<void> emitLatestSnapshot() async {
      if (!active) return;
      if (loading) {
        reloadPending = true;
        return;
      }
      loading = true;
      try {
        do {
          reloadPending = false;
          final data = await loadDashboardData();
          if (active && !controller.isClosed) controller.add(data);
        } while (active && reloadPending && !controller.isClosed);
      } catch (error, stackTrace) {
        if (active && !controller.isClosed) {
          controller.addError(error, stackTrace);
        }
      } finally {
        loading = false;
        if (active && reloadPending && !controller.isClosed) {
          unawaited(emitLatestSnapshot());
        }
      }
    }

    controller = StreamController<StatsDashboardData>(
      onListen: () {
        active = true;
        unawaited(emitLatestSnapshot());
        subscription = _db
            .tableUpdates(
              TableUpdateQuery.onAllTables([
                _db.memoryEntries,
                _db.photos,
                _db.trips,
              ]),
            )
            .listen((_) => unawaited(emitLatestSnapshot()));
      },
      onCancel: () async {
        active = false;
        await subscription?.cancel();
      },
    );
    return controller.stream;
  }

  Future<StatsDashboardData> loadDashboardData() async {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month);
    final yearStart = DateTime(now.year);
    final timelineStart = DateTime(now.year, now.month - 11);
    GeoEntityRepository? repository;
    VisitedGeographySnapshot? visits;
    var worldCountryCount = 0;
    var visitedCountries = 0;
    var plannedCountries = 0;
    var wishlistCountries = 0;
    var countryNames = const <String, String>{};
    final loader = _geoRepositoryLoader;
    if (loader != null) {
      try {
        repository = await loader();
        final countries = await repository.countries();
        visits = await VisitedGeographyService(
          _db,
          repository,
        ).load(countries: countries);
        worldCountryCount = countries.length;
        countryNames = {
          for (final country in countries) country.id: country.name,
        };
        for (final country in countries) {
          switch (country.status) {
            case 'visited':
              visitedCountries++;
            case 'planned':
              plannedCountries++;
            case 'wishlist':
              wishlistCountries++;
          }
        }
      } catch (_) {
        // User-owned stats remain available if the immutable catalog is not
        // currently mounted (for example immediately after a restore).
      }
    }

    final overviewRow = await _db
        .customSelect(
          '''
      SELECT
        (SELECT COUNT(*) FROM memory_entries) AS total_memories,
        (SELECT COUNT(*) FROM trips) AS total_trips,
        (SELECT COUNT(*) FROM photos) AS total_photos,
        (SELECT COUNT(DISTINCT COALESCE(reference_poi_stable_id, user_poi_id))
           FROM memory_geo_links
          WHERE reference_poi_stable_id IS NOT NULL OR user_poi_id IS NOT NULL) AS total_places,
        (SELECT COUNT(DISTINCT destination_stable_id) FROM memory_geo_links WHERE destination_stable_id NOT LIKE 'country:%') AS total_destinations,
        (SELECT COUNT(DISTINCT country_iso2) FROM memory_geo_links) AS total_countries,
        (SELECT COUNT(*) FROM memory_entries WHERE entry_date_time >= ?) AS memories_this_month,
        (SELECT COUNT(*) FROM memory_entries WHERE entry_date_time >= ?) AS memories_this_year
      ''',
          variables: [
            Variable.withInt(monthStart.millisecondsSinceEpoch),
            Variable.withInt(yearStart.millisecondsSinceEpoch),
          ],
        )
        .getSingle();

    final mostActiveMonth = await _loadMostActiveMonth();
    final streakSummary = await _loadStreakSummary(now);
    final topPlaces = await _loadTopPlaces(repository);
    final topDestinations = await _loadTopDestinations(
      repository,
      countryNames,
    );
    final topTrips = await _loadTopTrips();
    final topCategories = await _loadTopCategories();
    final monthlyTimeline = await _loadMonthlyTimeline(timelineStart);

    return StatsDashboardData(
      totalMemories: overviewRow.read<int>('total_memories'),
      totalTrips: overviewRow.read<int>('total_trips'),
      totalPhotos: overviewRow.read<int>('total_photos'),
      totalPlaces:
          visits?.places.length ?? overviewRow.read<int>('total_places'),
      totalDestinations:
          visits?.destinationIds.length ??
          overviewRow.read<int>('total_destinations'),
      totalCountries:
          visits?.countryIds.length ?? overviewRow.read<int>('total_countries'),
      worldCountryCount: worldCountryCount,
      visitedCountries: visitedCountries,
      plannedCountries: plannedCountries,
      wishlistCountries: wishlistCountries,
      memoriesThisMonth: overviewRow.read<int>('memories_this_month'),
      memoriesThisYear: overviewRow.read<int>('memories_this_year'),
      currentStreak: streakSummary.currentStreak,
      longestStreak: streakSummary.longestStreak,
      currentStreakStart: streakSummary.currentStart,
      currentStreakEndExclusive: streakSummary.currentEndExclusive,
      longestStreakStart: streakSummary.longestStart,
      longestStreakEndExclusive: streakSummary.longestEndExclusive,
      mostActiveMonth: mostActiveMonth,
      topPlaces: topPlaces,
      topDestinations: topDestinations,
      topTrips: topTrips,
      topCategories: topCategories,
      monthlyTimeline: monthlyTimeline,
    );
  }

  Future<StatsMonthActivity?> _loadMostActiveMonth() async {
    final row = await _db.customSelect('''
      SELECT STRFTIME('%Y-%m', entry_date_time / 1000, 'unixepoch', 'localtime') AS month_key,
             COUNT(*) AS entry_count
      FROM memory_entries
      GROUP BY month_key
      ORDER BY entry_count DESC, month_key DESC
      LIMIT 1
      ''').getSingleOrNull();
    if (row == null) return null;
    return StatsMonthActivity(
      month: _monthFromKey(row.read<String>('month_key')),
      count: row.read<int>('entry_count'),
    );
  }

  Future<StatsStreakSummary> _loadStreakSummary(DateTime now) async {
    final rows = await _db.customSelect('''
      SELECT DISTINCT DATE(entry_date_time / 1000, 'unixepoch', 'localtime') AS day_key
      FROM memory_entries ORDER BY day_key DESC
      ''').get();
    if (rows.isEmpty) {
      return const StatsStreakSummary(currentStreak: 0, longestStreak: 0);
    }
    final dates =
        rows.map((row) => _dateFromDayKey(row.read<String>('day_key'))).toList()
          ..sort((a, b) => b.compareTo(a));
    var longest = 1;
    var running = 1;
    var runningStart = dates.first;
    var runningEnd = dates.first;
    var longestStart = dates.first;
    var longestEnd = dates.first;
    for (var i = 1; i < dates.length; i++) {
      final diff = dates[i - 1].difference(dates[i]).inDays;
      if (diff == 1) {
        running++;
        runningStart = dates[i];
        if (running > longest) {
          longest = running;
          longestStart = runningStart;
          longestEnd = runningEnd;
        }
      } else if (diff > 1) {
        running = 1;
        runningStart = dates[i];
        runningEnd = dates[i];
      }
    }
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    var current = 0;
    DateTime? currentStart;
    DateTime? currentEndExclusive;
    if (_sameDate(dates.first, today) || _sameDate(dates.first, yesterday)) {
      current = 1;
      for (var i = 1; i < dates.length; i++) {
        if (dates[i - 1].difference(dates[i]).inDays != 1) break;
        current++;
      }
      currentStart = dates[current - 1];
      currentEndExclusive = dates.first.add(const Duration(days: 1));
    }
    return StatsStreakSummary(
      currentStreak: current,
      longestStreak: longest,
      currentStart: currentStart,
      currentEndExclusive: currentEndExclusive,
      longestStart: longestStart,
      longestEndExclusive: longestEnd.add(const Duration(days: 1)),
    );
  }

  Future<List<StatsRankedItem>> _loadTopPlaces(
    GeoEntityRepository? repository,
  ) async {
    final rows = await _db.customSelect('''
      SELECT COALESCE(g.reference_poi_stable_id, g.user_poi_id) AS item_id,
             COALESCE(up.name, g.snapshot_name) AS item_name,
             g.destination_stable_id,
             COUNT(*) AS item_count
      FROM memory_geo_links g
      JOIN memory_entries m ON m.id = g.memory_id
      LEFT JOIN user_pois up ON up.id = g.user_poi_id
      WHERE g.reference_poi_stable_id IS NOT NULL OR g.user_poi_id IS NOT NULL
      GROUP BY item_id, item_name, g.destination_stable_id
      ORDER BY item_count DESC, item_name COLLATE NOCASE ASC
      LIMIT 5
      ''').get();
    if (rows.isEmpty) return const <StatsRankedItem>[];

    var poiNames = const <String, String>{};
    var destinationNames = const <String, String>{};
    if (repository != null) {
      final ids = rows.map((row) => row.read<String>('item_id'));
      final destinationIds = rows.map(
        (row) => row.read<String>('destination_stable_id'),
      );
      final resolved = await Future.wait<Object>([
        repository.immutablePoisByIds(ids),
        repository.immutableDestinationsByIds(destinationIds),
      ]);
      poiNames = {
        for (final poi in resolved[0] as List<GeoPoiMapItem>)
          poi.stableId: poi.name,
      };
      destinationNames = {
        for (final destination in resolved[1] as List<GeoDestination>)
          destination.stableId: destination.name,
      };
    }

    return rows
        .map((row) {
          final itemId = row.read<String>('item_id');
          final destinationId = row.read<String>('destination_stable_id');
          return StatsRankedItem(
            id: itemId,
            title:
                poiNames[itemId] ??
                row.readNullable<String>('item_name') ??
                itemId,
            subtitle: destinationNames[destinationId],
            count: row.read<int>('item_count'),
            destinationRoute: '/poi/${Uri.encodeComponent(itemId)}',
          );
        })
        .toList(growable: false);
  }

  Future<List<StatsRankedItem>> _loadTopDestinations(
    GeoEntityRepository? repository,
    Map<String, String> countryNames,
  ) async {
    final rows = await _db.customSelect('''
      SELECT destination_stable_id AS item_id, country_iso2,
             COUNT(*) AS item_count
      FROM memory_geo_links
      WHERE destination_stable_id NOT LIKE 'country:%'
      GROUP BY destination_stable_id, country_iso2
      ORDER BY item_count DESC, destination_stable_id ASC
      LIMIT 5
      ''').get();
    var destinationNames = const <String, String>{};
    if (repository != null && rows.isNotEmpty) {
      final destinations = await repository.immutableDestinationsByIds(
        rows.map((row) => row.read<String>('item_id')),
      );
      destinationNames = {
        for (final destination in destinations)
          destination.stableId: destination.name,
      };
    }
    return rows
        .map((row) {
          final itemId = row.read<String>('item_id');
          final countryId = row.read<String>('country_iso2');
          return StatsRankedItem(
            id: itemId,
            title: destinationNames[itemId] ?? itemId,
            subtitle: countryNames[countryId] ?? countryId,
            count: row.read<int>('item_count'),
            destinationRoute:
                '/country/${Uri.encodeComponent(countryId)}/destination/${Uri.encodeComponent(itemId)}',
          );
        })
        .toList(growable: false);
  }

  Future<List<StatsCategoryItem>> _loadTopCategories() async {
    final categoryExpression = PoiCategoryCatalog.canonicalSqlExpression(
      'COALESCE(up.category_key, g.snapshot_category_key)',
    );
    final rows = await _db.customSelect('''
      SELECT $categoryExpression AS poi_type,
             COUNT(*) AS item_count
      FROM memory_geo_links g
      JOIN memory_entries m ON m.id = g.memory_id
      LEFT JOIN user_pois up ON up.id = g.user_poi_id
      GROUP BY poi_type
      ORDER BY item_count DESC, poi_type COLLATE NOCASE ASC
      LIMIT 6
      ''').get();
    return rows
        .map(
          (row) => StatsCategoryItem(
            type: row.read<String>('poi_type'),
            count: row.read<int>('item_count'),
          ),
        )
        .toList(growable: false);
  }

  Future<List<StatsRankedItem>> _loadTopTrips() async {
    final rows = await _db.customSelect('''
      SELECT t.id AS item_id, t.title AS item_name,
             MIN(m.entry_date_time) AS start_date,
             COUNT(DISTINCT m.id) AS item_count
      FROM trips t
      LEFT JOIN memory_entries m ON m.trip_id = t.id
      GROUP BY t.id, t.title, t.created_at
      ORDER BY item_count DESC, COALESCE(MAX(m.entry_date_time), t.created_at) DESC
      LIMIT 5
      ''').get();
    return rows
        .map(
          (row) => StatsRankedItem(
            id: row.read<String>('item_id'),
            title: row.read<String>('item_name'),
            subtitle: row.readNullable<int>('start_date') == null
                ? null
                : DateTime.fromMillisecondsSinceEpoch(
                    row.read<int>('start_date'),
                  ).year.toString(),
            count: row.read<int>('item_count'),
            destinationRoute:
                '/trip/${Uri.encodeComponent(row.read<String>('item_id'))}',
          ),
        )
        .toList(growable: false);
  }

  Future<List<StatsMonthActivity>> _loadMonthlyTimeline(
    DateTime timelineStart,
  ) async {
    final rows = await _db
        .customSelect(
          '''
      SELECT STRFTIME('%Y-%m', entry_date_time / 1000, 'unixepoch', 'localtime') AS month_key,
             COUNT(*) AS entry_count
      FROM memory_entries
      WHERE entry_date_time >= ?
      GROUP BY month_key
      ORDER BY month_key ASC
      ''',
          variables: [Variable.withInt(timelineStart.millisecondsSinceEpoch)],
        )
        .get();
    final countsByKey = <String, int>{
      for (final row in rows)
        row.read<String>('month_key'): row.read<int>('entry_count'),
    };
    return List.generate(12, (index) {
      final month = DateTime(timelineStart.year, timelineStart.month + index);
      final key = '${month.year}-${month.month.toString().padLeft(2, '0')}';
      return StatsMonthActivity(
        month: DateTime(month.year, month.month),
        count: countsByKey[key] ?? 0,
      );
    });
  }

  DateTime _monthFromKey(String key) {
    final parts = key.split('-');
    return DateTime(int.parse(parts[0]), int.parse(parts[1]));
  }

  DateTime _dateFromDayKey(String key) {
    final parts = key.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  bool _sameDate(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class StatsDashboardData {
  final int totalMemories;
  final int totalTrips;
  final int totalPhotos;
  final int totalPlaces;
  final int totalDestinations;
  final int totalCountries;
  final int worldCountryCount;
  final int visitedCountries;
  final int plannedCountries;
  final int wishlistCountries;
  final int memoriesThisMonth;
  final int memoriesThisYear;
  final int currentStreak;
  final int longestStreak;
  final DateTime? currentStreakStart;
  final DateTime? currentStreakEndExclusive;
  final DateTime? longestStreakStart;
  final DateTime? longestStreakEndExclusive;
  final StatsMonthActivity? mostActiveMonth;
  final List<StatsRankedItem> topPlaces;
  final List<StatsRankedItem> topDestinations;
  final List<StatsRankedItem> topTrips;
  final List<StatsCategoryItem> topCategories;
  final List<StatsMonthActivity> monthlyTimeline;

  const StatsDashboardData({
    required this.totalMemories,
    required this.totalTrips,
    required this.totalPhotos,
    required this.totalPlaces,
    required this.totalDestinations,
    required this.totalCountries,
    required this.worldCountryCount,
    required this.visitedCountries,
    required this.plannedCountries,
    required this.wishlistCountries,
    required this.memoriesThisMonth,
    required this.memoriesThisYear,
    required this.currentStreak,
    required this.longestStreak,
    this.currentStreakStart,
    this.currentStreakEndExclusive,
    this.longestStreakStart,
    this.longestStreakEndExclusive,
    required this.mostActiveMonth,
    this.topPlaces = const [],
    this.topDestinations = const [],
    this.topTrips = const [],
    this.topCategories = const [],
    this.monthlyTimeline = const [],
  });

  double get worldCoverage {
    if (worldCountryCount == 0) return 0;
    return visitedCountries / worldCountryCount;
  }

  bool get isEmpty => totalMemories == 0;
}

class StatsRankedItem {
  final String id;
  final String title;
  final String? subtitle;
  final int count;
  final String? destinationRoute;

  const StatsRankedItem({
    required this.id,
    required this.title,
    this.subtitle,
    required this.count,
    this.destinationRoute,
  });
}

class StatsCategoryItem {
  final String type;
  final int count;

  const StatsCategoryItem({required this.type, required this.count});
}

class StatsMonthActivity {
  final DateTime month;
  final int count;

  const StatsMonthActivity({required this.month, required this.count});
}

class StatsStreakSummary {
  final int currentStreak;
  final int longestStreak;
  final DateTime? currentStart;
  final DateTime? currentEndExclusive;
  final DateTime? longestStart;
  final DateTime? longestEndExclusive;

  const StatsStreakSummary({
    required this.currentStreak,
    required this.longestStreak,
    this.currentStart,
    this.currentEndExclusive,
    this.longestStart,
    this.longestEndExclusive,
  });
}
