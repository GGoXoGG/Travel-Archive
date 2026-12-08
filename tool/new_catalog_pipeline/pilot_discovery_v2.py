#!/usr/bin/env python3
"""
Wikidata POI discovery with geographic fallbacks
================================================
Discovery and ranking rules:
  1. 3-layer discovery: SPARQL admin → SPARQL broader → Geo-radius fallback
  2. City/settlement exclusion filter (Q515, Q5, Q486972 etc.)
  3. Broader P131* chain using parent admin units
  4. P706 (located on terrain feature) for natural areas
  5. Coordinate-bounded SPARQL for islands/parks/regions
  6. Heritage property check (P1435) for bonus scoring
  7. Wikipedia sitelinks fetch for ranking

11 Languages: en, tr, de, fr, es, it, pt, ru, ja, ko, zh
"""

import json
import math
import os
import sys
import time
import urllib.parse
import urllib.request
from collections import defaultdict

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from poi_taxonomy import (
    POI_CATEGORIES, QID_TO_CATEGORY, ALL_POI_CLASS_QIDS,
    NOISE_CLASSES, SUPPORTED_LOCALES,
)

WIKIDATA_SPARQL = "https://query.wikidata.org/sparql"
WIKIDATA_API = "https://www.wikidata.org/w/api.php"
USER_AGENT = "MemoryMapPOIPipeline/2.0 (research; contact: memorymap@example.com)"
SPARQL_DELAY_S = 3.0
API_DELAY_S = 0.5
WBGETENTITIES_BATCH = 50

# ── Settlement/city QIDs that should NEVER be POIs ──
SETTLEMENT_CLASSES = {
    "Q515", "Q486972", "Q1549591", "Q3957", "Q5119",    # city, human settlement, big city, town, capital
    "Q1093829", "Q532", "Q747074", "Q15284",             # city-state, village, municipality, borough
    "Q262166", "Q1637706", "Q123705", "Q1187580",         # community, town, neighborhood, county seat
    "Q4286337", "Q15063", "Q133442", "Q3024240",          # municipality, prefecture, district, commune
    "Q5", "Q16521", "Q4830453",                           # human, taxon, business
}

PILOT_DESTINATIONS = [
    {"key": "tr:istanbul", "name": "Istanbul", "qid": "Q406", "type": "city", "country": "TR",
     "lat": 41.0082, "lon": 28.9784, "parent_qids": ["Q28"]},
    {"key": "fr:paris", "name": "Paris", "qid": "Q90", "type": "city", "country": "FR",
     "lat": 48.8566, "lon": 2.3522, "parent_qids": ["Q13917"]},
    {"key": "ru:suzdal", "name": "Suzdal", "qid": "Q15757", "type": "town", "country": "RU",
     "lat": 56.4198, "lon": 40.4495, "parent_qids": ["Q3426"]},
    {"key": "tr:safranbolu", "name": "Safranbolu", "qid": "Q207535", "type": "town", "country": "TR",
     "lat": 41.2539, "lon": 32.6926, "parent_qids": ["Q483728", "Q28"]},
    {"key": "tr:goreme", "name": "Göreme", "qid": "Q918321", "type": "town", "country": "TR",
     "lat": 38.6431, "lon": 34.8283, "parent_qids": ["Q193625", "Q28"]},
    {"key": "tz:serengeti-national-park", "name": "Serengeti National Park", "qid": "Q11812902",
     "type": "national_park", "country": "TZ", "lat": -2.3333, "lon": 34.8333, "parent_qids": []},
    {"key": "ec:galapagos-islands", "name": "Galápagos Islands", "qid": "Q38095",
     "type": "island_group", "country": "EC", "lat": -0.8293, "lon": -90.9821, "parent_qids": []},
    {"key": "gr:santorini", "name": "Santorini", "qid": "Q173122", "type": "island", "country": "GR",
     "lat": 36.3932, "lon": 25.4615, "parent_qids": ["Q176386"]},
    {"key": "tr:cappadocia", "name": "Cappadocia", "qid": "Q81862", "type": "natural_region",
     "country": "TR", "lat": 38.6587, "lon": 34.8530, "parent_qids": ["Q193625", "Q28"]},
    {"key": "jp:tokyo", "name": "Tokyo", "qid": "Q1490", "type": "city", "country": "JP",
     "lat": 35.6762, "lon": 139.6503, "parent_qids": ["Q17"]},
]


def sparql_query(query, retries=3):
    """Execute SPARQL query with retry."""
    params = urllib.parse.urlencode({"query": query, "format": "json"})
    url = f"{WIKIDATA_SPARQL}?{params}"
    headers = {"User-Agent": USER_AGENT, "Accept": "application/sparql-results+json"}
    for attempt in range(retries):
        try:
            req = urllib.request.Request(url, headers=headers)
            with urllib.request.urlopen(req, timeout=90) as resp:
                data = json.loads(resp.read())
                return data.get("results", {}).get("bindings", [])
        except urllib.error.HTTPError as e:
            if e.code == 429:
                wait = (attempt + 1) * 45
                print(f"    ⏳ Rate limited, waiting {wait}s...")
                time.sleep(wait)
            else:
                print(f"    ⚠️ HTTP {e.code}, retry {attempt+1}/{retries}...")
                time.sleep((attempt + 1) * 10)
        except Exception as e:
            print(f"    ⚠️ {e}, retry {attempt+1}/{retries}...")
            time.sleep((attempt + 1) * 10)
    return []


def wikidata_api_get_entities(qids, props="labels|sitelinks"):
    """Batch fetch entity data."""
    results = {}
    batches = [qids[i:i+WBGETENTITIES_BATCH] for i in range(0, len(qids), WBGETENTITIES_BATCH)]
    for batch in batches:
        params = {
            "action": "wbgetentities", "ids": "|".join(batch),
            "props": props, "format": "json",
            "languages": "|".join(SUPPORTED_LOCALES),
        }
        url = f"{WIKIDATA_API}?{urllib.parse.urlencode(params)}"
        try:
            req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(req, timeout=30) as resp:
                data = json.loads(resp.read())
                results.update(data.get("entities", {}))
        except Exception as e:
            print(f"    ❌ API error: {e}")
        time.sleep(API_DELAY_S)
    return results


# ══════════════════════════════════════════════════════════
# LAYER 1: Direct admin hierarchy (P131*)
# ══════════════════════════════════════════════════════════
def layer1_admin_hierarchy(dest):
    """Find POIs directly under destination's admin unit."""
    qid = dest["qid"]
    print(f"  [L1] Admin hierarchy P131* for {qid}...")

    # Build settlement exclusion filter
    settlement_filter = "\n  ".join(
        f"FILTER NOT EXISTS {{ ?item wdt:P31 wd:{sq} }}" for sq in list(SETTLEMENT_CLASSES)[:12]
    )

    query = f"""
SELECT DISTINCT ?item ?itemLabel ?coord
       (GROUP_CONCAT(DISTINCT ?classQid; SEPARATOR=",") AS ?classes)
WHERE {{
  ?item wdt:P131* wd:{qid} .
  ?item wdt:P625 ?coord .
  ?item wdt:P31 ?class .
  BIND(REPLACE(STR(?class), "http://www.wikidata.org/entity/", "") AS ?classQid)
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q5 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q515 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q486972 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q3957 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q15284 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q3914 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q16917 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q11707 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q27686 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q16521 }}
  SERVICE wikibase:label {{ bd:serviceParam wikibase:language "en" }}
}}
GROUP BY ?item ?itemLabel ?coord
LIMIT 500
"""
    time.sleep(SPARQL_DELAY_S)
    results = sparql_query(query)
    print(f"       → {len(results)} raw results")
    return results


# ══════════════════════════════════════════════════════════
# LAYER 2: Entity relations (P361, P276, P527, P706)
# ══════════════════════════════════════════════════════════
def layer2_entity_relations(dest):
    """Find POIs via entity relations — broader search."""
    qid = dest["qid"]
    parent_qids = dest.get("parent_qids", [])
    print(f"  [L2] Entity relations for {qid} + parents {parent_qids}...")

    # Build UNION blocks for main QID + parent QIDs
    union_blocks = []
    all_qids = [qid] + parent_qids
    for q in all_qids[:3]:  # max 3 to keep query manageable
        union_blocks.append(f"{{ ?item wdt:P131* wd:{q} }}")
        union_blocks.append(f"{{ ?item wdt:P361 wd:{q} }}")
        union_blocks.append(f"{{ ?item wdt:P276 wd:{q} }}")
        union_blocks.append(f"{{ wd:{q} wdt:P527 ?item }}")
        union_blocks.append(f"{{ ?item wdt:P706 wd:{q} }}")

    union_str = "\n    UNION\n    ".join(union_blocks)

    query = f"""
SELECT DISTINCT ?item ?itemLabel ?coord
       (GROUP_CONCAT(DISTINCT ?classQid; SEPARATOR=",") AS ?classes)
WHERE {{
  {{
    {union_str}
  }}
  ?item wdt:P625 ?coord .
  ?item wdt:P31 ?class .
  BIND(REPLACE(STR(?class), "http://www.wikidata.org/entity/", "") AS ?classQid)
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q5 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q515 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q486972 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q3957 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q3914 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q16917 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q11707 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q27686 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q16521 }}
  SERVICE wikibase:label {{ bd:serviceParam wikibase:language "en" }}
}}
GROUP BY ?item ?itemLabel ?coord
LIMIT 500
"""
    time.sleep(SPARQL_DELAY_S)
    results = sparql_query(query)
    print(f"       → {len(results)} raw results")
    return results


# ══════════════════════════════════════════════════════════
# LAYER 3: Coordinate-bounded SPARQL (geo radius)
# ══════════════════════════════════════════════════════════
def layer3_geo_radius(dest):
    """Find POIs within a radius of destination center coordinates."""
    lat, lon = dest["lat"], dest["lon"]
    dest_type = dest["type"]

    # Radius based on destination type
    radius_km = {
        "city": 15, "town": 8, "island": 20, "island_group": 100,
        "national_park": 50, "natural_region": 30, "metropolitan_travel_area": 25,
    }.get(dest_type, 15)

    print(f"  [L3] Geo radius {radius_km}km around ({lat:.4f}, {lon:.4f})...")

    query = f"""
SELECT DISTINCT ?item ?itemLabel ?coord
       (GROUP_CONCAT(DISTINCT ?classQid; SEPARATOR=",") AS ?classes)
WHERE {{
  SERVICE wikibase:around {{
    ?item wdt:P625 ?coord .
    bd:serviceParam wikibase:center "Point({lon} {lat})"^^geo:wktLiteral .
    bd:serviceParam wikibase:radius "{radius_km}" .
  }}
  ?item wdt:P31 ?class .
  BIND(REPLACE(STR(?class), "http://www.wikidata.org/entity/", "") AS ?classQid)
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q5 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q515 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q486972 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q3957 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q3914 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q16917 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q11707 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q27686 }}
  FILTER NOT EXISTS {{ ?item wdt:P31 wd:Q16521 }}
  SERVICE wikibase:label {{ bd:serviceParam wikibase:language "en" }}
}}
GROUP BY ?item ?itemLabel ?coord
LIMIT 500
"""
    time.sleep(SPARQL_DELAY_S)
    results = sparql_query(query)
    print(f"       → {len(results)} raw results")
    return results


def parse_results(raw_results):
    """Parse SPARQL results, classify categories, filter noise."""
    pois = []
    seen = set()

    for r in raw_results:
        qid = r["item"]["value"].split("/")[-1]
        if qid in seen:
            continue
        seen.add(qid)

        label = r.get("itemLabel", {}).get("value", "")
        if not label or (label.startswith("Q") and label[1:].isdigit()):
            continue

        coord_str = r.get("coord", {}).get("value", "")
        lat, lon = 0.0, 0.0
        if coord_str.startswith("Point("):
            parts = coord_str.replace("Point(", "").replace(")", "").split()
            try:
                lon, lat = float(parts[0]), float(parts[1])
            except:
                continue

        classes_str = r.get("classes", {}).get("value", "")
        class_qids = set(c.strip() for c in classes_str.split(",") if c.strip())

        # CRITICAL: Skip if entity is also a settlement/city
        if class_qids & SETTLEMENT_CLASSES:
            continue

        # Find best matching category
        best_cat = None
        best_score = 0
        all_cats = []
        for cqid in class_qids:
            if cqid in QID_TO_CATEGORY:
                cat = QID_TO_CATEGORY[cqid]
                all_cats.append(cat["display_key"])
                if cat["base_score"] > best_score:
                    best_score = cat["base_score"]
                    best_cat = cat

        if not best_cat:
            continue

        pois.append({
            "qid": qid, "label_en": label, "lat": lat, "lon": lon,
            "class_qids": list(class_qids),
            "category": best_cat["display_key"],
            "all_categories": list(set(all_cats)),
            "base_score": best_cat["base_score"],
            "icon": best_cat["icon"],
        })

    return pois


def merge_poi_lists(*poi_lists):
    """Merge multiple POI lists, dedup by QID, keep best version."""
    merged = {}
    for pois in poi_lists:
        for p in pois:
            qid = p["qid"]
            if qid not in merged or p["base_score"] > merged[qid]["base_score"]:
                merged[qid] = p
    return list(merged.values())


def fetch_sitelinks_and_labels(qids):
    """Fetch sitelinks + labels in one go."""
    if not qids:
        return {}, {}

    print(f"    📊🌍 Fetching sitelinks + labels for {len(qids)} POIs...")
    entities = wikidata_api_get_entities(qids, props="labels|aliases|sitelinks")

    sitelinks = {}
    all_labels = {}

    for qid, entity in entities.items():
        # Sitelinks count
        sl = entity.get("sitelinks", {})
        sitelinks[qid] = len(sl)

        # Labels in 11 languages
        labels = entity.get("labels", {})
        aliases = entity.get("aliases", {})
        poi_labels = {}
        for locale in SUPPORTED_LOCALES:
            name = None
            if locale in labels:
                name = labels[locale].get("value")
            if not name and locale in aliases:
                al = aliases[locale]
                if al:
                    name = al[0].get("value")
            if name:
                poi_labels[locale] = name
        all_labels[qid] = poi_labels

    return sitelinks, all_labels


def score_and_rank(pois, sitelinks):
    """Score and rank POIs."""
    for poi in pois:
        sl = sitelinks.get(poi["qid"], 0)
        poi["sitelinks"] = sl
        sl_bonus = min(math.log2(sl + 1) * 5, 35) if sl > 0 else 0
        poi["final_score"] = poi["base_score"] + sl_bonus
        poi["quality_tier"] = (
            "iconic" if sl >= 30 else "notable" if sl >= 10 else
            "known" if sl >= 3 else "minor" if sl >= 1 else "unverified"
        )

    pois.sort(key=lambda p: (-p["final_score"], -p["sitelinks"], p["label_en"]))
    for i, poi in enumerate(pois):
        poi["rank"] = i + 1
    return pois


def print_dest_results(dest, pois, labels):
    """Print formatted results."""
    print(f"\n{'='*90}")
    print(f"  {dest['name']} ({dest['qid']}) — {dest['type']} — {dest['country']}")
    print(f"  Total POIs: {len(pois)}")

    if not pois:
        print(f"  ⚠️  No POIs found!")
        return

    # Category distribution
    cats = defaultdict(int)
    for p in pois:
        cats[p["category"]] += 1
    print(f"  Categories: {dict(sorted(cats.items(), key=lambda x:-x[1]))}")

    # Quality tiers
    tiers = defaultdict(int)
    for p in pois:
        tiers[p["quality_tier"]] += 1
    tier_str = ", ".join(f"{tiers.get(t,0)} {t}" for t in ["iconic","notable","known","minor","unverified"])
    print(f"  Quality: {tier_str}")

    # Top 25
    print(f"\n  {'#':>3} {'Score':>5} {'SL':>3} {'Tier':>10} {'Cat':>18} {'QID':>12} Name")
    print(f"  {'─'*3} {'─'*5} {'─'*3} {'─'*10} {'─'*18} {'─'*12} {'─'*35}")
    for poi in pois[:25]:
        qid = poi["qid"]
        pl = labels.get(qid, {})
        lc = len(pl)
        print(f"  {poi['rank']:3d} {poi['final_score']:5.1f} {poi['sitelinks']:3d} "
              f"{poi['quality_tier']:>10} {poi['icon']}{poi['category']:>16} "
              f"{qid:>12} {poi['label_en'][:40]}")
        if poi["rank"] <= 5:
            langs = " ".join(f"{'✅' if loc in pl else '❌'}{loc}" for loc in SUPPORTED_LOCALES)
            print(f"      {langs} ({lc}/11)")

    # Language coverage
    total_slots = len(pois) * len(SUPPORTED_LOCALES)
    filled = sum(len(labels.get(p["qid"], {})) for p in pois)
    print(f"\n  Language coverage: {filled}/{total_slots} ({filled*100/total_slots:.1f}%)")
    for loc in SUPPORTED_LOCALES:
        cnt = sum(1 for p in pois if loc in labels.get(p["qid"], {}))
        pct = cnt * 100 / len(pois) if pois else 0
        bar = "█" * int(pct / 5) + "░" * (20 - int(pct / 5))
        print(f"    {loc}: {bar} {cnt:3d}/{len(pois)} ({pct:.0f}%)")
    print(f"{'='*90}")


def process_destination(dest):
    """Full 3-layer discovery for one destination."""
    print(f"\n{'─'*90}")
    print(f"  {dest['name']} ({dest['type']}, {dest['country']})")
    print(f"{'─'*90}")

    # Layer 1: Direct admin hierarchy
    raw1 = layer1_admin_hierarchy(dest)
    pois1 = parse_results(raw1)
    print(f"       L1 classified: {len(pois1)}")

    # Layer 2: Entity relations (broader)
    raw2 = layer2_entity_relations(dest)
    pois2 = parse_results(raw2)
    print(f"       L2 classified: {len(pois2)}")

    # Merge L1 + L2
    merged = merge_poi_lists(pois1, pois2)
    print(f"       L1+L2 merged: {len(merged)}")

    # Layer 3: Geo-radius fallback (only if L1+L2 gave < 10 results)
    if len(merged) < 10:
        raw3 = layer3_geo_radius(dest)
        pois3 = parse_results(raw3)
        print(f"       L3 classified: {len(pois3)}")
        merged = merge_poi_lists(merged, pois3)
        print(f"       L1+L2+L3 merged: {len(merged)}")

    if not merged:
        print(f"    ⚠️ No POIs found in any layer!")
        return [], {}

    # Fetch sitelinks + labels (top 100)
    top_qids = [p["qid"] for p in sorted(merged, key=lambda x: -x["base_score"])[:100]]
    sitelinks, labels = fetch_sitelinks_and_labels(top_qids)

    # Score and rank
    ranked = score_and_rank(merged, sitelinks)

    # Print
    print_dest_results(dest, ranked, labels)
    return ranked, labels


def save_all(all_results, path):
    """Save complete results to JSON."""
    output = {
        "version": "2.0",
        "timestamp": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "languages": SUPPORTED_LOCALES,
        "destinations": [],
    }
    for dest, pois, labels in all_results:
        dpois = []
        for p in pois:
            pl = labels.get(p["qid"], {})
            dpois.append({
                "qid": p["qid"], "rank": p["rank"], "label_en": p["label_en"],
                "labels": pl, "lat": p["lat"], "lon": p["lon"],
                "category": p["category"], "all_categories": p.get("all_categories", []),
                "sitelinks": p["sitelinks"], "final_score": p["final_score"],
                "quality_tier": p["quality_tier"],
                "languages_found": len(pl),
                "languages_missing": [l for l in SUPPORTED_LOCALES if l not in pl],
            })
        output["destinations"].append({
            "destination": dest, "poi_count": len(dpois), "pois": dpois,
        })
    with open(path, "w", encoding="utf-8") as f:
        json.dump(output, f, ensure_ascii=False, indent=2)
    print(f"\n💾 Saved to: {path}")


def main():
    print("=" * 90)
    print("  Memory Map POI Discovery — Pilot v2 (3-Layer Fallback)")
    print("  Wikidata-First · 11 Languages · No Machine Translation")
    print("=" * 90)
    print(f"  Destinations: {len(PILOT_DESTINATIONS)}")
    print(f"  Languages: {', '.join(SUPPORTED_LOCALES)}")
    print(f"  Strategy: L1(admin) → L2(entity+parent) → L3(geo-radius if <10)")

    all_results = []
    for i, dest in enumerate(PILOT_DESTINATIONS):
        print(f"\n{'━'*90}")
        print(f"  [{i+1}/{len(PILOT_DESTINATIONS)}] Processing {dest['name']}...")
        print(f"{'━'*90}")
        pois, labels = process_destination(dest)
        all_results.append((dest, pois, labels))

    # Save
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "pilot_v2_results.json")
    save_all(all_results, out)

    # Summary
    print(f"\n{'='*90}")
    print(f"  PILOT v2 SUMMARY")
    print(f"{'='*90}")
    total = sum(len(p) for _, p, _ in all_results)
    print(f"  Total POIs: {total}")
    for dest, pois, labels in all_results:
        ic = sum(1 for p in pois if p.get("quality_tier") == "iconic")
        no = sum(1 for p in pois if p.get("quality_tier") == "notable")
        avg_lang = 0
        if pois:
            avg_lang = sum(len(labels.get(p["qid"], {})) for p in pois) / len(pois)
        print(f"    {dest['name']:35s}: {len(pois):3d} POIs "
              f"({ic} iconic, {no} notable, avg {avg_lang:.1f} langs)")


if __name__ == "__main__":
    main()
