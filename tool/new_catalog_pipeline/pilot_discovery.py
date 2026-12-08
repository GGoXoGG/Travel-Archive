#!/usr/bin/env python3
"""
Wikidata POI discovery for sample destinations
==============================================
Wikidata-first POI discovery for 10 pilot destinations.

Strategy:
  1. Use destination QID to find POIs via admin hierarchy (P131*)
  2. Use has-part / located-in (P361, P276, P527) for parks/islands
  3. Fetch labels in all 11 languages from Wikidata
  4. NO machine translation — only attested names
  5. Score and rank by sitelinks + category

11 Languages: en, tr, de, fr, es, it, pt, ru, ja, ko, zh
"""

import json
import os
import sys
import time
import urllib.parse
import urllib.request
from collections import defaultdict

# Add parent to path for taxonomy import
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from poi_taxonomy import (
    POI_CATEGORIES, QID_TO_CATEGORY, ALL_POI_CLASS_QIDS,
    NOISE_CLASSES, SUPPORTED_LOCALES, get_sparql_values_clause,
)

# ── Config ──
WIKIDATA_SPARQL = "https://query.wikidata.org/sparql"
WIKIDATA_API = "https://www.wikidata.org/w/api.php"
USER_AGENT = "MemoryMapPOIPipeline/2.0 (research; contact: memorymap@example.com)"
SPARQL_DELAY_S = 2.0  # courtesy delay between SPARQL requests
API_DELAY_S = 0.5     # delay between REST API calls
WBGETENTITIES_BATCH = 50

# ── Pilot Destinations ──
PILOT_DESTINATIONS = [
    {
        "key": "tr:istanbul",
        "name": "Istanbul",
        "qid": "Q406",
        "type": "city",
        "country": "TR",
        "lat": 41.0082,
        "lon": 28.9784,
        "strategy": "admin_hierarchy",
    },
    {
        "key": "fr:paris",
        "name": "Paris",
        "qid": "Q90",
        "type": "city",
        "country": "FR",
        "lat": 48.8566,
        "lon": 2.3522,
        "strategy": "admin_hierarchy",
    },
    {
        "key": "ru:suzdal",
        "name": "Suzdal",
        "qid": "Q15757",
        "type": "town",
        "country": "RU",
        "lat": 56.4198,
        "lon": 40.4495,
        "strategy": "admin_hierarchy",
    },
    {
        "key": "tr:safranbolu",
        "name": "Safranbolu",
        "qid": "Q207535",
        "type": "town",
        "country": "TR",
        "lat": 41.2539,
        "lon": 32.6926,
        "strategy": "admin_hierarchy",
    },
    {
        "key": "tr:goreme",
        "name": "Göreme",
        "qid": "Q918321",
        "type": "town",
        "country": "TR",
        "lat": 38.6431,
        "lon": 34.8283,
        "strategy": "admin_hierarchy",
    },
    {
        "key": "tz:serengeti-national-park",
        "name": "Serengeti National Park",
        "qid": "Q11812902",
        "type": "national_park",
        "country": "TZ",
        "lat": -2.3333,
        "lon": 34.8333,
        "strategy": "entity_relations",
    },
    {
        "key": "ec:galapagos-islands",
        "name": "Galápagos Islands",
        "qid": "Q38095",
        "type": "island_group",
        "country": "EC",
        "lat": -0.8293,
        "lon": -90.9821,
        "strategy": "entity_relations",
    },
    {
        "key": "gr:santorini",
        "name": "Santorini",
        "qid": "Q173122",
        "type": "island",
        "country": "GR",
        "lat": 36.3932,
        "lon": 25.4615,
        "strategy": "admin_hierarchy",
    },
    {
        "key": "tr:cappadocia",
        "name": "Cappadocia",
        "qid": "Q81862",
        "type": "natural_region",
        "country": "TR",
        "lat": 38.6587,
        "lon": 34.8530,
        "strategy": "entity_relations",
    },
    {
        "key": "jp:tokyo",
        "name": "Tokyo",
        "qid": "Q1490",
        "type": "city",
        "country": "JP",
        "lat": 35.6762,
        "lon": 139.6503,
        "strategy": "admin_hierarchy",
    },
]


def sparql_query(query, retries=3):
    """Execute a SPARQL query against Wikidata with retry logic."""
    params = urllib.parse.urlencode({"query": query, "format": "json"})
    url = f"{WIKIDATA_SPARQL}?{params}"
    headers = {
        "User-Agent": USER_AGENT,
        "Accept": "application/sparql-results+json",
    }

    for attempt in range(retries):
        try:
            req = urllib.request.Request(url, headers=headers)
            with urllib.request.urlopen(req, timeout=60) as resp:
                data = json.loads(resp.read())
                return data.get("results", {}).get("bindings", [])
        except urllib.error.HTTPError as e:
            if e.code == 429:
                wait = (attempt + 1) * 30
                print(f"    ⏳ Rate limited, waiting {wait}s...")
                time.sleep(wait)
            elif e.code == 500:
                wait = (attempt + 1) * 10
                print(f"    ⚠️ Server error, retrying in {wait}s...")
                time.sleep(wait)
            else:
                print(f"    ❌ HTTP {e.code}: {e.reason}")
                if attempt == retries - 1:
                    return []
                time.sleep(5)
        except Exception as e:
            print(f"    ❌ Error: {e}")
            if attempt == retries - 1:
                return []
            time.sleep(5)
    return []


def wikidata_api_get_entities(qids, props="labels|sitelinks"):
    """Batch fetch entity data via Wikidata REST API."""
    results = {}
    batches = [qids[i:i+WBGETENTITIES_BATCH] for i in range(0, len(qids), WBGETENTITIES_BATCH)]

    for batch in batches:
        params = {
            "action": "wbgetentities",
            "ids": "|".join(batch),
            "props": props,
            "format": "json",
            "languages": "|".join(SUPPORTED_LOCALES),
        }
        url = f"{WIKIDATA_API}?{urllib.parse.urlencode(params)}"
        headers = {"User-Agent": USER_AGENT}

        try:
            req = urllib.request.Request(url, headers=headers)
            with urllib.request.urlopen(req, timeout=30) as resp:
                data = json.loads(resp.read())
                entities = data.get("entities", {})
                results.update(entities)
        except Exception as e:
            print(f"    ❌ API error: {e}")

        time.sleep(API_DELAY_S)

    return results


def discover_pois_admin_hierarchy(dest):
    """Strategy A: Find POIs via Wikidata admin hierarchy (P131*)."""
    qid = dest["qid"]
    name = dest["name"]
    print(f"  📍 SPARQL admin hierarchy for {name} ({qid})...")

    # Build VALUES clause with POI class QIDs
    # Use P31/P279* to catch subclasses
    query = f"""
SELECT DISTINCT ?item ?itemLabel ?coord
       (GROUP_CONCAT(DISTINCT ?classQid; SEPARATOR=",") AS ?classes)
WHERE {{
  ?item wdt:P131* wd:{qid} .
  ?item wdt:P625 ?coord .
  ?item wdt:P31 ?class .
  BIND(REPLACE(STR(?class), "http://www.wikidata.org/entity/", "") AS ?classQid)

  # Exclude noise
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q5 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q3914 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q16917 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q11707 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q27686 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q13402009 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q55488 }}

  SERVICE wikibase:label {{ bd:serviceParam wikibase:language "en" }}
}}
GROUP BY ?item ?itemLabel ?coord
LIMIT 500
"""

    time.sleep(SPARQL_DELAY_S)
    results = sparql_query(query)
    print(f"    → Raw results: {len(results)}")
    return results


def discover_pois_entity_relations(dest):
    """Strategy B: Find POIs via entity relations (P361, P276, P527)."""
    qid = dest["qid"]
    name = dest["name"]
    print(f"  🔗 SPARQL entity relations for {name} ({qid})...")

    query = f"""
SELECT DISTINCT ?item ?itemLabel ?coord
       (GROUP_CONCAT(DISTINCT ?classQid; SEPARATOR=",") AS ?classes)
WHERE {{
  {{
    ?item wdt:P131* wd:{qid} .
  }} UNION {{
    ?item wdt:P361 wd:{qid} .
  }} UNION {{
    ?item wdt:P276 wd:{qid} .
  }} UNION {{
    wd:{qid} wdt:P527 ?item .
  }} UNION {{
    ?item wdt:P361 ?parent .
    ?parent wdt:P361 wd:{qid} .
  }}
  ?item wdt:P625 ?coord .
  ?item wdt:P31 ?class .
  BIND(REPLACE(STR(?class), "http://www.wikidata.org/entity/", "") AS ?classQid)

  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q5 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q3914 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q16917 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q11707 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q27686 }}

  SERVICE wikibase:label {{ bd:serviceParam wikibase:language "en" }}
}}
GROUP BY ?item ?itemLabel ?coord
LIMIT 500
"""

    time.sleep(SPARQL_DELAY_S)
    results = sparql_query(query)
    print(f"    → Raw results: {len(results)}")
    return results


def parse_sparql_results(raw_results):
    """Parse SPARQL results into structured POI candidates."""
    pois = []
    seen_qids = set()

    for r in raw_results:
        qid = r["item"]["value"].split("/")[-1]
        if qid in seen_qids:
            continue
        seen_qids.add(qid)

        label = r.get("itemLabel", {}).get("value", "")
        # Skip if label is just the QID (unresolved)
        if label.startswith("Q") and label[1:].isdigit():
            continue

        # Parse coordinates
        coord_str = r.get("coord", {}).get("value", "")
        lat, lon = 0.0, 0.0
        if coord_str.startswith("Point("):
            parts = coord_str.replace("Point(", "").replace(")", "").split()
            try:
                lon, lat = float(parts[0]), float(parts[1])
            except (ValueError, IndexError):
                continue

        # Parse classes
        classes_str = r.get("classes", {}).get("value", "")
        class_qids = [c.strip() for c in classes_str.split(",") if c.strip()]

        # Determine category from classes
        best_category = None
        best_score = 0
        for cqid in class_qids:
            if cqid in QID_TO_CATEGORY:
                cat = QID_TO_CATEGORY[cqid]
                if cat["base_score"] > best_score:
                    best_score = cat["base_score"]
                    best_category = cat

        # Skip if no recognized category
        if not best_category:
            continue

        pois.append({
            "qid": qid,
            "label_en": label,
            "lat": lat,
            "lon": lon,
            "class_qids": class_qids,
            "category": best_category["display_key"],
            "category_key": best_category["category_key"],
            "base_score": best_category["base_score"],
            "icon": best_category["icon"],
        })

    return pois


def fetch_sitelinks_count(qids):
    """Fetch sitelinks count for a batch of QIDs."""
    if not qids:
        return {}

    print(f"    📊 Fetching sitelinks for {len(qids)} POIs...")
    entities = wikidata_api_get_entities(qids, props="sitelinks")

    counts = {}
    for qid, entity in entities.items():
        sitelinks = entity.get("sitelinks", {})
        counts[qid] = len(sitelinks)

    return counts


def fetch_labels_11_languages(qids):
    """Fetch labels in all 11 languages from Wikidata."""
    if not qids:
        return {}

    print(f"    🌍 Fetching labels in 11 languages for {len(qids)} POIs...")
    entities = wikidata_api_get_entities(qids, props="labels|aliases")

    all_labels = {}
    for qid, entity in entities.items():
        labels = entity.get("labels", {})
        aliases = entity.get("aliases", {})

        poi_labels = {}
        for locale in SUPPORTED_LOCALES:
            name = None
            # 1. Try direct label
            if locale in labels:
                name = labels[locale].get("value")
            # 2. Try aliases
            if not name and locale in aliases:
                alias_list = aliases[locale]
                if alias_list:
                    name = alias_list[0].get("value")

            if name:
                poi_labels[locale] = name

        all_labels[qid] = poi_labels

    return all_labels


def score_and_rank(pois, sitelinks, dest):
    """Score POIs and produce final ranking."""
    for poi in pois:
        qid = poi["qid"]
        sl_count = sitelinks.get(qid, 0)
        poi["sitelinks"] = sl_count

        # Final score = base_category_score + sitelinks_bonus
        # Sitelinks bonus: log-scale, capped
        import math
        sl_bonus = min(math.log2(sl_count + 1) * 5, 35) if sl_count > 0 else 0

        poi["final_score"] = poi["base_score"] + sl_bonus
        poi["quality_tier"] = (
            "iconic" if sl_count >= 30 else
            "notable" if sl_count >= 10 else
            "known" if sl_count >= 3 else
            "minor" if sl_count >= 1 else
            "unverified"
        )

    # Sort by final_score descending, then sitelinks, then label
    pois.sort(key=lambda p: (-p["final_score"], -p["sitelinks"], p["label_en"]))

    # Assign rank
    for i, poi in enumerate(pois):
        poi["rank"] = i + 1

    return pois


def print_results(dest, pois, labels):
    """Print formatted results for a destination."""
    print(f"\n{'='*80}")
    print(f"  {dest['name']} ({dest['qid']}) — {dest['type']} — {dest['country']}")
    print(f"  Strategy: {dest['strategy']}")
    print(f"  Total POIs found: {len(pois)}")

    if not pois:
        print(f"  ⚠️  No POIs found!")
        print(f"{'='*80}")
        return

    # Category distribution
    cat_counts = defaultdict(int)
    for p in pois:
        cat_counts[p["category"]] += 1

    print(f"\n  Category distribution:")
    for cat, cnt in sorted(cat_counts.items(), key=lambda x: -x[1]):
        print(f"    {cnt:3d} × {cat}")

    # Quality tier distribution
    tier_counts = defaultdict(int)
    for p in pois:
        tier_counts[p["quality_tier"]] += 1
    print(f"\n  Quality tiers:")
    for tier in ["iconic", "notable", "known", "minor", "unverified"]:
        if tier in tier_counts:
            print(f"    {tier_counts[tier]:3d} × {tier}")

    # Top 20 POIs
    print(f"\n  Top 20 POIs:")
    print(f"  {'#':>3s}  {'Score':>5s}  {'SL':>3s}  {'Tier':>10s}  {'Category':>18s}  {'QID':>10s}  Name (en)")
    print(f"  {'─'*3}  {'─'*5}  {'─'*3}  {'─'*10}  {'─'*18}  {'─'*10}  {'─'*30}")

    for poi in pois[:20]:
        qid = poi["qid"]
        poi_labels = labels.get(qid, {})
        lang_count = len(poi_labels)

        print(f"  {poi['rank']:3d}  {poi['final_score']:5.1f}  {poi['sitelinks']:3d}  "
              f"{poi['quality_tier']:>10s}  {poi['icon']} {poi['category']:>15s}  "
              f"{qid:>10s}  {poi['label_en']}")

        # Show language coverage for top 5
        if poi["rank"] <= 5:
            lang_str = "    Languages: "
            for loc in SUPPORTED_LOCALES:
                if loc in poi_labels:
                    lang_str += f"✅{loc} "
                else:
                    lang_str += f"❌{loc} "
            lang_str += f" ({lang_count}/11)"
            print(lang_str)

    # Language coverage stats
    total_labels = 0
    possible_labels = len(pois) * len(SUPPORTED_LOCALES)
    locale_coverage = {loc: 0 for loc in SUPPORTED_LOCALES}

    for poi in pois:
        qid = poi["qid"]
        poi_labels = labels.get(qid, {})
        for loc in SUPPORTED_LOCALES:
            if loc in poi_labels:
                locale_coverage[loc] += 1
                total_labels += 1

    print(f"\n  Language coverage ({len(pois)} POIs × 11 languages = {possible_labels} slots):")
    print(f"  Filled: {total_labels}/{possible_labels} ({total_labels*100/possible_labels:.1f}%)")
    for loc in SUPPORTED_LOCALES:
        cnt = locale_coverage[loc]
        pct = cnt * 100 / len(pois)
        bar = "█" * int(pct / 5) + "░" * (20 - int(pct / 5))
        print(f"    {loc}: {bar} {cnt:3d}/{len(pois)} ({pct:.0f}%)")

    print(f"{'='*80}")


def save_results(all_results, output_path):
    """Save all results to JSON for later processing."""
    # Convert to serializable format
    output = {
        "pilot_version": "1.0",
        "timestamp": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "languages": SUPPORTED_LOCALES,
        "category_count": len(POI_CATEGORIES),
        "destinations": [],
    }

    for dest, pois, labels in all_results:
        dest_data = {
            "destination": dest,
            "poi_count": len(pois),
            "pois": [],
        }

        for poi in pois:
            qid = poi["qid"]
            poi_labels = labels.get(qid, {})

            poi_data = {
                "qid": qid,
                "rank": poi["rank"],
                "label_en": poi["label_en"],
                "labels": poi_labels,
                "lat": poi["lat"],
                "lon": poi["lon"],
                "category": poi["category"],
                "base_score": poi["base_score"],
                "sitelinks": poi["sitelinks"],
                "final_score": poi["final_score"],
                "quality_tier": poi["quality_tier"],
                "languages_found": len(poi_labels),
                "languages_missing": [
                    loc for loc in SUPPORTED_LOCALES if loc not in poi_labels
                ],
            }
            dest_data["pois"].append(poi_data)

        output["destinations"].append(dest_data)

    with open(output_path, "w", encoding="utf-8") as f:
        json.dump(output, f, ensure_ascii=False, indent=2)

    print(f"\n💾 Results saved to: {output_path}")


def main():
    print("=" * 80)
    print("  Memory Map POI Discovery — Pilot Phase 1")
    print("  Wikidata-First, 11 Languages, No Machine Translation")
    print("=" * 80)
    print(f"\n  Destinations: {len(PILOT_DESTINATIONS)}")
    print(f"  Languages: {', '.join(SUPPORTED_LOCALES)}")
    print(f"  Categories: {len(POI_CATEGORIES)}")
    print(f"  Wikidata class QIDs: {len(ALL_POI_CLASS_QIDS)}")
    print()

    all_results = []

    for i, dest in enumerate(PILOT_DESTINATIONS):
        print(f"\n{'─'*80}")
        print(f"  [{i+1}/{len(PILOT_DESTINATIONS)}] {dest['name']} ({dest['type']})")
        print(f"{'─'*80}")

        # Step 1: Discover POI candidates via SPARQL
        if dest["strategy"] == "admin_hierarchy":
            raw = discover_pois_admin_hierarchy(dest)
        else:
            raw = discover_pois_entity_relations(dest)

        # Step 2: Parse and classify
        pois = parse_sparql_results(raw)
        print(f"    ✅ Classified POIs: {len(pois)}")

        if not pois:
            print(f"    ⚠️  No classifiable POIs, skipping...")
            all_results.append((dest, [], {}))
            continue

        # Step 3: Fetch sitelinks
        all_qids = [p["qid"] for p in pois]
        sitelinks = fetch_sitelinks_count(all_qids)

        # Step 4: Score and rank
        pois = score_and_rank(pois, sitelinks, dest)

        # Step 5: Fetch labels in 11 languages (top 100 only to save API calls)
        top_qids = [p["qid"] for p in pois[:100]]
        labels = fetch_labels_11_languages(top_qids)

        # Step 6: Print results
        print_results(dest, pois, labels)

        all_results.append((dest, pois, labels))

    # Save all results
    output_dir = os.path.dirname(os.path.abspath(__file__))
    output_path = os.path.join(output_dir, "pilot_results.json")
    save_results(all_results, output_path)

    # Summary
    print(f"\n{'='*80}")
    print(f"  PILOT SUMMARY")
    print(f"{'='*80}")
    total_pois = sum(len(pois) for _, pois, _ in all_results)
    print(f"  Total POIs discovered: {total_pois}")
    for dest, pois, labels in all_results:
        iconic = sum(1 for p in pois if p.get("quality_tier") == "iconic")
        notable = sum(1 for p in pois if p.get("quality_tier") == "notable")
        print(f"    {dest['name']:30s}: {len(pois):3d} POIs "
              f"({iconic} iconic, {notable} notable)")


if __name__ == "__main__":
    main()
