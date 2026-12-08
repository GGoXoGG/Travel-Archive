#!/usr/bin/env python3
"""Security contract tests for the redacted source scanner."""

from __future__ import annotations

import base64
import hashlib
import json
import secrets
import shutil
import string
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCANNER = Path(__file__).resolve().parents[1] / "secret_pattern_scan.py"


def _generated_secret(label: str = "fixture") -> str:
    return f"{label}_{secrets.token_urlsafe(30)}"


def _jwt_shaped_value() -> str:
    header = base64.urlsafe_b64encode(b'{"alg":"HS256","typ":"JWT"}').decode().rstrip("=")
    payload = base64.urlsafe_b64encode(secrets.token_bytes(24)).decode().rstrip("=")
    signature = base64.urlsafe_b64encode(secrets.token_bytes(24)).decode().rstrip("=")
    return ".".join((header, payload, signature))


def _google_key_shaped_value() -> str:
    alphabet = string.ascii_letters + string.digits + "_-"
    suffix = "".join(secrets.choice(alphabet) for _ in range(35))
    return "".join(("AI", "za", suffix))


class SecretPatternScanTest(unittest.TestCase):
    def _write(self, root: Path, relative: str, contents: str) -> Path:
        path = root / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(contents, encoding="utf-8")
        return path

    def _write_allowlist(self, root: Path, entries: list[dict[str, object]]) -> Path:
        path = root / "allowlist.json"
        path.write_text(
            json.dumps({"version": 1, "entries": entries}), encoding="utf-8"
        )
        return path

    def _run(self, root: Path, allowlist: Path) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [
                sys.executable,
                str(SCANNER),
                str(root),
                "--allowlist",
                str(allowlist),
            ],
            check=False,
            capture_output=True,
            text=True,
        )

    def _assert_values_absent(
        self, result: subprocess.CompletedProcess[str], values: list[str]
    ) -> None:
        output = result.stdout + result.stderr
        for value in values:
            if value in output:
                self.fail("The scanner exposed a synthetic credential value.")

    def _report(self, result: subprocess.CompletedProcess[str]) -> dict[str, object]:
        try:
            payload = json.loads(result.stdout)
        except (TypeError, json.JSONDecodeError):
            self.fail("The scanner did not emit valid redacted JSON.")
        if not isinstance(payload, dict):
            self.fail("The scanner report must be a JSON object.")
        return payload

    def test_production_gate_scans_ios_and_redacts_credentials(self) -> None:
        with tempfile.TemporaryDirectory() as temporary_directory:
            root = Path(temporary_directory)
            project = SCANNER.parents[3]
            for relative in ("lib", "android", "ios/Runner", "assets/globe", "tool", "docs/audit/tools"):
                (root / relative).mkdir(parents=True, exist_ok=True)
            for relative in ("tool/check_patch6_security.sh", "docs/audit/tools/secret_pattern_scan.py", "docs/audit/tools/secret_scan_allowlist.json"):
                shutil.copyfile(project / relative, root / relative)
            self._write(root, "pubspec.yaml", "name: fixture\n")
            self._write(root, "pubspec.lock", "packages: {}\n")
            value = _google_key_shaped_value()
            self._write(root, "ios/Runner/AppDelegate.swift", f'let credential = "{value}"\n')
            report = root / "report.json"
            result = subprocess.run(
                ["bash", str(root / "tool/check_patch6_security.sh"), str(report)],
                capture_output=True, text=True, check=False,
            )
            self.assertEqual(result.returncode, 1)
            self._assert_values_absent(result, [value])
            payload = report.read_text(encoding="utf-8")
            self.assertNotIn(value, payload)
            findings = json.loads(payload)["findings"]
            self.assertTrue(any(f["path"].endswith("ios/Runner/AppDelegate.swift") for f in findings))

    def test_workflow_checkout_boolean_does_not_hide_literal_credentials(self) -> None:
        with tempfile.TemporaryDirectory() as temporary_directory:
            root = Path(temporary_directory)
            allowlist = self._write_allowlist(root, [])
            workflow = ".github/workflows/quality.yml"
            self._write(root, workflow, "persist-credentials: false\n")
            self.assertEqual(self._run(root, allowlist).returncode, 0)

            value = _generated_secret()
            self._write(root, workflow, f"persist-credentials: {value}\n")
            result = self._run(root, allowlist)
            self.assertEqual(result.returncode, 1)
            self._assert_values_absent(result, [value])
            self.assertEqual(self._report(result)["findings"][0]["path"], workflow)

    def test_detects_required_shapes_and_keeps_output_redacted(self) -> None:
        with tempfile.TemporaryDirectory() as temporary_directory:
            root = Path(temporary_directory)
            assignment_value = _generated_secret("assignment")
            jwt_value = _jwt_shaped_value()
            google_value = _google_key_shaped_value()
            pool_value = _generated_secret("pool")
            return_value = _generated_secret("return")
            fallback_value = _generated_secret("fallback")
            build_value = _generated_secret("build")
            audit_value = _generated_secret("audit")

            self._write(
                root,
                "lib/credentials.dart",
                f"const apiKey = '{assignment_value}';\n",
            )
            self._write(root, "lib/jwt.dart", f"const value = '{jwt_value}';\n")
            self._write(
                root, "lib/google.dart", f"const value = '{google_value}';\n"
            )
            self._write(
                root,
                "lib/pool.dart",
                "const apiKeys = <String>[\n"
                f"  '{pool_value}',\n"
                "];\n",
            )
            self._write(
                root,
                "lib/getter.dart",
                "class ProviderConfig {\n"
                "  static String? get openTripMapApiKey {\n"
                f"    return '{return_value}';\n"
                "  }\n"
                "}\n",
            )
            self._write(
                root,
                "lib/fallback.dart",
                "const _openTripMapApiKeyFromEnv = String.fromEnvironment(\n"
                "  'MEMORY_MAP_API_KEY',\n"
                f"  defaultValue: '{fallback_value}',\n"
                ");\n",
            )
            self._write(
                root,
                "config/provider.example.yaml",
                "api_key: your_key_here\n",
            )
            self._write(
                root,
                "lib/environment.dart",
                "const apiKey = String.fromEnvironment('MEMORY_MAP_API_KEY');\n",
            )
            self._write(
                root,
                "build/generated.dart",
                f"const apiKey = '{build_value}';\n",
            )
            self._write(
                root,
                "docs/audit/evidence.json",
                json.dumps({"apiKey": audit_value}),
            )
            self._write(root, "assets/binary.bin", "not a scanned source fixture")
            allowlist = self._write_allowlist(root, [])

            result = self._run(root, allowlist)
            all_values = [
                assignment_value,
                jwt_value,
                google_value,
                pool_value,
                return_value,
                fallback_value,
                build_value,
                audit_value,
            ]
            self._assert_values_absent(result, all_values)
            report = self._report(result)

            repeated_result = self._run(root, allowlist)
            self._assert_values_absent(repeated_result, all_values)
            self.assertEqual(repeated_result.returncode, result.returncode)
            self.assertEqual(repeated_result.stdout, result.stdout)

            self.assertEqual(result.returncode, 1)
            self.assertEqual(report["status"], "UNAPPROVED_FINDINGS")
            self.assertEqual(report["counts"]["unapproved"], 6)
            self.assertEqual(report["counts"]["placeholder"], 1)

            findings = report["findings"]
            for finding in findings:
                self.assertEqual(finding["value"], "<REDACTED>")
                self.assertNotIn("justification", finding)

            unapproved_paths = {
                finding["path"]
                for finding in findings
                if finding["status"] == "UNAPPROVED"
            }
            self.assertEqual(
                unapproved_paths,
                {
                    "lib/credentials.dart",
                    "lib/fallback.dart",
                    "lib/getter.dart",
                    "lib/google.dart",
                    "lib/jwt.dart",
                    "lib/pool.dart",
                },
            )
            finding_paths = {finding["path"] for finding in findings}
            self.assertNotIn("lib/environment.dart", finding_paths)
            self.assertNotIn("build/generated.dart", finding_paths)
            self.assertNotIn("docs/audit/evidence.json", finding_paths)
            self.assertGreaterEqual(
                report["excluded_counts"].get("generated_build_output", 0), 1
            )
            self.assertGreaterEqual(
                report["excluded_counts"].get(
                    "non_production_audit_evidence", 0
                ),
                1,
            )
            self.assertEqual(report["unsupported_suffix_counts"].get(".bin"), 1)

    def test_exact_allowlist_and_placeholders_exit_cleanly(self) -> None:
        with tempfile.TemporaryDirectory() as temporary_directory:
            root = Path(temporary_directory)
            allowed_value = _generated_secret("allowlisted")
            allowed_path = "test/allowlisted.dart"
            self._write(
                root,
                allowed_path,
                f"const accessToken = '{allowed_value}';\n",
            )
            self._write(root, "config/example.env", "API_KEY=changeme\n")
            self._write(
                root,
                "lib/environment.dart",
                "const apiKey = String.fromEnvironment('MEMORY_MAP_API_KEY');\n",
            )
            allowlist = self._write_allowlist(
                root,
                [
                    {
                        "path": allowed_path,
                        "line": 1,
                        "pattern": "credential_literal_assignment",
                        "sha256": hashlib.sha256(
                            allowed_value.encode("utf-8")
                        ).hexdigest(),
                        "justification": "Sentetik scanner kontrat fixture'ı",
                    }
                ],
            )

            result = self._run(root, allowlist)
            self._assert_values_absent(result, [allowed_value])
            report = self._report(result)

            self.assertEqual(result.returncode, 0)
            self.assertEqual(report["status"], "CLEAN")
            self.assertEqual(report["counts"]["allowlisted"], 1)
            self.assertEqual(report["counts"]["placeholder"], 1)
            self.assertEqual(report["counts"]["unapproved"], 0)
            self.assertEqual(report["stale_allowlist"], [])

            statuses = {
                (finding["path"], finding["status"])
                for finding in report["findings"]
            }
            self.assertIn((allowed_path, "ALLOWLISTED"), statuses)
            self.assertIn(("config/example.env", "PLACEHOLDER"), statuses)

    def test_allowlist_hash_is_bound_to_the_exact_value(self) -> None:
        with tempfile.TemporaryDirectory() as temporary_directory:
            root = Path(temporary_directory)
            original_value = _generated_secret("original")
            replacement_value = _generated_secret("replacement")
            relative_path = "lib/provider.dart"
            self._write(
                root,
                relative_path,
                f"const apiKey = '{replacement_value}';\n",
            )
            allowlist = self._write_allowlist(
                root,
                [
                    {
                        "path": relative_path,
                        "line": 1,
                        "pattern": "credential_literal_assignment",
                        "sha256": hashlib.sha256(
                            original_value.encode("utf-8")
                        ).hexdigest(),
                        "justification": "Exact hash bağlama kontratı",
                    }
                ],
            )

            result = self._run(root, allowlist)
            self._assert_values_absent(result, [original_value, replacement_value])
            report = self._report(result)

            self.assertEqual(result.returncode, 2)
            self.assertEqual(report["status"], "ERROR")
            self.assertEqual(report["counts"]["unapproved"], 1)
            self.assertEqual(len(report["stale_allowlist"]), 1)

    def test_invalid_allowlist_is_redacted_configuration_error(self) -> None:
        with tempfile.TemporaryDirectory() as temporary_directory:
            root = Path(temporary_directory)
            fixture_value = _generated_secret("invalid_allowlist")
            self._write(
                root,
                "lib/provider.dart",
                f"const apiKey = '{fixture_value}';\n",
            )
            allowlist = root / "allowlist.json"
            allowlist.write_text(
                json.dumps(
                    {
                        "version": 1,
                        "entries": [
                            {
                                "path": "lib/provider.dart",
                                "line": 1,
                                "pattern": "credential_literal_assignment",
                                "sha256": hashlib.sha256(
                                    fixture_value.encode("utf-8")
                                ).hexdigest(),
                            }
                        ],
                    }
                ),
                encoding="utf-8",
            )

            result = self._run(root, allowlist)
            self._assert_values_absent(result, [fixture_value])
            report = self._report(result)

            self.assertEqual(result.returncode, 2)
            self.assertEqual(report["status"], "ERROR")
            self.assertEqual(
                report["scan_errors"],
                [{"path": ".", "error": "invalid_allowlist"}],
            )
            self.assertEqual(report["findings"], [])


if __name__ == "__main__":
    unittest.main()
