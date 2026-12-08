import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/home/domain/home_cards.dart';

void main() {
  group('selectHomeInsightForDay', () {
    test('is stable for the same date and eligible pool', () {
      final insights = [
        const HomeInsightCardData(
          kind: HomeInsightKind.thisMonth,
          title: 'Bu Ay',
          primaryValue: '4',
          primaryUnit: 'yeni anı',
          subtitle: 'Arşivine eklendi',
          visual: HomeInsightVisual.bars,
        ),
        const HomeInsightCardData(
          kind: HomeInsightKind.topDestination,
          title: 'En Aktif Şehir',
          primaryValue: 'Paris',
          subtitle: '3 anı',
          visual: HomeInsightVisual.destination,
        ),
        const HomeInsightCardData(
          kind: HomeInsightKind.worldProgress,
          title: 'Dünya İlerlemen',
          primaryValue: '4',
          primaryUnit: 'ülke',
          subtitle: '%2 keşfedildi',
          visual: HomeInsightVisual.world,
        ),
      ];

      final date = DateTime(2026, 5, 21);
      final first = selectHomeInsightForDay(
        eligibleInsights: insights,
        date: date,
        fallback: insights.first,
      );
      final second = selectHomeInsightForDay(
        eligibleInsights: insights.reversed.toList(),
        date: date,
        fallback: insights.first,
      );

      expect(second.selectionKey, first.selectionKey);
    });

    test('falls back when no insight is eligible', () {
      const fallback = HomeInsightCardData(
        kind: HomeInsightKind.thisMonth,
        title: 'Bu Ay',
        primaryValue: '0',
        primaryUnit: 'yeni anı',
        subtitle: 'Sıradaki anın için hazır',
        visual: HomeInsightVisual.bars,
      );

      final selected = selectHomeInsightForDay(
        eligibleInsights: const [],
        date: DateTime(2026, 5, 21),
        fallback: fallback,
      );

      expect(selected, same(fallback));
    });

    test('rotation seed surfaces every eligible insight', () {
      const insights = [
        HomeInsightCardData(
          kind: HomeInsightKind.thisMonth,
          title: 'Bu Ay',
          primaryValue: '4',
          subtitle: 'Arşivine eklendi',
          visual: HomeInsightVisual.bars,
        ),
        HomeInsightCardData(
          kind: HomeInsightKind.topDestination,
          title: 'En Aktif Şehir',
          primaryValue: 'Ankara',
          subtitle: '2 anı',
          visual: HomeInsightVisual.destination,
        ),
        HomeInsightCardData(
          kind: HomeInsightKind.worldProgress,
          title: 'Dünya İlerlemen',
          primaryValue: '6',
          subtitle: '%3 keşfedildi',
          visual: HomeInsightVisual.world,
        ),
      ];

      final rotations = List.generate(
        insights.length,
        (seed) => selectHomeInsightForRotation(
          eligibleInsights: insights,
          rotationSeed: seed,
          fallback: insights.first,
        ).kind,
      );

      expect(rotations.toSet(), hasLength(insights.length));
    });
  });

  group('selectHomeSuggestion', () {
    test('last place route resumes the City map, not destination detail', () {
      expect(
        homeLastPlaceMapRoute(countryId: 'FR', placeId: 'Paris centre'),
        '/country/FR/destination/Paris%20centre/map',
      );
    });

    test('rotates through every eligible suggestion', () {
      const fallback = HomeSuggestionCardData(
        kind: HomeSuggestionKind.importPrompt,
        title: 'Bugünün Önerisi',
        headline: 'Fotoğraflarından başla',
        subtitle: 'Arşivini haritalı bir anıya dönüştür.',
        ctaLabel: 'Aç',
        visual: HomeSuggestionVisual.import,
        route: '/import',
      );
      const draft = HomeSuggestionCardData(
        kind: HomeSuggestionKind.draft,
        title: 'Anını Tamamla',
        headline: 'Taslağın seni bekliyor',
        subtitle: 'Yarım kalan anına devam et.',
        ctaLabel: 'Aç',
        visual: HomeSuggestionVisual.draft,
      );
      const onThisDay = HomeSuggestionCardData(
        kind: HomeSuggestionKind.onThisDay,
        title: 'Geçmişten Bugüne',
        headline: '1 yıl önce',
        subtitle: 'Kapadokya',
        ctaLabel: 'Aç',
        visual: HomeSuggestionVisual.memory,
        route: '/memory/1',
      );
      const lastPlace = HomeSuggestionCardData(
        kind: HomeSuggestionKind.lastPlace,
        title: 'Son Durak',
        headline: 'Son yere geri dön',
        subtitle: 'Kaldığın yerden devam et.',
        ctaLabel: 'Aç',
        visual: HomeSuggestionVisual.memory,
        route: '/country/TR/destination/ankara/map',
      );
      const travelBook = HomeSuggestionCardData(
        kind: HomeSuggestionKind.travelBook,
        title: 'Kitabın Hazır',
        headline: 'İtalya Turu',
        subtitle: '12 anı kitap için hazır',
        ctaLabel: 'Aç',
        visual: HomeSuggestionVisual.travelBook,
        route: '/trips',
      );

      expect(
        selectHomeSuggestion(
          eligibleSuggestions: const [travelBook, onThisDay, draft],
          rotationSeed: 0,
          fallback: fallback,
        ).kind,
        HomeSuggestionKind.draft,
      );
      expect(
        selectHomeSuggestion(
          eligibleSuggestions: const [travelBook, onThisDay, lastPlace],
          rotationSeed: 0,
          fallback: fallback,
        ).kind,
        HomeSuggestionKind.lastPlace,
      );
      expect(
        selectHomeSuggestion(
          eligibleSuggestions: const [travelBook, onThisDay],
          rotationSeed: 0,
          fallback: fallback,
        ).kind,
        HomeSuggestionKind.onThisDay,
      );
      expect(
        selectHomeSuggestion(
          eligibleSuggestions: const [travelBook],
          rotationSeed: 0,
          fallback: fallback,
        ).kind,
        HomeSuggestionKind.travelBook,
      );

      final rotations = List.generate(
        4,
        (seed) => selectHomeSuggestion(
          eligibleSuggestions: const [
            fallback,
            travelBook,
            onThisDay,
            lastPlace,
          ],
          rotationSeed: seed,
          fallback: fallback,
        ).kind,
      );
      expect(rotations.toSet(), hasLength(4));
    });
  });
}
