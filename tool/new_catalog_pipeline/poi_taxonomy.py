"""
Memory Map POI Class Taxonomy v2
================================
Wikidata P31 (instance of) based POI classification.

Design principles:
- Every class gets a fair base score (no more "other = 0")
- Tourism-first: landmark > infrastructure
- Heritage bonus is additive, not a separate category
- Multi-tag: a POI can belong to multiple classes
- Subclass inheritance: P31/P279* catches subtypes automatically

11 Languages: en, tr, de, fr, es, it, pt, ru, ja, ko, zh
"""

# ── POI Category Taxonomy ──
# Each category has:
#   - display_key: what goes in the DB
#   - base_score: fair starting score for ranking
#   - wikidata_classes: list of (QID, label) that map to this category
#   - sparql_filter: used in discovery queries

POI_CATEGORIES = {
    # ─────────────────────────────────────────────
    # TIER 1: Iconic landmarks & heritage (base 20-25)
    # ─────────────────────────────────────────────
    "world_heritage_site": {
        "display_key": "world_heritage",
        "base_score": 25,
        "wikidata_classes": [
            ("Q9259", "World Heritage Site"),
            ("Q43501", "World Heritage cultural site"),
            ("Q1459576", "World Heritage natural site"),
        ],
        "icon": "🏛️",
    },
    "archaeological_site": {
        "display_key": "archaeological",
        "base_score": 22,
        "wikidata_classes": [
            ("Q839954", "archaeological site"),
            ("Q205495", "ancient monument"),
            ("Q15661340", "archaeological museum"),
        ],
        "icon": "🏺",
    },

    # ─────────────────────────────────────────────
    # TIER 2: Major cultural landmarks (base 16-20)
    # ─────────────────────────────────────────────
    "museum": {
        "display_key": "museum",
        "base_score": 18,
        "wikidata_classes": [
            ("Q33506", "museum"),
            ("Q17431399", "science museum"),
            ("Q2087181", "city museum"),
            ("Q1970365", "natural history museum"),
            ("Q1007870", "art museum"),
            ("Q1542668", "open-air museum"),
            ("Q18674739", "ethnographic museum"),
        ],
        "icon": "🏛️",
    },
    "castle_palace": {
        "display_key": "castle",
        "base_score": 18,
        "wikidata_classes": [
            ("Q23413", "castle"),
            ("Q16560", "palace"),
            ("Q1081138", "citadel"),
            ("Q1785071", "fortress"),
            ("Q57821", "fortification"),
            ("Q3947", "country house"),
            ("Q1549591", "big house"),  # stately home
        ],
        "icon": "🏰",
    },
    "monument_memorial": {
        "display_key": "monument",
        "base_score": 17,
        "wikidata_classes": [
            ("Q4989906", "monument"),
            ("Q575759", "memorial"),
            ("Q1076486", "war memorial"),
            ("Q35112", "obelisk"),
            ("Q179700", "statue"),
            ("Q152", "triumphal arch"),
            ("Q1440300", "mausoleum"),
        ],
        "icon": "🗽",
    },
    "art_gallery": {
        "display_key": "art_gallery",
        "base_score": 17,
        "wikidata_classes": [
            ("Q207694", "art museum"),
            ("Q1007870", "art gallery"),
            ("Q22698", "gallery"),
        ],
        "icon": "🎨",
    },

    # ─────────────────────────────────────────────
    # TIER 3: Religious & spiritual (base 14-16)
    # ─────────────────────────────────────────────
    "religious_building": {
        "display_key": "religious",
        "base_score": 15,
        "wikidata_classes": [
            ("Q16970", "church building"),
            ("Q32815", "mosque"),
            ("Q34627", "synagogue"),
            ("Q44539", "temple"),
            ("Q845945", "shrine"),
            ("Q160742", "abbey"),
            ("Q317557", "cathedral"),
            ("Q44613", "monastery"),
            ("Q1088552", "convent"),
            ("Q5765470", "Hindu temple"),
            ("Q856584", "Buddhist temple"),
            ("Q44613", "monastery"),
            ("Q1509533", "pagoda"),
        ],
        "icon": "⛪",
    },

    # ─────────────────────────────────────────────
    # TIER 4: Urban & civic landmarks (base 12-15)
    # ─────────────────────────────────────────────
    "tower": {
        "display_key": "tower",
        "base_score": 14,
        "wikidata_classes": [
            ("Q12518", "tower"),
            ("Q274153", "bell tower"),
            ("Q1440476", "clock tower"),
            ("Q39614", "lighthouse"),
            ("Q1473346", "observation tower"),
            ("Q18142", "skyscraper"),
        ],
        "icon": "🗼",
    },
    "bridge": {
        "display_key": "bridge",
        "base_score": 13,
        "wikidata_classes": [
            ("Q12280", "bridge"),
            ("Q158438", "arch bridge"),
            ("Q1491522", "footbridge"),
            ("Q537127", "viaduct"),
        ],
        "icon": "🌉",
    },
    "public_square": {
        "display_key": "square",
        "base_score": 13,
        "wikidata_classes": [
            ("Q174782", "public square"),
            ("Q265158", "piazza"),
            ("Q21010853", "town square"),
        ],
        "icon": "🏙️",
    },
    "historic_building": {
        "display_key": "historic_building",
        "base_score": 14,
        "wikidata_classes": [
            ("Q811979", "architectural structure"),
            ("Q12277", "building"),  # only if tagged heritage
            ("Q35127", "historic house museum"),
            ("Q1081138", "caravanserai"),
            ("Q1254933", "hammam"),
            ("Q483453", "bath house"),
            ("Q18674739", "bazaar"),
        ],
        "icon": "🏗️",
    },

    # ─────────────────────────────────────────────
    # TIER 5: Nature & outdoor (base 12-16)
    # ─────────────────────────────────────────────
    "national_park": {
        "display_key": "national_park",
        "base_score": 16,
        "wikidata_classes": [
            ("Q46169", "national park"),
            ("Q473972", "nature reserve"),
            ("Q1286517", "protected area"),
            ("Q2738036", "marine park"),
        ],
        "icon": "🌿",
    },
    "park_garden": {
        "display_key": "park",
        "base_score": 12,
        "wikidata_classes": [
            ("Q22698", "park"),
            ("Q820477", "urban park"),
            ("Q167346", "botanical garden"),
            ("Q43229", "zoological garden"),
            ("Q1107656", "garden"),
            ("Q4989906", "public garden"),
        ],
        "icon": "🌳",
    },
    "natural_landmark": {
        "display_key": "natural_landmark",
        "base_score": 15,
        "wikidata_classes": [
            ("Q34038", "waterfall"),
            ("Q8502", "mountain"),
            ("Q39816", "valley"),
            ("Q35509", "cave"),
            ("Q8072", "volcano"),
            ("Q40080", "beach"),
            ("Q23397", "lake"),
            ("Q355304", "glacier"),
            ("Q35666", "gorge"),
            ("Q34763", "peninsula"),
            ("Q185113", "archipelago"),
            ("Q23442", "island"),
        ],
        "icon": "⛰️",
    },
    "viewpoint": {
        "display_key": "viewpoint",
        "base_score": 12,
        "wikidata_classes": [
            ("Q327007", "lookout"),
            ("Q44782", "vantage point"),
        ],
        "icon": "🔭",
    },

    # ─────────────────────────────────────────────
    # TIER 6: Entertainment & sports (base 10-13)
    # ─────────────────────────────────────────────
    "theatre_opera": {
        "display_key": "theatre",
        "base_score": 13,
        "wikidata_classes": [
            ("Q24354", "theatre"),
            ("Q153562", "opera house"),
            ("Q18674739", "concert hall"),
        ],
        "icon": "🎭",
    },
    "stadium_arena": {
        "display_key": "stadium",
        "base_score": 11,
        "wikidata_classes": [
            ("Q483110", "stadium"),
            ("Q641226", "arena"),
            ("Q130003", "sports venue"),
            ("Q1076486", "hippodrome"),
        ],
        "icon": "🏟️",
    },
    "aquarium_zoo": {
        "display_key": "zoo",
        "base_score": 12,
        "wikidata_classes": [
            ("Q43229", "zoological garden"),
            ("Q167346", "botanical garden"),
            ("Q2281788", "aquarium"),
        ],
        "icon": "🐘",
    },
    "theme_park": {
        "display_key": "theme_park",
        "base_score": 11,
        "wikidata_classes": [
            ("Q194195", "amusement park"),
            ("Q1133779", "water park"),
            ("Q15707583", "theme park"),
        ],
        "icon": "🎢",
    },

    # ─────────────────────────────────────────────
    # TIER 7: Markets & traditional commerce (base 10-12)
    # ─────────────────────────────────────────────
    "market_bazaar": {
        "display_key": "market",
        "base_score": 12,
        "wikidata_classes": [
            ("Q132510", "market"),
            ("Q578868", "bazaar"),
            ("Q30022", "market hall"),
            ("Q17350442", "covered market"),
        ],
        "icon": "🛒",
    },

    # ─────────────────────────────────────────────
    # TIER 8: Historic districts & neighborhoods (base 12-14)
    # ─────────────────────────────────────────────
    "historic_district": {
        "display_key": "historic_district",
        "base_score": 14,
        "wikidata_classes": [
            ("Q15243209", "historic district"),
            ("Q2983893", "neighbourhood"),
            ("Q532", "village"),  # only if heritage/tourist
        ],
        "icon": "🏘️",
    },
}

# ── Flat QID → Category Lookup ──
QID_TO_CATEGORY = {}
for cat_key, cat_data in POI_CATEGORIES.items():
    for qid, label in cat_data["wikidata_classes"]:
        QID_TO_CATEGORY[qid] = {
            "category_key": cat_key,
            "display_key": cat_data["display_key"],
            "base_score": cat_data["base_score"],
            "icon": cat_data["icon"],
        }

# ── All POI Class QIDs for SPARQL VALUES clause ──
ALL_POI_CLASS_QIDS = list(set(
    qid for cat in POI_CATEGORIES.values()
    for qid, _ in cat["wikidata_classes"]
))

def get_sparql_values_clause():
    """Generate SPARQL VALUES clause for all POI classes."""
    return " ".join(f"wd:{qid}" for qid in sorted(ALL_POI_CLASS_QIDS))

# ── Noise Filter: these P31 classes are NEVER POIs ──
NOISE_CLASSES = [
    "Q3914",      # school
    "Q16917",     # hospital
    "Q3918",      # university (generic, not historic)
    "Q7075",      # library (generic)
    "Q41176",     # building (too generic)
    "Q13220204",  # road
    "Q34442",     # highway
    "Q55488",     # railway station (generic)
    "Q11707",     # restaurant
    "Q27686",     # hotel
    "Q483242",    # clinic
    "Q131734",    # pharmacy
    "Q180846",    # supermarket
    "Q13402009",  # apartment building
    "Q35535",     # residential area
    "Q4830453",   # business
    "Q22687",     # bank
    "Q5",         # human
]

# ── 11 Supported Languages ──
SUPPORTED_LOCALES = ["en", "tr", "de", "fr", "es", "it", "pt", "ru", "ja", "ko", "zh"]

# ── Category Display Names (for DB) ──
CATEGORY_DISPLAY_NAMES = {
    locale: {} for locale in SUPPORTED_LOCALES
}

# These will be populated from Wikidata labels during build,
# but we define English fallbacks here
CATEGORY_ENGLISH_NAMES = {
    "world_heritage": "World Heritage Site",
    "archaeological": "Archaeological Site",
    "museum": "Museum",
    "castle": "Castle & Palace",
    "monument": "Monument & Memorial",
    "art_gallery": "Art Gallery",
    "religious": "Religious Building",
    "tower": "Tower & Lighthouse",
    "bridge": "Bridge",
    "square": "Public Square",
    "historic_building": "Historic Building",
    "national_park": "National Park",
    "park": "Park & Garden",
    "natural_landmark": "Natural Landmark",
    "viewpoint": "Viewpoint",
    "theatre": "Theatre & Opera",
    "stadium": "Stadium & Arena",
    "zoo": "Zoo & Aquarium",
    "theme_park": "Theme Park",
    "market": "Market & Bazaar",
    "historic_district": "Historic District",
}


if __name__ == "__main__":
    print(f"POI Taxonomy: {len(POI_CATEGORIES)} categories")
    print(f"Total Wikidata class QIDs: {len(ALL_POI_CLASS_QIDS)}")
    print(f"Supported locales: {', '.join(SUPPORTED_LOCALES)}")
    print()
    for cat_key, cat_data in POI_CATEGORIES.items():
        print(f"  {cat_data['icon']} {cat_data['display_key']:20s} "
              f"base={cat_data['base_score']:2d}  "
              f"classes={len(cat_data['wikidata_classes'])}")
    print()
    print(f"Score range: {min(c['base_score'] for c in POI_CATEGORIES.values())} - "
          f"{max(c['base_score'] for c in POI_CATEGORIES.values())}")
    print(f"Noise filter: {len(NOISE_CLASSES)} excluded classes")
