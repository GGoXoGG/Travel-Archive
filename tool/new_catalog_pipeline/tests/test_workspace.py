from __future__ import annotations

import json
import io
from hashlib import sha256
from pathlib import Path
import tempfile
import unittest
import sqlite3
from unittest.mock import patch
import fcntl

from mm_catalog.workspace import (
    LowDiskProfile,
    WorkspaceError,
    initialize_workspace,
    load_pilot,
    record_network_acquisition_started,
)
from mm_catalog.identity import (
    IdentityError,
    allocate_or_reuse,
    initialize_registry,
    record_redirect,
    register_entity,
    validate_canonical_id,
)
from mm_catalog.provenance import ProvenanceError, append_source, create_manifest
from mm_catalog.partitions import begin_partition, transition_partition
from mm_catalog.acquisition import AcquisitionError, SourceDescriptor, acquire_source
from mm_catalog.foursquare import (
    FSQ_PORTAL_TOKEN_ENV,
    FSQ_OS_PLACES_ICEBERG_ENDPOINT,
    FoursquareCredentialError,
    FoursquarePortalAccess,
    duckdb_iceberg_statements,
    _decode_utf8_hex,
    _decode_number_hex,
    load_portal_access_file,
)
from mm_catalog.category_policy import (
    CONDITIONAL_INCLUDE_NAMES,
    HARD_INCLUDE_NAMES,
    classify_category,
)
from mm_catalog.destination_scope import candidate_scan_is_permitted, load_destination_scope_ledger
from mm_catalog.mandatory_benchmark import (
    MandatoryBenchmarkError,
    assert_complete_representation,
    expected_qids,
    load_ledger,
)


ROOT = Path(__file__).resolve().parents[1]


class WorkspaceContractTest(unittest.TestCase):
    def setUp(self) -> None:
        self.profile = LowDiskProfile.from_json(
            json.loads((ROOT / "config" / "low_disk.json").read_text(encoding="utf-8"))
        )
        self.pilot = load_pilot(ROOT / "config" / "pilot_tr_plus_9.json")

    def test_pilot_has_exactly_nine_challenges(self) -> None:
        self.assertEqual(9, len(self.pilot["challenge_destinations"]))
        self.assertEqual("TR", self.pilot["country_seed"]["country_id"])

    def test_destination_scope_queue_blocks_candidate_scans_without_geometry(self) -> None:
        queue = json.loads(
            (ROOT / "config" / "pilot_destination_scope_queue.json").read_text(encoding="utf-8")
        )
        self.assertEqual("boundary_evidence_required_before_foursquare_candidate_scan", queue["status"])
        self.assertEqual(
            [entry["candidate_key"] for entry in self.pilot["challenge_destinations"]],
            [entry["candidate_key"] for entry in queue["destinations"]],
        )

    def test_istanbul_is_geometry_ready_but_cappadocia_remains_scan_blocked(self) -> None:
        ledger = load_destination_scope_ledger(
            ROOT / "config" / "pilot_destination_scope_ledger_v1.json"
        )
        entries = {entry["candidate_key"]: entry for entry in ledger["destinations"]}
        istanbul = entries["tr:istanbul"]
        cappadocia = entries["tr:cappadocia"]
        self.assertIn("Adalar and all other official island components", istanbul["included_places"])
        self.assertIn("Bosphorus corridor", istanbul["priority_areas"])
        self.assertIn("Ihlara Valley", cappadocia["explicitly_excluded_places"])
        self.assertEqual(["Kaymaklı", "Derinkuyu", "Soğanlı"], cappadocia["satellite_polygons"])
        self.assertTrue(candidate_scan_is_permitted(istanbul))
        self.assertFalse(candidate_scan_is_permitted(cappadocia))

    def test_pilot_source_plan_has_no_world_mirror_or_runtime_credential(self) -> None:
        source_plan = json.loads(
            (ROOT / "config" / "pilot_source_plan.json").read_text(encoding="utf-8")
        )
        self.assertFalse(source_plan["policy"]["download_world_mirrors"])
        fsq = next(
            source for source in source_plan["sources"]
            if source["dataset_id"] == "fsq-os-places-portal-release"
        )
        self.assertEqual(
            "enabled_for_frozen_category_first_destination_bounded_intake_pending_license_publication_review",
            fsq["shipping_status"],
        )
        categories = next(
            source for source in source_plan["sources"]
            if source["dataset_id"] == "fsq-os-categories-portal-release"
        )
        self.assertEqual("places.datasets.categories_os", categories["table"])
        self.assertEqual("acquired_pending_license_publication_review", categories["shipping_status"])

    def test_foursquare_candidate_admission_forbids_bulk_review_ingest(self) -> None:
        admission = json.loads(
            (ROOT / "config" / "fsq_candidate_admission.json").read_text(encoding="utf-8")
        )
        self.assertIn("bulk_ingest_of_review_categories", admission["forbidden"])
        self.assertEqual(
            ["fsq_place_id", "fsq_category_ids", "latitude", "longitude", "country"],
            admission["initial_projection_columns"],
        )
        self.assertEqual(["date_closed"], admission["filter_only_columns"])

    def test_destination_execution_contract_forbids_fsq_only_discovery(self) -> None:
        contract = json.loads((ROOT / "config" / "destination_execution_contract.json").read_text())
        self.assertEqual(1200, contract["destination_wall_clock_budget_seconds"])
        self.assertEqual("forbidden", contract["fsq"]["direct_destination_discovery"])
        self.assertEqual("forbidden", contract["fsq"]["iceberg_destination_scan"])
        self.assertEqual(150, contract["fsq"]["max_enrichment_candidates"])

    def test_research_first_contract_forbids_bulk_osm_and_fsq_poi_discovery(self) -> None:
        contract = json.loads((ROOT / "config" / "destination_research_contract.json").read_text())
        discovery = contract["candidate_discovery"]
        self.assertEqual("forbidden", discovery["bulk_osm_poi_ingestion"])
        self.assertEqual("forbidden", discovery["bulk_foursquare_poi_ingestion"])
        self.assertEqual("forbidden", discovery["foursquare_only_discovery"])
        self.assertEqual(250, contract["selection"]["research_seed_max"])

    def test_istanbul_mandatory_landmarks_have_exact_identities_and_fail_closed_on_omission(self) -> None:
        ledger = load_ledger(
            ROOT / "config" / "benchmarks" / "istanbul_mandatory_identity_ledger_v1.json"
        )
        self.assertEqual(17, len(ledger["records"]))
        qids = expected_qids(ledger)
        self.assertIn("Q274141", qids)
        self.assertIn("Q35958", qids)
        self.assertIn("Q985842", qids)
        self.assertIn("Q48796", qids)
        with self.assertRaises(MandatoryBenchmarkError):
            assert_complete_representation(ledger, qids - {"Q274141"})

    def test_fener_balat_geometry_cannot_be_silently_substituted_from_balat(self) -> None:
        decision = json.loads(
            (ROOT / "config" / "benchmarks" / "istanbul_fener_balat_geometry_decision_v1.json").read_text()
        )
        self.assertEqual(
            "blocked_requires_reviewer_approved_editorial_multipolygon", decision["status"]
        )
        self.assertIn("Balat-only substitution", decision["forbidden_next_steps"])

    def test_workspace_is_resumable_and_preserves_scope(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            workspace = Path(temporary) / "catalog-work"
            state = initialize_workspace(workspace, self.profile, self.pilot)
            self.assertTrue(state.exists())
            self.assertTrue((workspace / "manifests" / "pilot_scope.json").exists())
            self.assertEqual(state, initialize_workspace(workspace, self.profile, self.pilot))

    def test_network_boundary_is_persisted_before_acquisition(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            workspace = Path(temporary) / "catalog-work"
            initialize_workspace(workspace, self.profile, self.pilot)
            record_network_acquisition_started(workspace)
            state = json.loads((workspace / ".memory-map-catalog-workspace.json").read_text(encoding="utf-8"))
            self.assertTrue(state["network_acquisition_started"])

    def test_non_memory_map_directory_is_never_adopted(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            workspace = Path(temporary) / "foreign-work"
            workspace.mkdir()
            (workspace / "important.txt").write_text("do not touch", encoding="utf-8")
            with self.assertRaises(WorkspaceError):
                initialize_workspace(workspace, self.profile, self.pilot)

    def test_profile_rejects_parallel_low_disk_builds(self) -> None:
        invalid = json.loads((ROOT / "config" / "low_disk.json").read_text(encoding="utf-8"))
        invalid["processing"]["max_concurrent_partitions"] = 2
        with self.assertRaises(WorkspaceError):
            LowDiskProfile.from_json(invalid)

    def test_profile_rejects_an_unapproved_free_space_floor(self) -> None:
        invalid = json.loads((ROOT / "config" / "low_disk.json").read_text(encoding="utf-8"))
        invalid["workspace"]["stop_if_free_below_gb"] = 2
        with self.assertRaises(WorkspaceError):
            LowDiskProfile.from_json(invalid)

    def test_opaque_id_allocation_retries_without_derivation(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            registry = Path(temporary) / "canonical_registry.sqlite"
            initialize_registry(registry, ROOT / "schema" / "canonical_registry.sql")
            with sqlite3.connect(registry) as connection:
                build_id = "pilot-build-1"
                digest = "a" * 64
                connection.execute(
                    "INSERT INTO registry_builds VALUES(?,?,?,?,?,?,?,?,?)",
                    (build_id, digest, digest, digest, "sha256:" + "b" * 64, digest, 0, "2026-08-01T00:00:00Z", "started"),
                )
                key = "c" * 64
                first = allocate_or_reuse(
                    connection,
                    allocation_key_hash=key,
                    entity_kind="poi",
                    build_id=build_id,
                    allocated_at_utc="2026-08-01T00:00:00Z",
                )
                second = allocate_or_reuse(
                    connection,
                    allocation_key_hash=key,
                    entity_kind="poi",
                    build_id=build_id,
                    allocated_at_utc="2026-08-01T00:00:00Z",
                )
            self.assertEqual(first, second)
            self.assertTrue(validate_canonical_id("poi", first))

    def test_registry_initialization_is_idempotent_but_rejects_a_foreign_database(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            registry = Path(temporary) / "canonical_registry.sqlite"
            initialize_registry(registry, ROOT / "schema" / "canonical_registry.sql")
            initialize_registry(registry, ROOT / "schema" / "canonical_registry.sql")
            foreign = Path(temporary) / "foreign.sqlite"
            with sqlite3.connect(foreign) as connection:
                connection.execute("CREATE TABLE unrelated(value TEXT)")
            with self.assertRaises(IdentityError):
                initialize_registry(foreign, ROOT / "schema" / "canonical_registry.sql")

    def test_canonical_redirect_cycle_fails_closed(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            registry = Path(temporary) / "canonical_registry.sqlite"
            initialize_registry(registry, ROOT / "schema" / "canonical_registry.sql")
            with sqlite3.connect(registry) as connection:
                build_id = "pilot-build-1"
                digest = "a" * 64
                connection.execute(
                    "INSERT INTO registry_builds VALUES(?,?,?,?,?,?,?,?,?)",
                    (build_id, digest, digest, digest, "sha256:" + "b" * 64, digest, 0, "2026-08-01T00:00:00Z", "started"),
                )
                first = register_entity(
                    connection,
                    allocation_key_hash="1" * 64,
                    entity_kind="poi",
                    build_id=build_id,
                    allocated_at_utc="2026-08-01T00:00:00Z",
                    created_reason="fixture",
                )
                second = register_entity(
                    connection,
                    allocation_key_hash="2" * 64,
                    entity_kind="poi",
                    build_id=build_id,
                    allocated_at_utc="2026-08-01T00:00:00Z",
                    created_reason="fixture",
                )
                record_redirect(
                    connection,
                    old_id=first,
                    current_id=second,
                    resolution="redirect",
                    build_id=build_id,
                    reason_code="fixture_merge",
                )
                with self.assertRaises(IdentityError):
                    record_redirect(
                        connection,
                        old_id=second,
                        current_id=first,
                        resolution="redirect",
                        build_id=build_id,
                        reason_code="fixture_cycle",
                    )

    def test_source_manifest_requires_lineage_and_unique_dataset_id(self) -> None:
        digest = "a" * 64
        manifest = create_manifest(
            build_id="pilot-build-1",
            build_environment_sha256=digest,
            config_hashes={"low_disk": digest},
        )
        source = {
            "dataset_id": "overture-pilot-tr-v1",
            "name": "Overture pilot partition",
            "version": "v1",
            "retrieved_at_utc": "2026-08-01T00:00:00Z",
            "sha256": digest,
            "license_id": "review-required",
            "role": "candidate",
            "accepted_for_shipping": False,
            "top_level_dataset": "Overture",
            "upstream_provider": "Overture",
            "lineage_group": "overture",
        }
        append_source(manifest, source)
        with self.assertRaises(ProvenanceError):
            append_source(manifest, source)

    def test_partition_checkpoint_is_resumable_and_transition_guarded(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            workspace = Path(temporary) / "catalog-work"
            initialize_workspace(workspace, self.profile, self.pilot)
            planned = begin_partition(
                workspace,
                self.profile,
                partition_id="tr-istanbul-001",
                source_dataset_ids=["overture-pilot-tr-v1"],
            )
            self.assertEqual("planned", planned.state)
            acquiring = transition_partition(
                workspace,
                self.profile,
                partition_id=planned.partition_id,
                next_state="acquiring",
            )
            self.assertEqual("acquiring", acquiring.state)
            with self.assertRaises(WorkspaceError):
                transition_partition(
                    workspace,
                    self.profile,
                    partition_id=planned.partition_id,
                    next_state="published",
                )

    def test_source_descriptor_requires_https_hash_and_safe_id(self) -> None:
        source = {
            "dataset_id": "overture-pilot-tr-v1",
            "name": "Overture pilot partition",
            "version": "v1",
            "url": "https://example.invalid/pilot.parquet",
            "expected_sha256": "a" * 64,
            "license_id": "license-review-required",
            "role": "candidate",
            "accepted_for_shipping": False,
            "top_level_dataset": "Overture",
            "upstream_provider": "Overture",
            "lineage_group": "overture",
        }
        self.assertEqual("overture-pilot-tr-v1", SourceDescriptor.from_json(source).dataset_id)
        source["url"] = "http://example.invalid/pilot.parquet"
        with self.assertRaises(AcquisitionError):
            SourceDescriptor.from_json(source)

    def test_acquisition_freezes_only_the_expected_hash(self) -> None:
        payload = b"small immutable pilot fixture"
        descriptor = SourceDescriptor.from_json(
            {
                "dataset_id": "fixture-source-v1",
                "name": "fixture source",
                "version": "v1",
                "url": "https://example.invalid/fixture",
                "expected_sha256": sha256(payload).hexdigest(),
                "license_id": "fixture-license",
                "role": "candidate",
                "accepted_for_shipping": False,
                "top_level_dataset": "fixture",
                "upstream_provider": "fixture",
                "lineage_group": "fixture",
            }
        )

        class Response:
            status = 200
            headers = {"Content-Length": str(len(payload))}

            def __init__(self) -> None:
                self._stream = io.BytesIO(payload)

            def read(self, size: int) -> bytes:
                return self._stream.read(size)

            def __enter__(self):
                return self

            def __exit__(self, exc_type, exc, traceback) -> None:
                return None

        with tempfile.TemporaryDirectory() as temporary:
            workspace = Path(temporary) / "catalog-work"
            initialize_workspace(workspace, self.profile, self.pilot)
            checkpoint = begin_partition(
                workspace,
                self.profile,
                partition_id="fixture-001",
                source_dataset_ids=[descriptor.dataset_id],
            )
            checkpoint = transition_partition(
                workspace,
                self.profile,
                partition_id=checkpoint.partition_id,
                next_state="acquiring",
            )
            with patch("mm_catalog.acquisition.urlopen", return_value=Response()):
                path = acquire_source(workspace, self.profile, checkpoint, descriptor)
            self.assertEqual(payload, path.read_bytes())
            self.assertFalse(path.with_suffix(".part").exists())
            metadata = json.loads(path.with_suffix(".source.acquisition.json").read_text(encoding="utf-8"))
            self.assertEqual(sha256(payload).hexdigest(), metadata["actual_sha256"])

    def test_source_descriptor_accepts_official_md5_when_sha256_is_not_published(self) -> None:
        descriptor = SourceDescriptor.from_json(
            {
                "dataset_id": "geofabrik-turkey-260731-osm-pbf",
                "name": "Turkey OSM extract",
                "version": "2026-07-31",
                "url": "https://download.geofabrik.de/europe/turkey-260731.osm.pbf",
                "expected_md5": "0" * 32,
                "license_id": "ODbL-1.0",
                "role": "candidate",
                "accepted_for_shipping": False,
                "top_level_dataset": "OpenStreetMap via Geofabrik",
                "upstream_provider": "OpenStreetMap",
                "lineage_group": "osm",
            }
        )
        self.assertIsNone(descriptor.expected_sha256)
        self.assertEqual("0" * 32, descriptor.expected_md5)

    def test_acquisition_resumes_when_a_response_ends_before_declared_length(self) -> None:
        payload = b"abcd"
        descriptor = SourceDescriptor.from_json(
            {
                "dataset_id": "range-fixture-v1",
                "name": "range fixture",
                "version": "v1",
                "url": "https://example.invalid/range",
                "expected_sha256": sha256(payload).hexdigest(),
                "license_id": "fixture-license",
                "role": "candidate",
                "accepted_for_shipping": False,
                "top_level_dataset": "fixture",
                "upstream_provider": "fixture",
                "lineage_group": "fixture",
            }
        )

        class Response:
            def __init__(self, *, body: bytes, status: int, headers: dict[str, str]) -> None:
                self.status = status
                self.headers = headers
                self._stream = io.BytesIO(body)

            def read(self, size: int) -> bytes:
                return self._stream.read(size)

            def __enter__(self):
                return self

            def __exit__(self, exc_type, exc, traceback) -> None:
                return None

        with tempfile.TemporaryDirectory() as temporary:
            workspace = Path(temporary) / "catalog-work"
            initialize_workspace(workspace, self.profile, self.pilot)
            checkpoint = begin_partition(
                workspace,
                self.profile,
                partition_id="range-001",
                source_dataset_ids=[descriptor.dataset_id],
            )
            checkpoint = transition_partition(
                workspace,
                self.profile,
                partition_id=checkpoint.partition_id,
                next_state="acquiring",
            )
            responses = [
                Response(body=b"ab", status=200, headers={"Content-Length": "4"}),
                Response(body=b"cd", status=206, headers={"Content-Length": "2", "Content-Range": "bytes 2-3/4"}),
            ]
            with patch("mm_catalog.acquisition.urlopen", side_effect=responses):
                path = acquire_source(workspace, self.profile, checkpoint, descriptor)
            self.assertEqual(payload, path.read_bytes())

    def test_acquisition_rejects_a_concurrent_writer(self) -> None:
        descriptor = SourceDescriptor.from_json(
            {
                "dataset_id": "locked-fixture-v1",
                "name": "locked fixture",
                "version": "v1",
                "url": "https://example.invalid/locked",
                "expected_sha256": "a" * 64,
                "license_id": "fixture-license",
                "role": "candidate",
                "accepted_for_shipping": False,
                "top_level_dataset": "fixture",
                "upstream_provider": "fixture",
                "lineage_group": "fixture",
            }
        )
        with tempfile.TemporaryDirectory() as temporary:
            workspace = Path(temporary) / "catalog-work"
            initialize_workspace(workspace, self.profile, self.pilot)
            checkpoint = begin_partition(
                workspace,
                self.profile,
                partition_id="locked-001",
                source_dataset_ids=[descriptor.dataset_id],
            )
            checkpoint = transition_partition(
                workspace,
                self.profile,
                partition_id=checkpoint.partition_id,
                next_state="acquiring",
            )
            lock_path = workspace / "raw" / checkpoint.partition_id / f"{descriptor.dataset_id}.acquire.lock"
            lock_path.parent.mkdir(parents=True, exist_ok=True)
            with lock_path.open("a+", encoding="utf-8") as lock:
                fcntl.flock(lock.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
                with self.assertRaises(AcquisitionError):
                    acquire_source(workspace, self.profile, checkpoint, descriptor)

    def test_frozen_turkey_extract_descriptor_has_verified_release_checksum(self) -> None:
        descriptor = SourceDescriptor.from_json(
            json.loads(
                (ROOT / "config" / "sources" / "geofabrik-turkey-260731-osm-pbf.json").read_text(encoding="utf-8")
            )
        )
        self.assertEqual("d7adbe00503740c2664f0b284427dd7a", descriptor.expected_md5)

    def test_foursquare_token_is_builder_only_and_not_represented(self) -> None:
        with self.assertRaises(FoursquareCredentialError):
            FoursquarePortalAccess.from_environment({})
        token = "temporary-test-token"
        access = FoursquarePortalAccess.from_environment({FSQ_PORTAL_TOKEN_ENV: token})
        self.assertEqual({"builder_token_configured": True}, access.status())
        self.assertNotIn(token, repr(access))

    def test_foursquare_uses_the_verified_portal_iceberg_contract(self) -> None:
        statements = duckdb_iceberg_statements(warehouse="os_places", catalog_alias="fsq")
        self.assertIn(FSQ_OS_PLACES_ICEBERG_ENDPOINT, statements[-1])
        self.assertNotIn("TOKEN", "\n".join(statements))
        with self.assertRaises(FoursquareCredentialError):
            duckdb_iceberg_statements(warehouse="not-safe-name", catalog_alias="fsq")

    def test_foursquare_credential_file_requires_private_permissions(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            path = Path(temporary) / "credentials.env"
            path.write_text(f"{FSQ_PORTAL_TOKEN_ENV}=test-token\n", encoding="utf-8")
            path.chmod(0o600)
            self.assertEqual("test-token", load_portal_access_file(path).token)
            path.chmod(0o644)
            with self.assertRaises(FoursquareCredentialError):
                load_portal_access_file(path)

    def test_foursquare_country_stat_decoding_is_deterministic(self) -> None:
        self.assertEqual("TR", _decode_utf8_hex("5452"))
        self.assertIsNone(_decode_utf8_hex("FF"))
        self.assertEqual(42.5, _decode_number_hex("34322E35"))

    def test_foursquare_category_policy_fails_closed_to_review(self) -> None:
        self.assertEqual(26, len(HARD_INCLUDE_NAMES))
        self.assertEqual(34, len(CONDITIONAL_INCLUDE_NAMES))
        self.assertEqual(("hard_include", "exact_tourism_core_leaf_category"), classify_category("Museum"))
        self.assertEqual(("review", "conditional_term:bar"), classify_category("Beach Bar"))
        self.assertEqual(("exclude", "exclude_term:office"), classify_category("Business > Office"))
        self.assertEqual(("review", "unclassified_requires_human_review"), classify_category("Beer Garden"))
        self.assertEqual(("review", "unclassified_requires_human_review"), classify_category("Other > Unknown"))


if __name__ == "__main__":
    unittest.main()
