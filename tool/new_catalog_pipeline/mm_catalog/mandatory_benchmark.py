"""Validate and materialize the research-first mandatory landmark benchmark."""
from __future__ import annotations

import hashlib
import json
from datetime import datetime, timezone
from pathlib import Path


class MandatoryBenchmarkError(ValueError):
    pass


def load_ledger(path: Path) -> dict:
    ledger = json.loads(path.read_text(encoding="utf-8"))
    if ledger.get("format") != "memory-map-mandatory-identity-ledger-v1":
        raise MandatoryBenchmarkError("unexpected mandatory ledger format")
    records = ledger.get("records")
    if not isinstance(records, list) or not records:
        raise MandatoryBenchmarkError("mandatory ledger must contain records")
    seen: set[str] = set()
    for record in records:
        key = record.get("benchmark_key")
        qids = record.get("wikidata_qids")
        if not isinstance(key, str) or not key or key in seen:
            raise MandatoryBenchmarkError("mandatory benchmark keys must be unique and nonempty")
        seen.add(key)
        if record.get("resolution", "").startswith("resolved") is False:
            raise MandatoryBenchmarkError(f"mandatory record {key} is not resolved")
        if not isinstance(qids, list) or not qids or any(
            not isinstance(qid, str) or not qid.startswith("Q") or not qid[1:].isdigit()
            for qid in qids
        ):
            raise MandatoryBenchmarkError(f"mandatory record {key} needs exact Wikidata QID(s)")
    return ledger


def expected_qids(ledger: dict) -> set[str]:
    return {qid for record in ledger["records"] for qid in record["wikidata_qids"]}


def assert_complete_representation(ledger: dict, represented_qids: set[str]) -> None:
    missing = expected_qids(ledger) - represented_qids
    if missing:
        raise MandatoryBenchmarkError(
            "mandatory landmark recall failed; missing exact identities: " + ", ".join(sorted(missing))
        )


def write_materialized_evidence(ledger_path: Path, output_path: Path) -> Path:
    ledger = load_ledger(ledger_path)
    payload = {
        "format": "memory-map-mandatory-benchmark-materialization-v1",
        "created_at_utc": datetime.now(timezone.utc).isoformat(),
        "source_ledger_sha256": hashlib.sha256(ledger_path.read_bytes()).hexdigest(),
        "destination_id": ledger["destination_id"],
        "records": ledger["records"],
        "quality_gate": "all exact QIDs must be present in selected candidates or the build fails closed",
    }
    output_path.parent.mkdir(parents=True, exist_ok=True)
    if output_path.exists():
        raise MandatoryBenchmarkError(f"refusing to overwrite evidence: {output_path}")
    output_path.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return output_path
