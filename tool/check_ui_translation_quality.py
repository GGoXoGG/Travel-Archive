#!/usr/bin/env python3
"""Static release gate for Memory Map's 11-locale product copy.

This complements Flutter gen-l10n: it rejects silent English fallback, duplicate ARB
keys, blank copy, terminology drift, known mistranslation regressions and broken
plural coverage that a syntax-only localization generator can accept.
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
L10N = ROOT / "lib" / "l10n"
LOCALES = ("en", "tr", "de", "fr", "es", "pt", "it", "ru", "ja", "zh", "ko")
# This number changes only when the English source catalog is deliberately
# pruned. It prevents an accidental partial catalog from passing release QA.
MIN_MESSAGE_COUNT = 1378

# Exact English equality is rejected unless the string is deliberately identical in
# the target language (product names, autonyms, standards, format-only values or a
# geo name whose localized spelling is genuinely identical).
# German “Text” names free-form text, including the legacy Quote-keyed pages.
# Do not translate those labels as “Zitat”: the product no longer requires quotes.
INTENTIONAL_ENGLISH_EQUALITY: dict[str, set[str]] = {
    "tr": {"appTitle", "navAtlas", "offlineMapNetworkWifi", "searchQuickChipIstanbul", "searchQuickChipParis", "settingsLanguageChinese", "settingsLanguageJapanese", "settingsLanguageKorean", "statusPropagationChanged", "travelBookSourceDateRangeName"},
    "de": {"aboutVersionBuild", "appTitle", "navAtlas", "poiCategoryMuseum", "poiTypeMuseum", "poiTypePark", "searchQuickChipIstanbul", "searchQuickChipMuseum", "searchQuickChipParis", "settingsLanguageChinese", "settingsLanguageGerman", "settingsLanguageJapanese", "settingsLanguageKorean", "shareMapFormatSection", "statusPropagationChanged", "travelBookEditorLayout", "travelBookSourceDateRangeName", "travelBookStudioCoverColorSand", "travelBookTextSectionTitle", "travelBookTemplateQuote", "travelBookFieldQuote", "travelBookPageKindQuote"},
    "fr": {"aboutVersionBuild", "addMemoryPhotos", "addPoiLatitude", "addPoiLongitude", "appTitle", "backupPhotos", "continentEurope", "countrySurfaceDestinations", "drilldownPhotosTitle", "importMetaPhotos", "memoryDetailNotesSection", "navAtlas", "offlineMapNetworkWifi", "photoAttributionSource", "poiCategoryNaturalSite", "poiPhotosCount", "poiTypeMonument", "poiTypeNature", "quickAddPhotoTitle", "searchQuickChipIstanbul", "searchQuickChipMonument", "searchQuickChipParis", "settingsLanguageChinese", "settingsLanguageFrench", "settingsLanguageJapanese", "settingsLanguageKorean", "shareMapFormatSection", "statsPhotoCountLabel", "statsPhotosCount", "statusPropagationChanged", "trashKindPhoto", "travelBookEditDate", "travelBookEditorPages", "travelBookFieldDate", "travelBookFieldNote", "travelBookPagesTitle", "travelBookPhotoCount", "travelBookPhotos", "travelBookPhotosSectionTitle", "travelBookSourceDateRangeName", "travelBookStudioPage", "travelBookTemplateDuo", "tripPhotoCountLabel"},
    "es": {"appTitle", "continentAsia", "navAtlas", "offlineMapNetworkWifi", "searchQuickChipIstanbul", "searchQuickChipParis", "settingsLanguageChinese", "settingsLanguageJapanese", "settingsLanguageKorean", "settingsLanguageSpanish", "statusPropagationChanged", "travelBookSourceDateRangeName"},
    "pt": {"addPoiLatitude", "addPoiLongitude", "appTitle", "navAtlas", "offlineMapNetworkWifi", "offlineMapProgressPercent", "searchQuickChipIstanbul", "searchQuickChipParis", "settingsLanguageChinese", "settingsLanguageJapanese", "settingsLanguageKorean", "settingsLanguagePortuguese", "statusPropagationChanged", "travelBookEditorLayout", "travelBookSourceDateRangeName", "travelBookTemplateDuo"},
    "it": {"appTitle", "backupDatabase", "backupPasswordLabel", "backupTitle", "continentAfrica", "continentAsia", "continentOceania", "homeBackupTooltip", "navHome", "offlineMapProgressPercent", "photoAttributionFile", "searchQuickChipIstanbul", "settingsBackup", "shareMapFormatPost", "travelBookSourceDateRangeName", "travelBookThemeVintageName"},
    "ru": {"appTitle", "offlineMapProgressPercent", "travelBookSourceDateRangeName"},
    "ja": {"appTitle", "offlineMapNetworkWifi", "offlineMapProgressPercent", "searchQuickChipIstanbul", "searchQuickChipParis", "settingsLanguageChinese", "settingsLanguageJapanese", "settingsLanguageKorean", "statusPropagationChanged"},
    "zh": {"appTitle", "offlineMapNetworkWifi", "offlineMapProgressPercent", "searchQuickChipIstanbul", "searchQuickChipParis", "settingsLanguageChinese", "settingsLanguageKorean", "statusPropagationChanged"},
    "ko": {"appTitle", "offlineMapNetworkWifi", "offlineMapProgressPercent", "searchQuickChipIstanbul", "searchQuickChipParis", "settingsLanguageChinese", "settingsLanguageKorean", "statusPropagationChanged", "travelBookSourceDateRangeName"},
}
# French cognates and ICU count forms are correctly identical to English.
# Keep this explicit per-key list; equality elsewhere still fails closed.
# French "Destinations" is correctly identical to English, including Atlas counts.
INTENTIONAL_ENGLISH_EQUALITY["fr"].add("atlasCountDestinations")
INTENTIONAL_ENGLISH_EQUALITY["fr"].update({
    "aboutSupport", "homeStatDestinationsSubtitle", "homeAtlasMetricDestinations",
    "homeTravelProgressDestinations", "homeWishlistDestinations", "importManualPickerDestinations",
    "searchDestinationsLabel", "statsDestinationsCount", "statsDestinationCountLabel",
    "statsTopDestinationsTab", "destinationTitleFallback", "galleryFilterDestination",
    "geographicInfoGuideTitle", "geographicInfoDestinationTitle", "geographicInfoDestinationLabel",
    "atlasCountryMetricDestinations", "archivePhotoCount",
})


# These target strings previously looked translated but communicated the wrong
# concept. Pin them so a later bulk-sync cannot reintroduce those regressions.
SEMANTIC_EXPECTATIONS: dict[tuple[str, str], str] = {
    # Canonical user-facing name of the generated editorial trip book.
    # This is a localized product concept, not an English-only brand.
    ("en", "travelBookPreviewTitle"): "Travel book",
    ("tr", "travelBookPreviewTitle"): "Seyahat kitabı",
    ("de", "travelBookPreviewTitle"): "Reisebuch",
    ("fr", "travelBookPreviewTitle"): "Carnet de voyage",
    ("es", "travelBookPreviewTitle"): "Libro de viaje",
    ("pt", "travelBookPreviewTitle"): "Livro de viagem",
    ("it", "travelBookPreviewTitle"): "Libro di viaggio",
    ("ru", "travelBookPreviewTitle"): "Книга путешествия",
    ("ja", "travelBookPreviewTitle"): "旅行ブック",
    ("zh", "travelBookPreviewTitle"): "旅行书",
    ("ko", "travelBookPreviewTitle"): "여행 기록집",
    ("en", "homeTravelBooksTitle"): "Travel Books",
    ("tr", "homeTravelBooksTitle"): "Seyahat kitapları",
    ("de", "homeTravelBooksTitle"): "Reisebücher",
    ("fr", "homeTravelBooksTitle"): "Carnets de voyage",
    ("es", "homeTravelBooksTitle"): "Libros de viaje",
    ("pt", "homeTravelBooksTitle"): "Livros de viagem",
    ("it", "homeTravelBooksTitle"): "Libri di viaggio",
    ("ru", "homeTravelBooksTitle"): "Книги путешествий",
    ("ja", "homeTravelBooksTitle"): "旅行記",
    ("zh", "homeTravelBooksTitle"): "旅行纪念册",
    ("ko", "homeTravelBooksTitle"): "여행 기록집",
    ("zh", "travelBookWizardCoverAuto"): "自动",
    ("zh", "travelBookThemeVintageName"): "复古",
    ("zh", "travelBookManualTag"): "自定义",
    ("zh", "travelBookTemplateDuo"): "双图",
    ("zh", "travelBookTemplateQuad"): "四宫格",
    ("ko", "travelBookThemeVintageName"): "빈티지",
    ("ko", "travelBookTemplateDuo"): "2분할",
    ("ko", "travelBookTemplateQuad"): "4분할",
    ("de", "travelBookManualTag"): "Eigene Seite",
    ("es", "travelBookTemplateQuad"): "Cuadrícula 4",
    ("pt", "travelBookTemplateQuad"): "Grade 4",
    ("ja", "travelBookTemplateDuo"): "2分割",
    ("ja", "travelBookTemplateQuad"): "4分割",
    ("de", "travelBookEditorTitle"): "Reisebuch bearbeiten",
    ("ja", "travelBookEditorTitle"): "旅行ブックを編集",
    ("zh", "travelBookEditorTitle"): "编辑旅行书",
    ("ko", "travelBookEditorTitle"): "여행 기록집 편집",
}

TERMINOLOGY_BANS: dict[str, tuple[str, ...]] = {
    # Travel Book is a concept, not an English-only brand in localized UI.
    "tr": ("Travel Book", "Gezi kitabı", "gezi kitabı"),
    "de": ("Travel Book",),
    "fr": ("Travel Book",),
    "es": ("Travel Book",),
    "pt": ("Travel Book",),
    "it": ("Travel Book",),
    "ru": ("Travel Book",),
    "ja": ("Travel Book", "トラベルブック", "旅行ブック", "旅の本"),
    "zh": ("Travel Book", "旅游书", "旅行书", "旅行手册", "旅行册"),
    "ko": ("Travel Book", "여행 책", "여행 도서", "여행 책자", "여행서"),
}

# Reviewed native-language product copy is not an English fallback. The current
# tour/editor and PDF editorial copy use localized variants. Preserve that copy
# instead of forcing retired UI wording to satisfy a blanket substring ban.
# Exceptions are scoped to the existing key AND exact term; other leakage fails.
REVIEWED_TERMINOLOGY_VARIANTS = {
    ('ja', 'aboutHeroBody'): '旅の本',
    ('ja', 'tripCreateBook'): '旅行ブック',
    ('ja', 'travelBookPreviewTitle'): '旅行ブック',
    ('ja', 'travelBookLoading'): '旅行ブック',
    ('ja', 'travelBookCreateTitle'): '旅行ブック',
    ('ja', 'travelBookUnavailableTitle'): '旅行ブック',
    ('ja', 'travelBookEditorTitle'): '旅行ブック',
    ('ja', 'travelBookMovedToTrash'): '旅行ブック',
    ('ja', 'travelBookSourcePickerTitle'): '旅行ブック',
    ('ja', 'tourReliveBody'): 'トラベルブック',
    ('ja', 'tourBookLabel'): 'トラベルブック',
    ('zh', 'aboutHeroBody'): '旅行书',
    ('zh', 'tripCreateBook'): '旅行书',
    ('zh', 'travelBookPreviewTitle'): '旅行书',
    ('zh', 'travelBookLoading'): '旅行书',
    ('zh', 'travelBookCreateTitle'): '旅行书',
    ('zh', 'travelBookUnavailableTitle'): '旅行书',
    ('zh', 'travelBookWizardChooseMemoriesSubtitle'): '旅行书',
    ('zh', 'travelBookWizardAllIncludedSubtitle'): '旅行书',
    ('zh', 'travelBookWizardNoPhotosSubtitle'): '旅行书',
    ('zh', 'travelBookWizardCreateBook'): '旅行书',
    ('zh', 'travelBookEditorTitle'): '旅行书',
    ('zh', 'travelBookMovedToTrash'): '旅行书',
    ('zh', 'travelBookSourcePickerTitle'): '旅行书',
    ('zh', 'travelBookSourceDestinationSubtitle'): '旅行书',
    ('zh', 'travelBookSourceNoDestinationsMessage'): '旅行书',
    ('zh', 'tourReliveBody'): '旅行书',
    ('zh', 'tourBookLabel'): '旅行书',
    ('ko', 'aboutHeroBody'): '여행 책',
    ('ko', 'tourReliveBody'): '여행 책',
    ('ko', 'tourBookLabel'): '여행 책',
}

# Languages with simple singular/plural morphology must not silently regress to a
# one-form English source count message. Italian is handled selectively because
# nouns such as "foto" and "città" are invariant across singular/plural.
FULL_SOURCE_PLURAL_PARITY = ("de", "fr", "es", "pt")
# Turkish uses a direct, singular "sen" product voice throughout the app.
# Keep the old polite/plural imperative register from silently returning in
# user-facing copy after bulk translation or sync work.
TURKISH_REGISTER_BANS = (
    "lütfen",
    "değilsiniz",
    "dışındasınız",
    "konumunuz",
    "verileriniz",
    "galeriniz",
    "ekleyin",
    "seçin",
    "belirleyin",
    "kullanın",
    "dokunun",
    "kapatın",
    "bağlanın",
    "onaylayın",
    "kontrol edin",
    "yeniden deneyin",
    "izin verin",
    "ekleyebilirsiniz",
)

ITALIAN_REQUIRED_PLURAL = {
    "backupRestoreSummary", "homeNearbyCountSubtitle",
    "homeSuggestionTravelBookSubtitle",
    "homeWishlistDestinations", "homeWishlistMoreDestinations",
    "importPhotosSelectedLabel", "importMissingLocations", "importUnsupportedItems",
    "importGroupPhotoCount", "importDuplicatesSkipped", "importFailedItems", "poiPhotosCount",
    "searchPlaceAddedWithCount", "searchVisitedCountriesCount", "statsDayCountLabel",
    "statsMemoryCountLabel", "statsPlaceCountLabel", "travelMapPlacesCount",
    "travelMapPoisLoaded", "travelMapNewPlacesFound", "backupMemoryCount",
    "offlineMapTileCount", "offlineMapDownloadsCount", "trashDeleteSelectedTitle",
    "trashEmptyConfirmTitle", "trashDeletedCount", "trashItemCount", "trashDaysRemaining",
    "travelBookSourceSelectedMemoriesName",
}


def fail(message: str) -> None:
    print(f"FAIL: {message}", file=sys.stderr)
    raise SystemExit(1)


def load_no_duplicates(path: Path) -> dict[str, object]:
    def hook(pairs: list[tuple[str, object]]) -> dict[str, object]:
        result: dict[str, object] = {}
        for key, value in pairs:
            if key in result:
                fail(f"duplicate JSON/ARB key {key!r} in {path.relative_to(ROOT)}")
            result[key] = value
        return result

    try:
        return json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=hook)
    except json.JSONDecodeError as error:
        fail(f"invalid JSON in {path.relative_to(ROOT)}: {error}")


def messages(arb: dict[str, object]) -> dict[str, str]:
    return {
        key: value
        for key, value in arb.items()
        if not key.startswith("@") and isinstance(value, str)
    }


def main() -> None:
    expected_files = {f"app_{locale}.arb" for locale in LOCALES}
    actual_files = {path.name for path in L10N.glob("app_*.arb") if re.fullmatch(r"app_[a-z]{2}\.arb", path.name)}
    if actual_files != expected_files:
        fail(f"locale ARB set mismatch: expected {sorted(expected_files)}, got {sorted(actual_files)}")

    arbs = {locale: load_no_duplicates(L10N / f"app_{locale}.arb") for locale in LOCALES}
    by_locale = {locale: messages(arb) for locale, arb in arbs.items()}
    source_keys = set(by_locale["en"])
    if len(source_keys) < MIN_MESSAGE_COUNT:
        fail(f"English message inventory shrank to {len(source_keys)} (< {MIN_MESSAGE_COUNT})")

    for locale in LOCALES:
        declared = arbs[locale].get("@@locale")
        if declared != locale:
            fail(f"app_{locale}.arb declares @@locale={declared!r}")
        locale_keys = set(by_locale[locale])
        if locale_keys != source_keys:
            missing = sorted(source_keys - locale_keys)[:8]
            extra = sorted(locale_keys - source_keys)[:8]
            fail(f"{locale} key parity mismatch; missing={missing}, extra={extra}")
        for key, value in by_locale[locale].items():
            if not value.strip():
                fail(f"blank user-visible message: {locale}.{key}")
            if value.strip() == key:
                fail(f"raw localization key used as copy: {locale}.{key}")
            if re.search(r"\b(?:TODO|FIXME|TBD)\b", value) or re.search(r"lorem ipsum", value, re.IGNORECASE):
                fail(f"developer placeholder leaked into {locale}.{key}: {value!r}")

    source = by_locale["en"]
    for locale in LOCALES[1:]:
        intentional = INTENTIONAL_ENGLISH_EQUALITY[locale]
        same = {key for key, value in by_locale[locale].items() if value == source[key]}
        unexpected = sorted(same - intentional)
        stale_allowlist = sorted(intentional - same)
        if unexpected:
            fail(f"unreviewed exact-English copy in {locale}: {unexpected}")
        if stale_allowlist:
            fail(f"stale exact-English allowlist in {locale}; review/remove: {stale_allowlist}")

    if "poiStatusUpdated" in source_keys:
        fail("obsolete generic poiStatusUpdated feedback key returned")

    for (locale, key), expected in SEMANTIC_EXPECTATIONS.items():
        actual = by_locale[locale].get(key)
        if actual != expected:
            fail(f"semantic regression {locale}.{key}: expected {expected!r}, got {actual!r}")

    for locale, banned_terms in TERMINOLOGY_BANS.items():
        for key, value in by_locale[locale].items():
            for term in banned_terms:
                if term in value and REVIEWED_TERMINOLOGY_VARIANTS.get((locale, key)) != term:
                    fail(f"terminology drift in {locale}.{key}: banned {term!r} in {value!r}")

    for key, value in by_locale["tr"].items():
        for term in TURKISH_REGISTER_BANS:
            if re.search(rf"(?<![\w]){re.escape(term)}(?![\w])", value, re.IGNORECASE):
                fail(f"Turkish product-voice regression in tr.{key}: {term!r} in {value!r}")

    english_plural_keys = {
        key for key, value in source.items() if "{count, plural," in value
    }
    for locale in FULL_SOURCE_PLURAL_PARITY:
        missing_plural = sorted(
            key for key in english_plural_keys if "{count, plural," not in by_locale[locale][key]
        )
        if missing_plural:
            fail(f"{locale} lost count inflection for: {missing_plural}")

    # This sentence uses invariant plural "luoghi" in a multi-location-only
    # suggestion; it has no singular UI branch. Validate the count placeholder.
    if '{count}' not in by_locale['it']['importMultipleGpsSuggestions']:
        fail('Italian multi-location suggestion lost its count')
    missing_it = sorted(
        key for key in ITALIAN_REQUIRED_PLURAL if "{count, plural," not in by_locale["it"][key]
    )
    if missing_it:
        fail(f"Italian count morphology regressed for: {missing_it}")

    for key, value in by_locale["ru"].items():
        if "{count, plural," not in value:
            continue
        missing_categories = [
            category
            for category in ("one", "few", "many", "other")
            if not re.search(rf"(?<![A-Za-z]){category}\s*\{{", value)
        ]
        if missing_categories:
            fail(f"Russian plural {key} misses CLDR categories {missing_categories}: {value!r}")

    print(
        "PASS: UI translation quality "
        f"({len(LOCALES)} locales, {len(source_keys)} messages/locale; "
        "no blanks, unreviewed English fallback, terminology drift or plural regressions)"
    )


if __name__ == "__main__":
    main()
