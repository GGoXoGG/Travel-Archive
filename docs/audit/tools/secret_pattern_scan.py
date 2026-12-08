#!/usr/bin/env python3
"""Fail-closed, redacted source credential-pattern scanner."""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
from collections import Counter
from dataclasses import dataclass
from pathlib import Path, PurePosixPath
from typing import Iterable

REDACTED = "<REDACTED>"
ALLOWLIST_VERSION = 1

# Directory exclusions are exact names and are always made visible in the JSON
# report. Application source, tests, tools, and legacy source are not excluded.
EXCLUDED_DIRECTORY_REASONS = {
    ".credential-gate": "local_security_gate_input",
    ".dart_tool": "generated_or_dependency_cache",
    ".git": "vcs_metadata",
    ".gradle": "generated_or_dependency_cache",
    ".hg": "vcs_metadata",
    ".idea": "local_ide_state",
    ".pub-cache": "generated_or_dependency_cache",
    ".secrets": "local_security_gate_input",
    ".svn": "vcs_metadata",
    ".venv": "generated_or_dependency_cache",
    "__pycache__": "generated_or_dependency_cache",
    "build": "generated_build_output",
    "coverage": "generated_build_output",
    "dist": "generated_build_output",
    "node_modules": "generated_or_dependency_cache",
    "out": "generated_build_output",
    "venv": "generated_or_dependency_cache",
}
AUDIT_SCOPE = PurePosixPath("docs/audit")
AUDIT_SCOPE_REASON = "non_production_audit_evidence"

# This is intentionally broad for source, configuration, scripts, and textual
# fixtures. Unsupported suffixes remain visible in the report instead of being
# silently ignored.
TEXT_SUFFIXES = {
    ".arb",
    ".bash",
    ".c",
    ".cc",
    ".cfg",
    ".cjs",
    ".conf",
    ".cpp",
    ".cs",
    ".css",
    ".csv",
    ".dart",
    ".diff",
    ".env",
    ".fish",
    ".geojson",
    ".go",
    ".gradle",
    ".groovy",
    ".h",
    ".htm",
    ".html",
    ".ini",
    ".java",
    ".js",
    ".json",
    ".json5",
    ".jsx",
    ".kt",
    ".kts",
    ".lock",
    ".m",
    ".markdown",
    ".md",
    ".mjs",
    ".mm",
    ".patch",
    ".php",
    ".plist",
    ".properties",
    ".ps1",
    ".py",
    ".rb",
    ".rs",
    ".rst",
    ".sh",
    ".sql",
    ".svg",
    ".swift",
    ".toml",
    ".ts",
    ".tsv",
    ".tsx",
    ".txt",
    ".xcconfig",
    ".xcprivacy",
    ".xcscheme",
    ".xml",
    ".yaml",
    ".yml",
    ".zsh",
}
TEXT_FILE_NAMES = {
    ".env",
    ".gitattributes",
    ".gitignore",
    ".npmrc",
    ".pypirc",
    "Dockerfile",
    "Gemfile",
    "Makefile",
    "Podfile",
    "Rakefile",
}
CONFIG_BARE_VALUE_SUFFIXES = {
    ".cfg",
    ".conf",
    ".env",
    ".ini",
    ".json",
    ".json5",
    ".properties",
    ".toml",
    ".yaml",
    ".yml",
}

GOOGLE_API_KEY_RE = re.compile(r"AIza[0-9A-Za-z_-]{30,}")
JWT_RE = re.compile(
    r"eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{8,}"
)
STRING_LITERAL_RE = re.compile(
    r"(?P<quote>['\"])(?P<value>(?:\\.|(?!(?P=quote)).)*)(?P=quote)"
)
ASSIGNMENT_RE = re.compile(
    r"(?:"
    r"(?P<quote>['\"])(?P<quoted_identifier>[A-Za-z_][A-Za-z0-9_.-]*)(?P=quote)"
    r"|(?P<bare_identifier>[A-Za-z_][A-Za-z0-9_-]*)"
    r")\s*[:=]\s*(?P<rhs>.*)"
)
GETTER_RE = re.compile(r"\bget\s+(?P<identifier>[A-Za-z_][A-Za-z0-9_]*)\b")
FUNCTION_RE = re.compile(
    r"\b(?P<identifier>[A-Za-z_][A-Za-z0-9_]*)\s*\([^;{}]*\)"
    r"\s*(?:async\s*)?(?:\{|=>)"
)
DEFAULT_VALUE_RE = re.compile(r"\bdefaultValue\s*:\s*(?P<rhs>.*)")
DIRECT_LITERAL_RHS_RE = re.compile(r"^\s*(?:const\s+)?r?['\"]")
DIRECT_COLLECTION_RHS_RE = re.compile(
    r"^\s*(?:const\s+)?(?:<[^>\n]+>\s*)?[\[{]"
)
RETURN_LITERAL_RE = re.compile(
    r"(?:\breturn\s+|=>\s*)(?P<rhs>(?:const\s+)?r?['\"].*)"
)
URL_CREDENTIAL_RE = re.compile(
    r"(?i)(?:[?&](?:api[_-]?key|apikey|key|token|access[_-]?token|username)=)"
    r"(?P<value>[^&#\s'\"<>]+)"
)
ENVIRONMENT_REFERENCE_RE = re.compile(
    r"(?:"
    r"\$\{[A-Za-z_][A-Za-z0-9_.]*\}"
    r"|\$[A-Za-z_][A-Za-z0-9_]*"
    r"|%[A-Za-z_][A-Za-z0-9_]*%"
    r"|\{\{\s*(?:secrets|env)\.[A-Za-z_][A-Za-z0-9_]*\s*\}\}"
    r"|(?:process\.env|Platform\.environment)\b.*"
    r"|System\.getenv\b.*"
    r")",
    re.IGNORECASE,
)

PLACEHOLDER_CANONICAL = {
    "change_me",
    "changeme",
    "dummy",
    "dummy_key",
    "dummy_token",
    "example",
    "example_key",
    "example_token",
    "fake",
    "fake_key",
    "fake_token",
    "none",
    "not_a_real_key",
    "null",
    "placeholder",
    "redacted",
    "replace_me",
    "sample",
    "sample_key",
    "sample_token",
    "test",
    "test_key",
    "test_token",
    "undefined",
    "your_api_key",
    "your_api_key_here",
    "your_key",
    "your_key_here",
    "your_token",
    "your_token_here",
}
OBVIOUS_PLACEHOLDER_RE = re.compile(
    r"(?i)(?:fake|dummy|sample|test|example)[_-]?"
    r"(?:(?:api[_-]?)?key|token|secret|username)?(?:[_-]?\d+)?"
)

PATTERN_PRIORITY = {
    "google_api_key_shape": 0,
    "jwt_shape": 0,
    "credential_url_query_literal": 1,
    "credential_environment_fallback": 2,
    "credential_collection_literal": 3,
    "credential_return_literal": 4,
    "credential_literal_assignment": 5,
    "credential_bare_assignment": 6,
}
PATTERN_NAMES = frozenset(PATTERN_PRIORITY)


@dataclass(frozen=True)
class Candidate:
    path: str
    line: int
    pattern: str
    value: str

    @property
    def sha256(self) -> str:
        return hashlib.sha256(self.value.encode("utf-8")).hexdigest()

    @property
    def allowlist_key(self) -> tuple[str, int, str, str]:
        return (self.path, self.line, self.pattern, self.sha256)


@dataclass(frozen=True)
class AllowlistEntry:
    path: str
    line: int
    pattern: str
    sha256: str
    justification: str

    @property
    def key(self) -> tuple[str, int, str, str]:
        return (self.path, self.line, self.pattern, self.sha256)


def _is_audit_relative_path(path: PurePosixPath) -> bool:
    return path == AUDIT_SCOPE or AUDIT_SCOPE in path.parents


def _root_is_inside_audit_scope(root: Path) -> bool:
    parts = root.resolve().parts
    return any(parts[index : index + 2] == ("docs", "audit") for index in range(len(parts) - 1))


def _is_text_file(path: Path) -> bool:
    return (
        path.suffix.lower() in TEXT_SUFFIXES
        or path.name in TEXT_FILE_NAMES
        or path.name.startswith(".env.")
    )


def _suffix_label(path: Path) -> str:
    return path.suffix.lower() or "<none>"


def _is_generated_or_arb_localization(path: str) -> bool:
    candidate = PurePosixPath(path)
    return candidate.parts[:2] == ("lib", "l10n") and candidate.suffix in {
        ".arb",
        ".dart",
    }


def _is_sensitive_identifier(identifier: str) -> bool:
    normalized = re.sub(r"[^a-z0-9]", "", identifier.lower())
    for environment_suffix in ("fromenvironment", "fromenv"):
        if normalized.endswith(environment_suffix):
            normalized = normalized[: -len(environment_suffix)]
            break
    if normalized in {
        "apikey",
        "apikeys",
        "credential",
        "credentials",
        "password",
        "secret",
        "token",
        "tokens",
        "username",
    }:
        return True
    if normalized.endswith(
        (
            "apikey",
            "apikeys",
            "accesstoken",
            "authtoken",
            "bearertoken",
            "clientsecret",
            "credential",
            "credentials",
            "password",
            "privatekey",
            "refreshtoken",
            "secretkey",
            "signingkey",
            "username",
        )
    ):
        return True
    providers = ("geonames", "google", "mapbox", "opentripmap")
    credential_endings = ("key", "keys", "token", "tokens", "username")
    return any(provider in normalized for provider in providers) and normalized.endswith(
        credential_endings
    )


def _is_environment_reference(value: str) -> bool:
    return bool(ENVIRONMENT_REFERENCE_RE.fullmatch(value.strip()))


def _is_environment_name_argument(text: str, literal_start: int) -> bool:
    prefix = text[:literal_start]
    lowered = prefix.lower()
    from_environment = lowered.rfind("fromenvironment")
    if from_environment >= 0:
        call_tail = lowered[from_environment:]
        return "," not in call_tail and "defaultvalue" not in call_tail
    return bool(
        re.search(
            r"(?i)(?:platform\.environment\s*\[|system\.getenv\s*\("
            r"|getproperty\s*\()\s*$",
            prefix,
        )
    )


def _is_configuration_variable_name(value: str) -> bool:
    return bool(re.fullmatch(r"[A-Z][A-Z0-9_]{2,}", value))


def _is_placeholder(value: str) -> bool:
    stripped = value.strip()
    if not stripped:
        return True
    if len(stripped) < 4:
        return True
    if _is_environment_reference(stripped):
        return False
    unwrapped = stripped.strip("<>{}[]()")
    canonical = re.sub(r"[^a-z0-9]+", "_", unwrapped.lower()).strip("_")
    if canonical in PLACEHOLDER_CANONICAL:
        return True
    if OBVIOUS_PLACEHOLDER_RE.fullmatch(canonical):
        return True
    return bool(re.fullmatch(r"(?i)(?:x{4,}|\*{4,}|-{4,})", stripped))


def _literal_candidates(
    path: str,
    line_number: int,
    text: str,
    pattern: str,
) -> list[Candidate]:
    candidates = []
    for match in STRING_LITERAL_RE.finditer(text):
        if _is_environment_name_argument(text, match.start()):
            continue
        if _is_configuration_variable_name(match.group("value")):
            continue
        candidates.append(
            Candidate(path, line_number, pattern, match.group("value"))
        )
    return candidates


def _bracket_delta(text: str) -> int:
    structure = STRING_LITERAL_RE.sub("", text)
    return structure.count("[") + structure.count("{") - structure.count("]") - structure.count("}")


def _contains_collection_start(text: str) -> bool:
    structure = STRING_LITERAL_RE.sub("", text)
    return bool(DIRECT_COLLECTION_RHS_RE.match(structure))


def _sensitive_environment_context(lines: list[str], line_index: int) -> bool:
    start = max(0, line_index - 8)
    context = lines[start : line_index + 1]
    if not any("fromEnvironment" in line for line in context):
        return False
    for line in context:
        assignment = ASSIGNMENT_RE.search(line)
        if assignment is None:
            continue
        identifier = assignment.group("quoted_identifier") or assignment.group(
            "bare_identifier"
        )
        if _is_sensitive_identifier(identifier):
            return True
    return False


def _bare_config_value(rhs: str) -> str | None:
    value = rhs.split("#", 1)[0].strip().rstrip(",;").strip()
    if _is_environment_reference(value):
        return None
    if value == "":
        return ""
    if re.fullmatch(r"[A-Za-z0-9._~+/=%${}-]+", value):
        return value
    return None


def _scan_text(path: str, file_path: Path, text: str) -> list[Candidate]:
    lines = text.splitlines()
    candidates: list[Candidate] = []
    collection_depth = 0
    collection_active = False
    getter_active = False
    getter_depth = 0
    getter_has_open_brace = False
    is_diff = file_path.suffix.lower() in {".diff", ".patch"}
    localization_ui = _is_generated_or_arb_localization(path)
    github_workflow = (
        PurePosixPath(path).parts[:2] == (".github", "workflows")
        and file_path.suffix.lower() in {".yml", ".yaml"}
    )

    for line_index, line in enumerate(lines):
        line_number = line_index + 1

        # Diff metadata is not source-code continuity. Reset multiline state at
        # every file/hunk boundary while continuing to scan the patch contents.
        if is_diff and line.startswith(("diff --git ", "@@ ", "--- ", "+++ ")):
            collection_depth = 0
            collection_active = False
            getter_active = False
            getter_depth = 0
            getter_has_open_brace = False
            continue

        for match in GOOGLE_API_KEY_RE.finditer(line):
            candidates.append(
                Candidate(path, line_number, "google_api_key_shape", match.group(0))
            )
        for match in JWT_RE.finditer(line):
            candidates.append(
                Candidate(path, line_number, "jwt_shape", match.group(0))
            )
        for match in URL_CREDENTIAL_RE.finditer(line):
            value = match.group("value")
            if not _is_environment_reference(value):
                candidates.append(
                    Candidate(
                        path,
                        line_number,
                        "credential_url_query_literal",
                        value,
                    )
                )

        if collection_active:
            candidates.extend(
                _literal_candidates(
                    path,
                    line_number,
                    line,
                    "credential_collection_literal",
                )
            )
            collection_depth += _bracket_delta(line)
            if collection_depth <= 0:
                collection_active = False

        assignment = ASSIGNMENT_RE.search(line)
        if assignment is not None:
            identifier = assignment.group("quoted_identifier") or assignment.group(
                "bare_identifier"
            )
            rhs = assignment.group("rhs")
            if not localization_ui and _is_sensitive_identifier(identifier):
                if _contains_collection_start(rhs):
                    candidates.extend(
                        _literal_candidates(
                            path,
                            line_number,
                            rhs,
                            "credential_collection_literal",
                        )
                    )
                    depth = _bracket_delta(rhs)
                    if depth > 0:
                        collection_active = True
                        collection_depth = depth
                else:
                    literals = (
                        _literal_candidates(
                            path,
                            line_number,
                            rhs,
                            "credential_literal_assignment",
                        )
                        if DIRECT_LITERAL_RHS_RE.match(rhs)
                        else []
                    )
                    candidates.extend(literals)
                    if (
                        not literals
                        and file_path.suffix.lower() in CONFIG_BARE_VALUE_SUFFIXES
                    ):
                        bare_value = _bare_config_value(rhs)
                        # GitHub checkout uses this input as a YAML boolean.
                        checkout_flag = (
                            github_workflow
                            and identifier == "persist-credentials"
                            and bare_value in {"true", "false"}
                        )
                        if bare_value is not None and not checkout_flag:
                            candidates.append(
                                Candidate(
                                    path,
                                    line_number,
                                    "credential_bare_assignment",
                                    bare_value,
                                )
                            )

        default_value = DEFAULT_VALUE_RE.search(line)
        if not localization_ui and default_value is not None and _sensitive_environment_context(
            lines, line_index
        ):
            candidates.extend(
                _literal_candidates(
                    path,
                    line_number,
                    default_value.group("rhs"),
                    "credential_environment_fallback",
                )
            )

        if not localization_ui and not getter_active:
            declaration = GETTER_RE.search(line) or FUNCTION_RE.search(line)
            if declaration is not None and _is_sensitive_identifier(
                declaration.group("identifier")
            ):
                getter_active = True
                getter_depth = 0
                getter_has_open_brace = False

        if getter_active:
            structure = STRING_LITERAL_RE.sub("", line)
            returned_literal = RETURN_LITERAL_RE.search(line)
            if returned_literal is not None:
                candidates.extend(
                    _literal_candidates(
                        path,
                        line_number,
                        returned_literal.group("rhs"),
                        "credential_return_literal",
                    )
                )
            opening = structure.count("{")
            closing = structure.count("}")
            if opening:
                getter_has_open_brace = True
            getter_depth += opening - closing
            if getter_has_open_brace and getter_depth <= 0:
                getter_active = False
            elif not getter_has_open_brace and ";" in structure:
                getter_active = False

    # Keep one deterministic, most-specific pattern for an identical value on
    # the same source line.
    deduplicated: dict[tuple[str, int, str], Candidate] = {}
    for candidate in candidates:
        identity = (candidate.path, candidate.line, candidate.sha256)
        current = deduplicated.get(identity)
        if current is None or PATTERN_PRIORITY[candidate.pattern] < PATTERN_PRIORITY[
            current.pattern
        ]:
            deduplicated[identity] = candidate
    return sorted(
        deduplicated.values(),
        key=lambda item: (item.path, item.line, item.pattern, item.sha256),
    )


def _validate_allowlist_path(value: object) -> str:
    if not isinstance(value, str) or not value or "\\" in value:
        raise ValueError("invalid_allowlist")
    path = PurePosixPath(value)
    if path.is_absolute() or ".." in path.parts or path.as_posix() != value:
        raise ValueError("invalid_allowlist")
    return value


def _load_allowlist(path: Path) -> list[AllowlistEntry]:
    try:
        payload = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, UnicodeError, json.JSONDecodeError) as error:
        raise ValueError("invalid_allowlist") from error
    if not isinstance(payload, dict) or payload.get("version") != ALLOWLIST_VERSION:
        raise ValueError("invalid_allowlist")
    raw_entries = payload.get("entries")
    if not isinstance(raw_entries, list):
        raise ValueError("invalid_allowlist")

    entries = []
    seen = set()
    required_keys = {"path", "line", "pattern", "sha256", "justification"}
    for raw_entry in raw_entries:
        if not isinstance(raw_entry, dict) or set(raw_entry) != required_keys:
            raise ValueError("invalid_allowlist")
        entry_path = _validate_allowlist_path(raw_entry["path"])
        line = raw_entry["line"]
        pattern = raw_entry["pattern"]
        sha256 = raw_entry["sha256"]
        justification = raw_entry["justification"]
        if isinstance(line, bool) or not isinstance(line, int) or line < 1:
            raise ValueError("invalid_allowlist")
        if pattern not in PATTERN_NAMES:
            raise ValueError("invalid_allowlist")
        if not isinstance(sha256, str) or not re.fullmatch(r"[0-9a-f]{64}", sha256):
            raise ValueError("invalid_allowlist")
        if not isinstance(justification, str) or not justification.strip():
            raise ValueError("invalid_allowlist")
        entry = AllowlistEntry(
            entry_path,
            line,
            pattern,
            sha256,
            justification.strip(),
        )
        if entry.key in seen:
            raise ValueError("invalid_allowlist")
        seen.add(entry.key)
        entries.append(entry)
    return sorted(entries, key=lambda entry: entry.key)


def _collect_source_files(
    root: Path,
    excluded_counts: Counter[str],
    unsupported_suffix_counts: Counter[str],
    scan_errors: list[dict[str, str]],
) -> list[tuple[str, Path]]:
    if _root_is_inside_audit_scope(root):
        excluded_counts[AUDIT_SCOPE_REASON] += 1
        return []

    files: list[tuple[str, Path]] = []

    def on_walk_error(_: OSError) -> None:
        scan_errors.append({"path": ".", "error": "directory_traversal_failed"})

    for current, directory_names, file_names in os.walk(
        root, topdown=True, followlinks=False, onerror=on_walk_error
    ):
        current_path = Path(current)
        retained_directories = []
        for directory_name in sorted(directory_names):
            directory_path = current_path / directory_name
            relative = PurePosixPath(directory_path.relative_to(root).as_posix())
            if directory_path.is_symlink():
                excluded_counts["symbolic_link"] += 1
            elif _is_audit_relative_path(relative):
                excluded_counts[AUDIT_SCOPE_REASON] += 1
            elif directory_name in EXCLUDED_DIRECTORY_REASONS:
                excluded_counts[EXCLUDED_DIRECTORY_REASONS[directory_name]] += 1
            else:
                retained_directories.append(directory_name)
        directory_names[:] = retained_directories

        for file_name in sorted(file_names):
            file_path = current_path / file_name
            relative_path = file_path.relative_to(root).as_posix()
            relative = PurePosixPath(relative_path)
            if file_path.is_symlink():
                excluded_counts["symbolic_link"] += 1
            elif _is_audit_relative_path(relative):
                excluded_counts[AUDIT_SCOPE_REASON] += 1
            elif _is_text_file(file_path):
                files.append((relative_path, file_path))
            else:
                unsupported_suffix_counts[_suffix_label(file_path)] += 1
    return sorted(files, key=lambda item: item[0])


def _exclusion_policy() -> dict[str, str]:
    policy = {f"directory:{name}": reason for name, reason in EXCLUDED_DIRECTORY_REASONS.items()}
    policy[f"scope:{AUDIT_SCOPE.as_posix()}"] = AUDIT_SCOPE_REASON
    policy["type:symbolic_link"] = "symbolic_link"
    return dict(sorted(policy.items()))


def _emit_report(report: dict[str, object]) -> None:
    print(json.dumps(report, ensure_ascii=False, indent=2, sort_keys=True))


def _configuration_error_report(root: Path, allowlist: Path, error: str) -> dict[str, object]:
    return {
        "schema_version": 1,
        "status": "ERROR",
        "root": str(root),
        "allowlist": str(allowlist),
        "counts": {
            "allowlisted": 0,
            "non_utf8_text_files": 0,
            "placeholder": 0,
            "scanned_files": 0,
            "unapproved": 0,
        },
        "exclusion_policy": _exclusion_policy(),
        "excluded_counts": {},
        "unsupported_suffix_counts": {},
        "findings": [],
        "scan_errors": [{"path": ".", "error": error}],
        "stale_allowlist": [],
    }


def _parse_args(argv: Iterable[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Redacted source credential-pattern scanner"
    )
    parser.add_argument("root", type=Path, nargs="?", default=Path("."))
    parser.add_argument(
        "--allowlist",
        type=Path,
        default=Path(__file__).with_name("secret_scan_allowlist.json"),
    )
    return parser.parse_args(argv)


def main(argv: Iterable[str] | None = None) -> int:
    args = _parse_args(argv)
    root = args.root.resolve()
    allowlist_path = args.allowlist.resolve()
    if not root.is_dir():
        _emit_report(_configuration_error_report(root, allowlist_path, "invalid_root"))
        return 2
    try:
        allowlist_entries = _load_allowlist(allowlist_path)
    except ValueError:
        _emit_report(
            _configuration_error_report(root, allowlist_path, "invalid_allowlist")
        )
        return 2

    excluded_counts: Counter[str] = Counter()
    unsupported_suffix_counts: Counter[str] = Counter()
    scan_errors: list[dict[str, str]] = []
    source_files = _collect_source_files(
        root, excluded_counts, unsupported_suffix_counts, scan_errors
    )

    candidates = []
    scanned_file_count = 0
    non_utf8_text_file_count = 0
    for relative_path, file_path in source_files:
        try:
            data = file_path.read_bytes()
        except OSError:
            scan_errors.append({"path": relative_path, "error": "read_failed"})
            continue
        try:
            text = data.decode("utf-8-sig")
        except UnicodeError:
            # Latin-1 preserves every byte one-to-one, so ASCII-shaped
            # credentials remain scannable instead of being silently skipped.
            text = data.decode("latin-1")
            non_utf8_text_file_count += 1
        scanned_file_count += 1
        candidates.extend(_scan_text(relative_path, file_path, text))

    candidates.sort(key=lambda item: (item.path, item.line, item.pattern, item.sha256))
    allowlist_by_key = {entry.key: entry for entry in allowlist_entries}
    used_allowlist_keys = set()
    findings = []
    status_counts: Counter[str] = Counter()
    for candidate in candidates:
        if _is_placeholder(candidate.value):
            finding_status = "PLACEHOLDER"
            status_counts["placeholder"] += 1
        elif candidate.allowlist_key in allowlist_by_key:
            finding_status = "ALLOWLISTED"
            status_counts["allowlisted"] += 1
            used_allowlist_keys.add(candidate.allowlist_key)
        else:
            finding_status = "UNAPPROVED"
            status_counts["unapproved"] += 1
        findings.append(
            {
                "path": candidate.path,
                "line": candidate.line,
                "pattern": candidate.pattern,
                "sha256_prefix": candidate.sha256[:4],
                "status": finding_status,
                "value": REDACTED,
            }
        )

    stale_entries = [
        entry for entry in allowlist_entries if entry.key not in used_allowlist_keys
    ]
    stale_allowlist = [
        {
            "path": entry.path,
            "line": entry.line,
            "pattern": entry.pattern,
            "sha256_prefix": entry.sha256[:4],
            "status": "STALE",
            "value": REDACTED,
        }
        for entry in stale_entries
    ]

    has_configuration_error = bool(scan_errors or stale_entries)
    has_unapproved = status_counts["unapproved"] > 0
    if has_configuration_error:
        report_status = "ERROR"
        exit_code = 2
    elif has_unapproved:
        report_status = "UNAPPROVED_FINDINGS"
        exit_code = 1
    else:
        report_status = "CLEAN"
        exit_code = 0

    report = {
        "schema_version": 1,
        "status": report_status,
        "root": str(root),
        "allowlist": str(allowlist_path),
        "counts": {
            "allowlisted": status_counts["allowlisted"],
            "non_utf8_text_files": non_utf8_text_file_count,
            "placeholder": status_counts["placeholder"],
            "scanned_files": scanned_file_count,
            "unapproved": status_counts["unapproved"],
        },
        "exclusion_policy": _exclusion_policy(),
        "excluded_counts": dict(sorted(excluded_counts.items())),
        "unsupported_suffix_counts": dict(sorted(unsupported_suffix_counts.items())),
        "findings": findings,
        "scan_errors": sorted(
            scan_errors, key=lambda item: (item["path"], item["error"])
        ),
        "stale_allowlist": stale_allowlist,
    }
    _emit_report(report)
    return exit_code


if __name__ == "__main__":
    raise SystemExit(main())
