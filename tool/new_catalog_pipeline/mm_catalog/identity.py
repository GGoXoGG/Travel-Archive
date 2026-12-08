"""Opaque canonical ID allocation backed by the persistent V3 ledger."""

from __future__ import annotations

from hashlib import sha256
import os
from pathlib import Path
import re
import sqlite3
from typing import Literal


EntityKind = Literal["destination", "poi"]
ALPHABET = "0123456789abcdefghjkmnpqrstvwxyz"
PREFIX = {"destination": "mm_d_", "poi": "mm_p_"}
ID_RE = {
    "destination": re.compile(r"^mm_d_[0-7][0-9a-hjkmnp-tv-z]{25}$"),
    "poi": re.compile(r"^mm_p_[0-7][0-9a-hjkmnp-tv-z]{25}$"),
}


class IdentityError(RuntimeError):
    """Raised for invalid or inconsistent canonical identity state."""


def initialize_registry(path: Path, schema_path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    if path.exists():
        with sqlite3.connect(path) as connection:
            application_id = connection.execute("PRAGMA application_id").fetchone()[0]
            if application_id != 1296912967:
                raise IdentityError(f"refusing to adopt a non-Memory-Map registry: {path}")
        return
    with sqlite3.connect(path) as connection:
        connection.executescript(schema_path.read_text(encoding="utf-8"))


def allocate_or_reuse(
    connection: sqlite3.Connection,
    *,
    allocation_key_hash: str,
    entity_kind: EntityKind,
    build_id: str,
    allocated_at_utc: str,
) -> str:
    """Return the persistent ID for one acceptance decision.

    `allocation_key_hash` is a retry lookup key, never an ID derivation input.
    The generated 128 bits are drawn only when no ledger entry exists.
    """
    if entity_kind not in PREFIX:
        raise IdentityError(f"unsupported entity kind: {entity_kind}")
    if not re.fullmatch(r"[a-f0-9]{64}", allocation_key_hash):
        raise IdentityError("allocation_key_hash must be a lowercase SHA-256 hex digest")

    existing = connection.execute(
        "SELECT entity_kind, canonical_id FROM id_allocation_ledger WHERE allocation_key_hash=?",
        (allocation_key_hash,),
    ).fetchone()
    if existing is not None:
        if existing[0] != entity_kind:
            raise IdentityError("retry allocation key changed entity kind")
        return str(existing[1])

    while True:
        random_bytes = os.urandom(16)
        canonical_id = PREFIX[entity_kind] + _encode_crockford_128(random_bytes)
        try:
            connection.execute(
                """
                INSERT INTO id_allocation_ledger(
                  allocation_key_hash, entity_kind, canonical_id, random_bytes_sha256,
                  allocated_at_build, allocated_at_utc, allocation_state
                ) VALUES (?, ?, ?, ?, ?, ?, 'reserved')
                """,
                (
                    allocation_key_hash,
                    entity_kind,
                    canonical_id,
                    sha256(random_bytes).hexdigest(),
                    build_id,
                    allocated_at_utc,
                ),
            )
            return canonical_id
        except sqlite3.IntegrityError as exc:
            # A canonical-ID collision is cryptographically negligible but must
            # be retried; any other uniqueness failure is a contract violation.
            if "canonical_id" not in str(exc):
                raise IdentityError(f"ledger allocation failed: {exc}") from exc


def register_entity(
    connection: sqlite3.Connection,
    *,
    allocation_key_hash: str,
    entity_kind: EntityKind,
    build_id: str,
    allocated_at_utc: str,
    created_reason: str,
) -> str:
    """Allocate if necessary, then make the opaque ID a canonical entity.

    A process may fail after reserving a ledger row but before it registers an
    entity. Repeating the same decision safely consumes that exact reservation.
    """
    canonical_id = allocate_or_reuse(
        connection,
        allocation_key_hash=allocation_key_hash,
        entity_kind=entity_kind,
        build_id=build_id,
        allocated_at_utc=allocated_at_utc,
    )
    existing = connection.execute(
        "SELECT entity_kind FROM canonical_entities WHERE canonical_id=?", (canonical_id,)
    ).fetchone()
    if existing is not None:
        if existing[0] != entity_kind:
            raise IdentityError("canonical entity kind changed after allocation")
        return canonical_id
    try:
        connection.execute(
            """
            INSERT INTO canonical_entities(
              canonical_id, entity_kind, allocation_key_hash, lifecycle_state,
              first_seen_build, last_seen_build, created_reason
            ) VALUES (?, ?, ?, 'active', ?, ?, ?)
            """,
            (canonical_id, entity_kind, allocation_key_hash, build_id, build_id, created_reason),
        )
        connection.execute(
            "UPDATE id_allocation_ledger SET allocation_state='assigned' WHERE allocation_key_hash=?",
            (allocation_key_hash,),
        )
    except sqlite3.IntegrityError as exc:
        raise IdentityError(f"canonical entity registration failed: {exc}") from exc
    return canonical_id


def record_redirect(
    connection: sqlite3.Connection,
    *,
    old_id: str,
    current_id: str | None,
    resolution: Literal["redirect", "historical_snapshot", "removed"],
    build_id: str,
    reason_code: str,
) -> None:
    """Record a same-kind, acyclic historical resolution or fail closed."""
    try:
        connection.execute(
            """
            INSERT INTO canonical_redirects(old_id,current_id,resolution,build_id,reason_code)
            VALUES (?, ?, ?, ?, ?)
            """,
            (old_id, current_id, resolution, build_id, reason_code),
        )
    except sqlite3.IntegrityError as exc:
        raise IdentityError(f"redirect rejected by canonical registry: {exc}") from exc


def validate_canonical_id(entity_kind: EntityKind, canonical_id: str) -> bool:
    return bool(ID_RE[entity_kind].fullmatch(canonical_id))


def _encode_crockford_128(raw: bytes) -> str:
    if len(raw) != 16:
        raise IdentityError("canonical ID entropy must be exactly 128 bits")
    number = int.from_bytes(raw, byteorder="big", signed=False)
    encoded = ["0"] * 26
    for index in range(25, -1, -1):
        number, remainder = divmod(number, 32)
        encoded[index] = ALPHABET[remainder]
    value = "".join(encoded)
    if value[0] not in "01234567":
        raise IdentityError("128-bit Base32 overflow")
    return value
