#!/usr/bin/env python3
"""Static release contracts for UI semantics/localization-sensitive source paths.

This is intentionally narrow and dependency-free. It catches regressions that ARB
parity alone cannot see: model-level English fallbacks, bypassed localized geo
names, unlabeled high-value icon controls, and known fixed-layout workarounds.
"""
from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ERRORS: list[str] = []


def text(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


def require(rel: str, needle: str, why: str) -> None:
    if needle not in text(rel):
        ERRORS.append(f"{rel}: missing contract: {why}")


def forbid(rel: str, needle: str, why: str) -> None:
    if needle in text(rel):
        ERRORS.append(f"{rel}: forbidden regression: {why}")


def main() -> int:
    # 2026 semantic-design-system authorities. These checks are intentionally
    # structural while legacy callsites migrate phase by phase.
    require(
        "lib/core/widgets/app_screen_header.dart",
        "class AppTopBar",
        "route chrome must stay separate from content intro",
    )
    require(
        "lib/core/widgets/app_screen_header.dart",
        "class AppContentIntro",
        "content intro semantic primitive",
    )
    require(
        "lib/core/widgets/app_search_field.dart",
        "enum AppSearchFieldVariant { page, inline, sheet, map }",
        "single semantic search family",
    )
    require(
        "lib/core/widgets/app_state_widgets.dart",
        "enum AppStateViewVariant { page, inline, sheet, mapOverlay }",
        "single semantic state family",
    )
    require(
        "lib/app/design/app_window_class.dart",
        "enum AppWidthClass { compact, medium, expanded, large, extraLarge }",
        "five reviewed adaptive width classes",
    )
    require(
        "lib/app/navigation/app_destination_registry.dart",
        "class AppDestinationRegistry",
        "explicit production destination ontology",
    )
    require(
        "lib/core/widgets/app_adaptive_modal.dart",
        "resolveAppAdaptiveModalSpec",
        "semantic modal presentation resolver",
    )
    require(
        "lib/core/widgets/geo_entity_top_bar.dart",
        "class GeoEntityTitleCollapseController",
        "shared Country City POI title-collapse authority",
    )
    require(
        "lib/features/geographic_info/presentation/geographic_information_screen.dart",
        "geographicInfoEntityGuideTitle(title)",
        "localized entity-specific Guide chrome",
    )
    require(
        "lib/features/home/presentation/memory_feed_screen.dart",
        "title: l10n.memoriesFeedActionTitle",
        "Archive memory child uses the canonical Memories destination name",
    )
    forbid(
        "lib/features/home/presentation/memory_feed_screen.dart",
        "l10n.memoryFeedTitle",
        "legacy feed terminology as a destination title",
    )
    forbid(
        "lib/app/navigation/app_route_contract.dart",
        "fallbackLocation = '/home'",
        "silent Home fallback outside the destination registry",
    )
    forbid(
        "lib/features/travel_place/presentation/map/travel_place_map_basics.dart",
        "poiExpanded",
        "fourth City disclosure state",
    )
    forbid(
        "lib/features/travel_place/presentation/map/travel_place_map_chrome.dart",
        "onMore",
        "dead selected-POI expansion callback",
    )

    # Every user-visible locale variant belongs in ARB. Hand-written language
    # maps silently fell back to English for newly exposed locales in the past.
    forbid(
        "lib/l10n/app_localizations.dart",
        "_patch50(",
        "hand-written localization map outside the 11-locale ARB catalog",
    )

    # Domain/services must not manufacture visible English copy. Presentation
    # decides the localized fallback.
    for rel in [
        "lib/core/services/memory_feed_service.dart",
        "lib/core/services/stat_drilldown_service.dart",
        "lib/features/travel_book_v2/application/travel_book_source_service.dart",
    ]:
        forbid(rel, "?? 'Memory'", "model-level English Memory fallback")
        forbid(rel, "return 'Memory';", "model-level English Memory fallback")
        forbid(rel, "fallbackTitle = 'Memory'", "model-level English Memory fallback")

    # Photo selection regression target: localized system album, state-aware
    # permission helper, and compact selected count must remain present.
    photo = "lib/features/import/presentation/import_memories_screen.dart"
    require(photo, "_albums[index].isAll", "system all/recent album localization")
    require(photo, "context.l10n.importRecentAlbum", "localized system all/recent album label")
    require(photo, "if (_hasLimitedPhotoAccess)", "permission helper only when access is limited")
    require(photo, "context.l10n.importPhotosSelected(_selectedAssets.length)", "localized/plural-aware selected-photo status")
    forbid(photo, "Text('Recent')", "hardcoded Recent label")

    # POI relationship UI must project the persisted independent state rather
    # than collapse everything into a single effective status.
    poi = "lib/features/poi/presentation/poi_screen.dart"
    require(poi, "poiRelationshipStateProvider(poi.id)", "persisted independent relationships")
    for relationship in ("visited", "wishlist", "planned"):
        require(poi, f"selected: relationships?.{relationship} ?? false", f"independent {relationship} selection")
        forbid(poi, f"selected: poi.status == '{relationship}'", "effective status must not drive a relationship toggle")
    require(poi, "result.value.previouslySelected", "feedback uses transaction-captured selection")
    forbid(poi, "poi.status == newStatus", "effective status cannot describe the previous relationship")
    forbid(poi, "poiStatusUpdated", "generic status-updated feedback")

    # High-risk text must reflow, never be silenced by scale-down.
    critical = "lib/app/critical_operation_overlay.dart"
    forbid(critical, "FittedBox(", "critical operation text scale-down")
    onboarding = "lib/features/onboarding/presentation/onboarding_screen.dart"
    # Actual hit targets/reflow are covered by onboarding touch-target widget
    # tests. A particular BoxConstraints spelling or 56px style is not the invariant.
    require(onboarding, "return FilledButton(", "Material onboarding primary action")
    require(onboarding, "return OutlinedButton(", "Material onboarding secondary action")
    forbid(onboarding, "Icons.arrow_forward", "redundant directional CTA arrow")

    # Locale-aware presentation for stale/snapshot geographic labels.
    require("lib/core/services/localized_content_service.dart", "countryDisplayNameByCode", "central country display resolver")
    require("lib/core/geography/vnext/geo_locale_name_resolver.dart", "GeoLocaleNameResolver", "detached content-locale geo resolver")
    require("lib/features/travel_book_v2/application/travel_book_source_service.dart", "TravelBookCountryLocalization.countryDisplayName", "Travel Book content-locale geo projection")

    # Production feature UI should not introduce direct English Text literals.
    # Debug tooling is intentionally excluded.
    literal = re.compile(r"\b(?:Text|SelectableText)\s*\(\s*(?:const\s+)?['\"]([A-Za-z][^'\"\\]*)['\"]")
    for path in (ROOT / "lib/features").rglob("*.dart"):
        if "/debug/" in path.as_posix():
            continue
        src = path.read_text(encoding="utf-8", errors="ignore")
        for match in literal.finditer(src):
            value = match.group(1)
            if value in {"Memory Map", "MM", "Aa  Memory Map"}:
                continue  # product brand / intentional monogram
            line = src.count("\n", 0, match.start()) + 1
            ERRORS.append(f"{path.relative_to(ROOT)}:{line}: direct user-visible text literal {value!r}")

    # Technical exception strings must not be dumped directly to feature UI.
    raw_error = re.compile(r"\bText\s*\(\s*['\"]?\$e\b")
    for path in (ROOT / "lib/features").rglob("*.dart"):
        if "/debug/" in path.as_posix():
            continue
        src = path.read_text(encoding="utf-8", errors="ignore")
        if raw_error.search(src):
            ERRORS.append(f"{path.relative_to(ROOT)}: raw exception is rendered to users")

    if ERRORS:
        print("FAIL: UI source contracts")
        for err in ERRORS:
            print(f" - {err}")
        return 1
    print("PASS: UI source contracts (photo selection, POI semantics, geo localization, adaptive text, no model English fallbacks)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
