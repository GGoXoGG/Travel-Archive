"""Command line entry point for safe W1 workspace operations."""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import sys

from .workspace import (
    WorkspaceError,
    initialize_workspace,
    inspect_workspace,
    load_pilot,
    load_profile,
    record_network_acquisition_started,
)
from .partitions import begin_partition, transition_partition
from .acquisition import AcquisitionError, acquire_source, load_source_descriptor
from .foursquare import (
    acquire_categories_snapshot,
    freeze_os_places_snapshot_metadata,
    load_portal_access_file,
)
from .category_policy import write_category_policy_audit
from .destination_geometry import freeze_geojson_geometry, validate_geometry_benchmark
from .mandatory_benchmark import MandatoryBenchmarkError, write_materialized_evidence
from .wikidata_editorial_discovery import (
    EditorialDiscoveryError,
    cache_discovery_response,
    cache_mandatory_entities,
    materialize_seeds,
)
from .editorial_selection import cache_qid_entities, cache_seed_entities, materialize_final_selection
from .wikivoyage_discovery import cache_pages, extract_see_do_qids, materialize_wikivoyage_augmented_seeds
from .localization_packs import materialize_locale_packs
from .review_catalog import materialize_review_catalog
from .catalog_qa import audit_review_catalog
from .exact_identity_geometry import resolve_exact_relation_geometry


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(prog="mm_catalog")
    subparsers = parser.add_subparsers(dest="command", required=True)
    for command in ("check-disk", "init-workspace"):
        child = subparsers.add_parser(command)
        child.add_argument("--workspace", required=True, type=Path)
        child.add_argument("--profile", required=True, type=Path)
        if command == "init-workspace":
            child.add_argument("--pilot", required=True, type=Path)
    begin = subparsers.add_parser("begin-partition")
    begin.add_argument("--workspace", required=True, type=Path)
    begin.add_argument("--profile", required=True, type=Path)
    begin.add_argument("--partition-id", required=True)
    begin.add_argument("--source-dataset-id", action="append", required=True)
    transition = subparsers.add_parser("transition-partition")
    transition.add_argument("--workspace", required=True, type=Path)
    transition.add_argument("--profile", required=True, type=Path)
    transition.add_argument("--partition-id", required=True)
    transition.add_argument(
        "--next-state",
        required=True,
        choices=("acquiring", "acquired", "normalizing", "validated", "published", "rejected"),
    )
    transition.add_argument("--reason")
    acquire = subparsers.add_parser("acquire-source")
    acquire.add_argument("--workspace", required=True, type=Path)
    acquire.add_argument("--profile", required=True, type=Path)
    acquire.add_argument("--partition-id", required=True)
    acquire.add_argument("--source", required=True, type=Path)
    mark_acquisition = subparsers.add_parser("record-network-acquisition-start")
    mark_acquisition.add_argument("--workspace", required=True, type=Path)
    mark_acquisition.add_argument("--profile", required=True, type=Path)
    fsq_manifest = subparsers.add_parser("freeze-foursquare-snapshot-metadata")
    fsq_manifest.add_argument("--workspace", required=True, type=Path)
    fsq_manifest.add_argument("--profile", required=True, type=Path)
    fsq_manifest.add_argument("--credentials-file", required=True, type=Path)
    fsq_categories = subparsers.add_parser("acquire-foursquare-categories")
    fsq_categories.add_argument("--workspace", required=True, type=Path)
    fsq_categories.add_argument("--profile", required=True, type=Path)
    fsq_categories.add_argument("--partition-id", required=True)
    fsq_categories.add_argument("--credentials-file", required=True, type=Path)
    category_policy = subparsers.add_parser("audit-foursquare-category-policy")
    category_policy.add_argument("--workspace", required=True, type=Path)
    category_policy.add_argument("--profile", required=True, type=Path)
    category_policy.add_argument("--category-source", required=True, type=Path)
    freeze_geometry = subparsers.add_parser("freeze-destination-geometry-evidence")
    freeze_geometry.add_argument("--workspace", required=True, type=Path)
    freeze_geometry.add_argument("--profile", required=True, type=Path)
    freeze_geometry.add_argument("--candidate-key", required=True)
    freeze_geometry.add_argument("--source-geojson", required=True, type=Path)
    freeze_geometry.add_argument("--source-descriptor", required=True, type=Path)
    geometry_benchmark = subparsers.add_parser("validate-destination-geometry-benchmark")
    geometry_benchmark.add_argument("--workspace", required=True, type=Path)
    geometry_benchmark.add_argument("--profile", required=True, type=Path)
    geometry_benchmark.add_argument("--wkb", required=True, type=Path)
    geometry_benchmark.add_argument("--benchmark", required=True, type=Path)
    materialize_mandatory = subparsers.add_parser("materialize-mandatory-benchmark")
    materialize_mandatory.add_argument("--ledger", required=True, type=Path)
    materialize_mandatory.add_argument("--output", required=True, type=Path)
    cache_wikidata = subparsers.add_parser("cache-wikidata-editorial-discovery")
    cache_wikidata.add_argument("--workspace", required=True, type=Path)
    cache_wikidata.add_argument("--query", required=True, type=Path)
    cache_wikidata.add_argument("--mandatory-ledger", required=True, type=Path)
    materialize_seeds_command = subparsers.add_parser("materialize-research-seeds")
    materialize_seeds_command.add_argument("--ledger", required=True, type=Path)
    materialize_seeds_command.add_argument("--query-cache", required=True, type=Path)
    materialize_seeds_command.add_argument("--mandatory-cache", required=True, type=Path)
    materialize_seeds_command.add_argument("--output", required=True, type=Path)
    cache_seed_entities_command = subparsers.add_parser("cache-wikidata-seed-entities")
    cache_seed_entities_command.add_argument("--workspace", required=True, type=Path)
    cache_seed_entities_command.add_argument("--seeds", required=True, type=Path)
    cache_seed_entities_command.add_argument("--cache-name", default="istanbul-seed-entities-v1")
    select_editorial = subparsers.add_parser("select-editorial-candidates")
    select_editorial.add_argument("--seeds", required=True, type=Path)
    select_editorial.add_argument("--mandatory-ledger", required=True, type=Path)
    select_editorial.add_argument("--policy", required=True, type=Path)
    select_editorial.add_argument("--entity-cache", required=True, type=Path, action="append")
    select_editorial.add_argument("--output", required=True, type=Path)
    cache_wikivoyage = subparsers.add_parser("cache-wikivoyage-pages")
    cache_wikivoyage.add_argument("--workspace", required=True, type=Path)
    cache_wikivoyage.add_argument("--page-policy", required=True, type=Path)
    extract_wikivoyage = subparsers.add_parser("extract-wikivoyage-see-do")
    extract_wikivoyage.add_argument("--page-cache", required=True, type=Path, action="append")
    extract_wikivoyage.add_argument("--output", required=True, type=Path)
    cache_wikivoyage_entities = subparsers.add_parser("cache-wikivoyage-entities")
    cache_wikivoyage_entities.add_argument("--workspace", required=True, type=Path)
    cache_wikivoyage_entities.add_argument("--evidence", required=True, type=Path)
    augment_wikivoyage = subparsers.add_parser("augment-research-seeds-with-wikivoyage")
    augment_wikivoyage.add_argument("--base-seeds", required=True, type=Path)
    augment_wikivoyage.add_argument("--mandatory-ledger", required=True, type=Path)
    augment_wikivoyage.add_argument("--wikivoyage-evidence", required=True, type=Path)
    augment_wikivoyage.add_argument("--entity-cache", required=True, type=Path, action="append")
    augment_wikivoyage.add_argument("--output", required=True, type=Path)
    locale_packs = subparsers.add_parser("materialize-locale-packs")
    locale_packs.add_argument("--selection", required=True, type=Path)
    locale_packs.add_argument("--output", required=True, type=Path)
    review_catalog = subparsers.add_parser("materialize-review-catalog")
    review_catalog.add_argument("--workspace", required=True, type=Path)
    review_catalog.add_argument("--selection", required=True, type=Path)
    review_catalog.add_argument("--locale-packs", required=True, type=Path)
    review_catalog.add_argument("--mandatory-ledger", required=True, type=Path)
    review_catalog.add_argument("--registry-schema", required=True, type=Path)
    review_catalog.add_argument("--output", required=True, type=Path)
    review_catalog.add_argument("--build-id", default="tr-istanbul-research-review-v1")
    review_catalog.add_argument("--exact-geometry-report", type=Path, action="append", default=[])
    audit_catalog = subparsers.add_parser("audit-review-catalog")
    audit_catalog.add_argument("--mandatory-ledger", required=True, type=Path)
    audit_catalog.add_argument("--review-catalog", required=True, type=Path)
    audit_catalog.add_argument("--output", required=True, type=Path)
    resolve_relation_geometry = subparsers.add_parser("resolve-exact-osm-relation-geometry")
    resolve_relation_geometry.add_argument("--source", required=True, type=Path)
    resolve_relation_geometry.add_argument("--relation-id", required=True, type=int)
    resolve_relation_geometry.add_argument("--wikidata-qid", required=True)
    resolve_relation_geometry.add_argument("--output-wkb", required=True, type=Path)
    resolve_relation_geometry.add_argument("--output-report", required=True, type=Path)

    args = parser.parse_args(argv)
    try:
        profile = load_profile(args.profile) if hasattr(args, "profile") else None
        if args.command == "check-disk":
            print(json.dumps(inspect_workspace(args.workspace, profile), indent=2, sort_keys=True))
            return 0
        if args.command == "init-workspace":
            pilot = load_pilot(args.pilot)
            state_file = initialize_workspace(args.workspace, profile, pilot)
            print(state_file)
            return 0
        if args.command == "begin-partition":
            checkpoint = begin_partition(
                args.workspace,
                profile,
                partition_id=args.partition_id,
                source_dataset_ids=args.source_dataset_id,
            )
            print(json.dumps(checkpoint.to_json(), ensure_ascii=False, indent=2, sort_keys=True))
            return 0
        if args.command == "acquire-source":
            checkpoint_path = args.workspace.resolve() / "checkpoints" / f"{args.partition_id}.json"
            if not checkpoint_path.exists():
                raise WorkspaceError(f"checkpoint does not exist: {args.partition_id}")
            from .partitions import PartitionCheckpoint

            checkpoint = PartitionCheckpoint.from_json(
                json.loads(checkpoint_path.read_text(encoding="utf-8"))
            )
            result = acquire_source(args.workspace, profile, checkpoint, load_source_descriptor(args.source))
            print(result)
            return 0
        if args.command == "record-network-acquisition-start":
            record_network_acquisition_started(args.workspace)
            print(json.dumps({"network_acquisition_started": True}, sort_keys=True))
            return 0
        if args.command == "freeze-foursquare-snapshot-metadata":
            result = freeze_os_places_snapshot_metadata(
                args.workspace, load_portal_access_file(args.credentials_file)
            )
            print(result)
            return 0
        if args.command == "acquire-foursquare-categories":
            checkpoint_path = args.workspace.resolve() / "checkpoints" / f"{args.partition_id}.json"
            if not checkpoint_path.exists():
                raise WorkspaceError(f"checkpoint does not exist: {args.partition_id}")
            from .partitions import PartitionCheckpoint

            checkpoint = PartitionCheckpoint.from_json(
                json.loads(checkpoint_path.read_text(encoding="utf-8"))
            )
            result = acquire_categories_snapshot(
                args.workspace, profile, checkpoint, load_portal_access_file(args.credentials_file)
            )
            print(result)
            return 0
        if args.command == "audit-foursquare-category-policy":
            result = write_category_policy_audit(args.category_source, args.workspace)
            print(result)
            return 0
        if args.command == "freeze-destination-geometry-evidence":
            descriptor = json.loads(args.source_descriptor.read_text(encoding="utf-8"))
            result = freeze_geojson_geometry(
                args.source_geojson, args.workspace, candidate_key=args.candidate_key, source_descriptor=descriptor
            )
            print(result)
            return 0
        if args.command == "validate-destination-geometry-benchmark":
            result = validate_geometry_benchmark(args.wkb, args.benchmark, args.workspace)
            print(result)
            return 0
        if args.command == "materialize-mandatory-benchmark":
            result = write_materialized_evidence(args.ledger, args.output)
            print(result)
            return 0
        if args.command == "cache-wikidata-editorial-discovery":
            query_cache = cache_discovery_response(args.query, args.workspace)
            mandatory_cache = cache_mandatory_entities(args.mandatory_ledger, args.workspace)
            print(json.dumps({"query_cache": str(query_cache), "mandatory_cache": str(mandatory_cache)}, sort_keys=True))
            return 0
        if args.command == "materialize-research-seeds":
            result = materialize_seeds(args.ledger, args.query_cache, args.mandatory_cache, args.output)
            print(result)
            return 0
        if args.command == "cache-wikidata-seed-entities":
            seed_payload = json.loads(args.seeds.read_text(encoding="utf-8"))
            paths = cache_qid_entities(
                [candidate["wikidata_qid"] for candidate in seed_payload["candidates"]],
                args.workspace,
                args.cache_name,
            )
            print(json.dumps([str(path) for path in paths], ensure_ascii=False))
            return 0
        if args.command == "select-editorial-candidates":
            result = materialize_final_selection(
                args.seeds, args.mandatory_ledger, args.policy, args.entity_cache, args.output
            )
            print(result)
            return 0
        if args.command == "cache-wikivoyage-pages":
            paths = cache_pages(args.page_policy, args.workspace)
            print(json.dumps([str(path) for path in paths], ensure_ascii=False))
            return 0
        if args.command == "extract-wikivoyage-see-do":
            result = extract_see_do_qids(args.page_cache, args.output)
            print(result)
            return 0
        if args.command == "cache-wikivoyage-entities":
            evidence = json.loads(args.evidence.read_text(encoding="utf-8"))
            paths = cache_qid_entities([record["wikidata_qid"] for record in evidence["records"]], args.workspace, "istanbul-wikivoyage-entities-v1")
            print(json.dumps([str(path) for path in paths], ensure_ascii=False))
            return 0
        if args.command == "augment-research-seeds-with-wikivoyage":
            result = materialize_wikivoyage_augmented_seeds(args.base_seeds, args.mandatory_ledger, args.wikivoyage_evidence, args.entity_cache, args.output)
            print(result)
            return 0
        if args.command == "materialize-locale-packs":
            result = materialize_locale_packs(args.selection, args.output)
            print(result)
            return 0
        if args.command == "materialize-review-catalog":
            result = materialize_review_catalog(
                args.workspace, args.selection, args.locale_packs, args.mandatory_ledger,
                args.registry_schema, args.output, args.build_id, args.exact_geometry_report,
            )
            print(result)
            return 0
        if args.command == "audit-review-catalog":
            result = audit_review_catalog(args.mandatory_ledger, args.review_catalog, args.output)
            print(result)
            return 0
        if args.command == "resolve-exact-osm-relation-geometry":
            wkb, report = resolve_exact_relation_geometry(
                args.source, args.relation_id, args.wikidata_qid, args.output_wkb, args.output_report
            )
            print(json.dumps({"wkb": str(wkb), "report": str(report)}, sort_keys=True))
            return 0
        checkpoint = transition_partition(
            args.workspace,
            profile,
            partition_id=args.partition_id,
            next_state=args.next_state,
            reason=args.reason,
        )
        print(json.dumps(checkpoint.to_json(), ensure_ascii=False, indent=2, sort_keys=True))
        return 0
    except (WorkspaceError, AcquisitionError, MandatoryBenchmarkError, EditorialDiscoveryError) as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
