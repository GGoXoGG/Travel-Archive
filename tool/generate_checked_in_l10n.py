#!/usr/bin/env python3
"""Generate checked-in Dart localizations from ARB without Flutter tooling.

This project normally uses Flutter gen-l10n. The repository intentionally checks
its generated localization Dart files into source control, while some patching
or audit environments do not have the Flutter SDK installed. This script keeps
those checked-in files synchronized with the ARB source of truth and validates
key/placeholder parity before writing anything.

Supported ICU surface is deliberately narrow and matches Memory Map's ARBs:
plain messages, simple placeholders, and one non-nested plural block per
message. Exact plural selectors (=0, =1, ...) are evaluated before CLDR plural
categories so they retain ICU semantics across locales.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from collections import OrderedDict
from pathlib import Path
from typing import Any

LOCALES = ("de", "en", "es", "fr", "it", "ja", "ko", "pt", "ru", "tr", "zh")
CLASS_SUFFIX = {
    "de": "De",
    "en": "En",
    "es": "Es",
    "fr": "Fr",
    "it": "It",
    "ja": "Ja",
    "ko": "Ko",
    "pt": "Pt",
    "ru": "Ru",
    "tr": "Tr",
    "zh": "Zh",
}
DART_TYPES = {"Object", "String", "int", "double", "num", "bool", "DateTime"}
PLACEHOLDER_RE = re.compile(r"\{([A-Za-z_][A-Za-z0-9_]*)\}")


def load_arb(path: Path) -> OrderedDict[str, Any]:
    with path.open(encoding="utf-8") as handle:
        return json.load(handle, object_pairs_hook=OrderedDict)


def message_keys(arb: OrderedDict[str, Any]) -> list[str]:
    return [key for key in arb if not key.startswith("@") and key != "@@locale"]


def placeholder_names_from_text(message: str) -> set[str]:
    names = set(PLACEHOLDER_RE.findall(message))
    plural = find_plural_block(message)
    if plural is not None:
        names.add(plural[2])
    return names


def metadata_placeholders(arb: dict[str, Any], key: str) -> OrderedDict[str, Any]:
    meta = arb.get("@" + key, {})
    placeholders = meta.get("placeholders") or OrderedDict()
    if not isinstance(placeholders, dict):
        raise ValueError(f"{key}: metadata placeholders must be a map")
    return OrderedDict(placeholders)


def placeholder_type(meta: dict[str, Any], name: str) -> str:
    raw = str((meta.get(name) or {}).get("type") or "Object")
    return raw if raw in DART_TYPES else "Object"


def validate_arbs(root: Path) -> tuple[OrderedDict[str, Any], dict[str, OrderedDict[str, Any]]]:
    l10n_dir = root / "lib" / "l10n"
    template = load_arb(l10n_dir / "app_en.arb")
    keys = message_keys(template)
    key_set = set(keys)
    locales: dict[str, OrderedDict[str, Any]] = {}
    errors: list[str] = []

    for locale in LOCALES:
        path = l10n_dir / f"app_{locale}.arb"
        if not path.exists():
            errors.append(f"missing locale file: {path.relative_to(root)}")
            continue
        arb = load_arb(path)
        locales[locale] = arb
        locale_keys = message_keys(arb)
        missing = sorted(key_set - set(locale_keys))
        extra = sorted(set(locale_keys) - key_set)
        if missing:
            errors.append(f"{locale}: missing {len(missing)} keys: {missing[:8]}")
        if extra:
            errors.append(f"{locale}: extra {len(extra)} keys: {extra[:8]}")

        for key in keys:
            if key not in arb:
                continue
            value = arb[key]
            if not isinstance(value, str) or not value.strip():
                errors.append(f"{locale}:{key}: blank/non-string message")
                continue
            raw_metadata = arb.get('@' + key)
            if not isinstance(raw_metadata, dict) or not str(raw_metadata.get('description') or '').strip():
                errors.append(f"{locale}:{key}: missing metadata description")
            source_meta = metadata_placeholders(template, key)
            locale_meta = metadata_placeholders(arb, key)
            if set(source_meta) != set(locale_meta):
                errors.append(
                    f"{locale}:{key}: placeholder metadata mismatch "
                    f"source={sorted(source_meta)} locale={sorted(locale_meta)}"
                )
            source_types = {name: placeholder_type(source_meta, name) for name in source_meta}
            locale_types = {name: placeholder_type(locale_meta, name) for name in locale_meta}
            if source_types != locale_types:
                errors.append(
                    f"{locale}:{key}: placeholder type mismatch "
                    f"source={source_types} locale={locale_types}"
                )
            for name, field in locale_meta.items():
                if not isinstance(field, dict):
                    errors.append(f"{locale}:{key}.{name}: placeholder metadata must be a map")
                    continue
                for required in ('type', 'description', 'example'):
                    if not str(field.get(required) or '').strip():
                        errors.append(f"{locale}:{key}.{name}: missing placeholder {required}")
            used = placeholder_names_from_text(value)
            declared = set(source_meta)
            if used != declared:
                errors.append(
                    f"{locale}:{key}: message/metadata placeholder mismatch "
                    f"message={sorted(used)} metadata={sorted(declared)}"
                )
            # Ensure this generator's deliberately small ICU surface remains valid.
            plural_count = count_plural_blocks(value)
            if plural_count > 1:
                errors.append(f"{locale}:{key}: more than one plural block is unsupported")
            if ", select," in value:
                errors.append(f"{locale}:{key}: select ICU block is unsupported")

    if errors:
        raise ValueError("ARB validation failed:\n- " + "\n- ".join(errors[:100]))
    return template, locales


def matching_brace(text: str, start: int) -> int:
    if start >= len(text) or text[start] != "{":
        raise ValueError("matching_brace called at non-brace")
    depth = 0
    for index in range(start, len(text)):
        char = text[index]
        if char == "{":
            depth += 1
        elif char == "}":
            depth -= 1
            if depth == 0:
                return index
    raise ValueError(f"unbalanced ICU braces near: {text[start:start+80]!r}")


def find_plural_block(message: str) -> tuple[int, int, str, OrderedDict[str, str]] | None:
    index = 0
    while index < len(message):
        if message[index] != "{":
            index += 1
            continue
        end = matching_brace(message, index)
        inner = message[index + 1 : end]
        parts = inner.split(",", 2)
        if len(parts) == 3 and parts[1].strip() == "plural":
            selector = parts[0].strip()
            if not re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", selector):
                raise ValueError(f"invalid plural selector {selector!r} in {message!r}")
            options = parse_plural_options(parts[2], message)
            return index, end + 1, selector, options
        index = end + 1
    return None


def count_plural_blocks(message: str) -> int:
    count = 0
    index = 0
    while index < len(message):
        if message[index] != "{":
            index += 1
            continue
        end = matching_brace(message, index)
        inner = message[index + 1 : end]
        parts = inner.split(",", 2)
        if len(parts) == 3 and parts[1].strip() == "plural":
            count += 1
        index = end + 1
    return count


def parse_plural_options(body: str, full_message: str) -> OrderedDict[str, str]:
    options: OrderedDict[str, str] = OrderedDict()
    index = 0
    length = len(body)
    while index < length:
        while index < length and body[index].isspace():
            index += 1
        if index >= length:
            break
        start = index
        while index < length and not body[index].isspace() and body[index] != "{":
            index += 1
        selector = body[start:index]
        while index < length and body[index].isspace():
            index += 1
        if not selector or index >= length or body[index] != "{":
            raise ValueError(f"malformed plural option near {body[start:start+50]!r} in {full_message!r}")
        end = matching_brace(body, index)
        options[selector] = body[index + 1 : end]
        index = end + 1
    if "other" not in options:
        raise ValueError(f"plural message is missing other{{}} branch: {full_message!r}")
    allowed = {"zero", "one", "two", "few", "many", "other"}
    for selector in options:
        if selector.startswith("="):
            if not selector[1:].isdigit():
                raise ValueError(f"invalid exact plural selector {selector!r}")
        elif selector not in allowed:
            raise ValueError(f"unsupported plural selector {selector!r}")
    return options


def escape_dart_literal(text: str) -> str:
    return (
        text.replace("\\", "\\\\")
        .replace("'", "\\'")
        .replace("$", "\\$")
        .replace("\r", "\\r")
        .replace("\n", "\\n")
        .replace("\t", "\\t")
    )


def dart_string(text: str, placeholders: set[str], hash_var: str | None = None) -> str:
    """Return a single-quoted Dart string with safe interpolation."""
    out: list[str] = []
    index = 0
    while index < len(text):
        if text[index] == "{" and (end := text.find("}", index + 1)) != -1:
            candidate = text[index + 1 : end]
            if candidate in placeholders:
                out.append("${" + candidate + "}")
                index = end + 1
                continue
        if text[index] == "#" and hash_var:
            out.append("${" + hash_var + "}")
            index += 1
            continue
        # Accumulate a literal run so escaping remains easy to inspect.
        start = index
        while index < len(text):
            if text[index] == "#" and hash_var:
                break
            if text[index] == "{":
                end = text.find("}", index + 1)
                if end != -1 and text[index + 1 : end] in placeholders:
                    break
            index += 1
        out.append(escape_dart_literal(text[start:index]))
    return "'" + "".join(out) + "'"


def dart_params(template: dict[str, Any], key: str) -> list[tuple[str, str]]:
    meta = metadata_placeholders(template, key)
    return [(placeholder_type(meta, name), name) for name in meta]


def render_locale_member(
    key: str,
    message: str,
    params: list[tuple[str, str]],
) -> list[str]:
    placeholders = {name for _, name in params}
    if not params:
        return ["  @override", f"  String get {key} => {dart_string(message, set())};"]

    signature = ", ".join(f"{typ} {name}" for typ, name in params)
    plural = find_plural_block(message)
    if plural is None:
        return [
            "  @override",
            f"  String {key}({signature}) {{",
            f"    return {dart_string(message, placeholders)};",
            "  }",
        ]

    start, end, selector, options = plural
    prefix = message[:start]
    suffix = message[end:]
    param_types = {name: typ for typ, name in params}
    selector_type = param_types.get(selector, "Object")
    selector_expr = selector
    lines = ["  @override", f"  String {key}({signature}) {{"]
    if selector_type not in {"int", "double", "num"}:
        selector_expr = f"_{selector}Number"
        lines.append(f"    final num {selector_expr} = {selector} as num;")

    exact_items = [(sel, value) for sel, value in options.items() if sel.startswith("=")]
    category_items = [(sel, value) for sel, value in options.items() if not sel.startswith("=")]
    for exact, value in exact_items:
        number = exact[1:]
        combined = prefix + value + suffix
        lines.append(f"    if ({selector_expr} == {number}) {{")
        lines.append(
            f"      return {dart_string(combined, placeholders, hash_var=selector)};"
        )
        lines.append("    }")

    lines.append("    final String _plural = intl.Intl.pluralLogic(")
    lines.append(f"      {selector_expr},")
    lines.append("      locale: localeName,")
    # Flutter's generator conventionally emits other before named categories;
    # ordering is immaterial but deterministic here.
    category_map = OrderedDict(category_items)
    other = category_map.pop("other")
    lines.append(
        f"      other: {dart_string(other, placeholders, hash_var=selector)},"
    )
    for category in ("zero", "one", "two", "few", "many"):
        if category in category_map:
            lines.append(
                f"      {category}: {dart_string(category_map[category], placeholders, hash_var=selector)},"
            )
    lines.append("    );")
    if prefix or suffix:
        # Prefix/suffix cannot contain the plural block itself; simple placeholders are safe.
        combined = dart_string(prefix, placeholders)[:-1] + "${_plural}" + dart_string(suffix, placeholders)[1:]
        lines.append(f"    return {combined};")
    else:
        lines.append("    return _plural;")
    lines.append("  }")
    return lines


def comment_text(value: str) -> str:
    return value.replace("*/", "* /").replace("\n", " ")


def generate_base(template: OrderedDict[str, Any]) -> str:
    keys = message_keys(template)
    lines: list[str] = [
        "import 'dart:async';",
        "",
        "import 'package:flutter/foundation.dart';",
        "import 'package:flutter/widgets.dart';",
        "import 'package:flutter_localizations/flutter_localizations.dart';",
        "import 'package:intl/intl.dart' as intl;",
        "",
    ]
    for locale in LOCALES:
        lines.append(f"import 'memory_map_localizations_{locale}.dart';")
    lines += [
        "",
        "// ignore_for_file: type=lint",
        "",
        "/// Generated from lib/l10n/app_*.arb. Do not edit by hand.",
        "///",
        "/// Callers can look up localized strings with [MemoryMapLocalizations.of].",
        "abstract class MemoryMapLocalizations {",
        "  MemoryMapLocalizations(String locale)",
        "    : localeName = intl.Intl.canonicalizedLocale(locale.toString());",
        "",
        "  final String localeName;",
        "",
        "  static MemoryMapLocalizations of(BuildContext context) {",
        "    return Localizations.of<MemoryMapLocalizations>(",
        "      context,",
        "      MemoryMapLocalizations,",
        "    )!;",
        "  }",
        "",
        "  static const LocalizationsDelegate<MemoryMapLocalizations> delegate =",
        "      _MemoryMapLocalizationsDelegate();",
        "",
        "  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =",
        "      <LocalizationsDelegate<dynamic>>[",
        "        delegate,",
        "        GlobalMaterialLocalizations.delegate,",
        "        GlobalCupertinoLocalizations.delegate,",
        "        GlobalWidgetsLocalizations.delegate,",
        "      ];",
        "",
        "  static const List<Locale> supportedLocales = <Locale>[",
    ]
    for locale in LOCALES:
        lines.append(f"    Locale('{locale}'),")
    lines += ["  ];", ""]

    for key in keys:
        meta = template.get("@" + key, {})
        description = comment_text(str(meta.get("description") or key))
        lines.append(f"  /// {description}")
        params = dart_params(template, key)
        if params:
            signature = ", ".join(f"{typ} {name}" for typ, name in params)
            lines.append(f"  String {key}({signature});")
        else:
            lines.append(f"  String get {key};")
        lines.append("")

    lines += [
        "}",
        "",
        "class _MemoryMapLocalizationsDelegate",
        "    extends LocalizationsDelegate<MemoryMapLocalizations> {",
        "  const _MemoryMapLocalizationsDelegate();",
        "",
        "  @override",
        "  Future<MemoryMapLocalizations> load(Locale locale) {",
        "    return SynchronousFuture<MemoryMapLocalizations>(",
        "      lookupMemoryMapLocalizations(locale),",
        "    );",
        "  }",
        "",
        "  @override",
        "  bool isSupported(Locale locale) => <String>[",
    ]
    for locale in LOCALES:
        lines.append(f"    '{locale}',")
    lines += [
        "  ].contains(locale.languageCode);",
        "",
        "  @override",
        "  bool shouldReload(_MemoryMapLocalizationsDelegate old) => false;",
        "}",
        "",
        "MemoryMapLocalizations lookupMemoryMapLocalizations(Locale locale) {",
        "  switch (locale.languageCode) {",
    ]
    for locale in LOCALES:
        suffix = CLASS_SUFFIX[locale]
        lines += [f"    case '{locale}':", f"      return MemoryMapLocalizations{suffix}();"]
    lines += [
        "  }",
        "",
        "  throw FlutterError(",
        "    'MemoryMapLocalizations.delegate failed to load unsupported locale \"$locale\". '",
        "    'Check the ARB locale registry and generated localization files.',",
        "  );",
        "}",
        "",
    ]
    return "\n".join(lines)


def generate_locale(template: OrderedDict[str, Any], arb: OrderedDict[str, Any], locale: str) -> str:
    suffix = CLASS_SUFFIX[locale]
    lines = [
        "// ignore: unused_import",
        "import 'package:intl/intl.dart' as intl;",
        "",
        "import 'memory_map_localizations.dart';",
        "",
        "// ignore_for_file: type=lint",
        "",
        "/// Generated from lib/l10n/app_" + locale + ".arb. Do not edit by hand.",
        f"class MemoryMapLocalizations{suffix} extends MemoryMapLocalizations {{",
        f"  MemoryMapLocalizations{suffix}([String locale = '{locale}']) : super(locale);",
        "",
    ]
    for key in message_keys(template):
        member = render_locale_member(key, str(arb[key]), dart_params(template, key))
        lines.extend(member)
        lines.append("")
    lines += ["}", ""]
    return "\n".join(lines)


def write_if_changed(path: Path, content: str, check: bool) -> bool:
    current = path.read_text(encoding="utf-8") if path.exists() else None
    if current == content:
        return False
    if check:
        return True
    path.write_text(content, encoding="utf-8", newline="\n")
    return True


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true", help="fail if generated files are stale")
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    args = parser.parse_args()
    root = args.root.resolve()
    try:
        template, locales = validate_arbs(root)
        out_dir = root / "lib" / "l10n"
        changed: list[Path] = []
        base_path = out_dir / "memory_map_localizations.dart"
        if write_if_changed(base_path, generate_base(template), args.check):
            changed.append(base_path)
        for locale in LOCALES:
            path = out_dir / f"memory_map_localizations_{locale}.dart"
            if write_if_changed(path, generate_locale(template, locales[locale], locale), args.check):
                changed.append(path)
        if args.check and changed:
            print("STALE generated l10n files:")
            for path in changed:
                print(" -", path.relative_to(root))
            return 1
        print(
            "PASS: checked-in l10n generated from ARB "
            f"({len(LOCALES)} locales, {len(message_keys(template))} messages/locale)"
        )
        return 0
    except Exception as exc:  # audit tool: surface precise source error
        print(f"ERROR: {exc}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
