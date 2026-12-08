# Travel Book V2 Localization Inventory

Travel Book uses editorial localization/transcreation for book and PDF output.
This inventory separates copy by ownership so future locale work does not turn
user-authored or editorial text into flat app-string translation.

## L10N-01 Checklist

- [x] Keep Travel Book localization scoped to `lib/features/travel_book_v2`.
- [x] Centralize English-first book/PDF editorial source copy in
  `domain/travel_book_editorial_copy.dart`.
- [x] Keep UI/editor labels in `presentation/travel_book_v2_l10n.dart`.
- [x] Keep generated user content editable through `TextBlock` generated values
  and user overrides.
- [x] Do not add Turkish, Spanish, French, German, Portuguese, Chinese,
  Japanese, or Korean Travel Book translations in this pass.
- [x] Do not translate user-entered memory titles, notes, book titles, POI
  names, custom closing title, or custom closing text.
- [x] Do not move Travel Book strings into global app ARB files in this pass.

## UI And Editor Strings

Owner: `presentation/travel_book_v2_l10n.dart`

Use this helper for visible editor and wizard controls, labels, validation,
template names, page-kind names, theme color names, theme color descriptions,
and preview-only labels such as `Cover Preview`.

Examples:

- Wizard step titles and subtitles.
- Editor settings labels and badges.
- Template/page-kind names shown in editor UI.
- Theme color labels and descriptions.
- Validation and snackbar text.

## Book And PDF Editorial Strings

Owner: `domain/travel_book_editorial_copy.dart`

These are English source strings for editorial transcreation. They are not flat
global app translations.

Current source strings include:

- `TRAVEL ARCHIVE`
- `TRAVEL BOOK`
- `Created with Travel Archive`
- `Until the Next Journey`
- Default closing reflection text
- `ATLAS OVERVIEW`
- `JOURNEY ROUTE`
- `FIRST STOP`
- `LAST STOP`
- `LONGEST STAY`
- `LONGEST LEG`
- `TRIP DATES`
- `Start`
- `Finish`
- `Stop`
- `Highlights`
- `Day Summary`

## Generated Defaults

Generated defaults are source text produced by services before the user edits a
book. Defaults may be centralized in `TravelBookEditorialCopy` when they are
book/PDF editorial copy, or in `travel_book_v2_l10n.dart` when they are editor
UI copy.

Examples:

- Default closing page title and reflection.
- Summary labels and route labels.
- Empty route fallback labels.
- Template/page-kind display names in editor UI.

## Debug And Internal Strings

Do not localize debug logs, warning codes, enum names, JSON field names,
template IDs, page-kind IDs, block types, asset keys, or telemetry-like status
identifiers. These are developer/internal contracts, not user copy.

Examples:

- `TravelBookTemplateId` and `TravelBookPageKind` enum names.
- `TextBlock.field` keys such as `closingReflection`.
- JSON `type` values such as `summaryEditorial` and `photoGrid`.
- `debugPrint` diagnostics and warning codes.

## User-Generated Content

Never auto-translate user-authored or source-place content as part of Travel
Book localization. Keep it as entered or imported.

Do not translate:

- Memory titles.
- Memory notes and story text.
- Book titles and subtitles.
- POI, city, country, and place names from source data.
- Custom closing page title.
- Custom closing reflection text.
- Photo captions or any future freeform user text.

## Later Passes

Future Travel Book localization work should add per-locale editorial variants
only after review by language and copy quality. Each locale should preserve book
tone, layout constraints, and user-content boundaries rather than mapping these
strings one-to-one.

## L10N-02 English Source Polish Notes

This pass keeps English as the source locale and improves tone before other
languages are added. The goal is to make future translations start from polished
copy rather than temporary developer labels.

Guidelines applied:

- Use book/product language instead of implementation language.
- Prefer `book preview`, `final page`, `page layout`, and `color mood` over
  debug-like terms such as generated output, closing controls, grouping, or
  raw template labels.
- Keep PDF/editorial copy calm and durable; avoid slang, verbose explanation,
  and overly sentimental phrasing.
- Keep generated book copy separate from user-authored text. User titles,
  memory notes, POI/place names, and custom final-page text remain untouched.
- Keep route/stat labels concise because they are rendered in fixed PDF layouts.

## L10N-03 Turkish Editorial Localization Notes

This pass adds Turkish (`tr` / `tr-TR`) Travel Book localization without
translating user-authored content.

Guidelines applied:

- Use natural Turkish product language in the wizard and editor instead of
  literal English phrasing.
- Use editorial Turkish for book/PDF copy: `Seyahat Kitabı`, `Rota Atlası`,
  `Yolculuk Rotası`, and `Bir Sonraki Yolculuğa`.
- Keep Turkish metric labels compact because summary/atlas pages render in fixed
  layouts: `Gün`, `Ülke`, `Yer`, `Anı`, `Fotoğraf`, `Toplam Mesafe`.
- Keep POI, city, country, memory title, note, custom title, and custom
  reflection text exactly as the user/source provided them.
- Preserve English as the source fallback for every non-Turkish locale until the
  later ES/FR/DE/PT and ZH/JA/KO passes.

## L10N-04 Western European Editorial Localization Notes

This pass adds Spanish (`es`), French (`fr`), German (`de`), and Portuguese
(`pt`) Travel Book localization for both UI/editor helper copy and book/PDF
editorial source copy.

Guidelines applied:

- Treat this as editorial localization/transcreation, not word-for-word
  translation from English.
- Keep `Travel Archive` as the product brand and localize the book concept around
  it: `Libro de viaje`, `Carnet de voyage`, `Reisebuch`, and `Livro de
  viagem`.
- Keep summary, atlas, route, and metric labels compact because they render in
  fixed PDF layouts.
- Preserve user-authored content exactly as entered. Memory titles, notes,
  place names, book titles, custom final-page titles, and custom final-page
  text are not translated.
- Support regional tags through language-code fallback: `es-MX`, `fr-CA`,
  `de-AT`, and `pt-BR` use the corresponding base language copy.
- Keep English as fallback for unsupported locales until the CJK localization
  pass is added.

## L10N-05 CJK Editorial Localization Notes

This pass adds Simplified Chinese, Japanese, and Korean Travel Book copy.
The copy is intentionally compact because CJK strings render inside fixed book
layouts and do not behave like Latin text in line wrapping or visual width.

Guidelines applied:

- Use short product/editorial terms instead of literal English structures.
- Prefer natural book-surface terms:
  - Simplified Chinese: `旅行书`
  - Japanese: `旅の記録`
  - Korean: `여행 기록`
- Keep stats/atlas labels compact enough for PDF cards and route captions.
- Do not force the English final-page phrase structure into CJK languages.
  CJK final titles use shorter forms such as `次の旅へ` and `다음 여행으로`.
- Keep user-authored memory text, place names, book titles, and custom final
  page text untouched even when the app locale is CJK.
- Ensure PDF export can load CJK fallback fonts by locale and by detected user
  text, so an English-locale book containing Japanese, Chinese, or Korean user
  text still avoids missing glyph boxes.

## L10N-06A Place Names, Flags, And Remaining System Copy

This pass closes the largest remaining localization gaps before full
9-language regression:

- Travel Book source memories resolve system-owned country names from ISO-2
  country codes for all supported Travel Book locales.
- Localized city/place names are read from local/ref place-name sources when
  available; user-authored memory text and POI freeform names remain untouched.
- Country flag badges use ISO-2 flag emoji as a complete fallback for all
  countries instead of a small hand-coded flag subset.
- Trip day labels are generated through `TravelBookEditorialCopy` instead of
  hardcoded English such as `DAY 1`.
- Brand row copy continues to use localized `TravelBookEditorialCopy` values
  such as `SEYAHAT KİTABI`, `LIBRO DE VIAJE`, `旅行书`, `旅の記録`, and
  `여행 기록`.

User content boundaries remain unchanged: memory titles, notes, custom final
page title/text, and freeform POI names are not translated automatically.

## L10N-06C Final Regression Notes

This pass locks the 9-language Travel Book localization matrix with tests rather
than adding another language. It verifies:

- Editorial copy routing for EN/TR/ES/FR/DE/PT/ZH/JA/KO and regional tags.
- Unsupported locale fallback to English.
- Locale-aware country display names for the full 9-language surface.
- ISO-2 flag emoji fallback for countries outside the detailed painter subset.
- Turkish display uppercase for dotted/dotless I in prominent book labels.
- User-authored content boundaries stay explicit and must not be translated.

Manual QA should still export at least one PDF in each supported locale before
release, especially CJK locales, because PDF font rendering and line wrapping
are visual concerns that unit tests cannot fully prove.
