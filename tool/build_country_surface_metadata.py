import csv
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SEED_CSV = ROOT / "tool" / "data" / "poc_cities_3000.csv"
FEATURE_CSV = ROOT / "tool" / "data" / "poc_cities_3000_feature_codes.csv"
ADMIN_CSV = ROOT / "tool" / "data" / "poc_cities_3000_admin_membership.csv"
OUT_TOOL = ROOT / "tool" / "data" / "poc_cities_3000_surface_metadata.tsv"
OUT_ASSET = ROOT / "assets" / "country_surface_metadata.tsv"


def main():
    seed_rows = list(load_csv(SEED_CSV))
    feature_rows = index_by_geoname_id(FEATURE_CSV)
    admin_rows = index_by_geoname_id(ADMIN_CSV)

    merged_rows = []
    missing_feature = []
    missing_admin = []

    for row in seed_rows:
        geoname_id = row["geoname_id"]
        feature = feature_rows.get(geoname_id)
        admin = admin_rows.get(geoname_id)

        if feature is None:
            missing_feature.append(geoname_id)
        if admin is None:
            missing_admin.append(geoname_id)

        merged_rows.append(
            {
                "geoname_id": geoname_id,
                "name": row["name"],
                "country_code": row["country_code"],
                "feature_code": feature["feature_code"] if feature else "",
                "admin1_code": admin["admin1_code"] if admin else "",
                "admin1_name": admin["admin1_name"] if admin else "",
                "admin2_code": admin["admin2_code"] if admin else "",
                "admin2_name": admin["admin2_name"] if admin else "",
            }
        )

    write_tsv(OUT_TOOL, merged_rows)
    write_tsv(OUT_ASSET, merged_rows)

    print(f"Seed rows: {len(seed_rows)}")
    print(f"Merged rows: {len(merged_rows)}")
    print(f"Missing feature rows: {len(missing_feature)}")
    print(f"Missing admin rows: {len(missing_admin)}")
    print(f"Tool TSV: {OUT_TOOL}")
    print(f"Asset TSV: {OUT_ASSET}")


def load_csv(path: Path):
    with path.open("r", encoding="utf-8-sig", newline="") as handle:
        yield from csv.DictReader(handle)


def index_by_geoname_id(path: Path):
    return {row["geoname_id"]: row for row in load_csv(path)}


def write_tsv(path: Path, rows):
    path.parent.mkdir(parents=True, exist_ok=True)
    fieldnames = [
        "geoname_id",
        "name",
        "country_code",
        "feature_code",
        "admin1_code",
        "admin1_name",
        "admin2_code",
        "admin2_name",
    ]
    with path.open("w", encoding="utf-8", newline="") as handle:
        handle.write("\t".join(fieldnames))
        handle.write("\n")
        for row in rows:
            handle.write(
                "\t".join(sanitize(row.get(field, "")) for field in fieldnames)
            )
            handle.write("\n")


def sanitize(value):
    return str(value).replace("\t", " ").replace("\n", " ").strip()


if __name__ == "__main__":
    main()
