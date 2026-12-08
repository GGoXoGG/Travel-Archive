#!/usr/bin/env python3
"""Check source contracts for the Travel Book editor and renderer.

These checks run without Flutter. The Flutter test suite covers rendering
and runtime behavior.
"""
from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]


def read(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


def between(source: str, start: str, end: str) -> str:
    a = source.find(start)
    if a < 0:
        return ""
    b = source.find(end, a + len(start))
    if b < 0:
        return ""
    return source[a:b]


@dataclass(frozen=True)
class Check:
    name: str
    ok: bool
    detail: str


def collect_checks(read_source=read) -> list[Check]:
    read = read_source
    composition = read(
        "lib/features/travel_book_v2/application/travel_book_composition_service.dart"
    )
    project = read(
        "lib/features/travel_book_v2/application/travel_book_project_service.dart"
    )
    adaptive = read(
        "lib/features/travel_book_v2/application/"
        "travel_book_adaptive_memory_composition_service.dart"
    )
    semantics = read(
        "lib/features/travel_book_v2/application/travel_book_memory_semantic_resolver.dart"
    )
    options = read(
        "lib/features/travel_book_v2/application/travel_book_memory_composition_options_service.dart"
    )
    solver = read(
        "lib/features/travel_book_v2/application/travel_book_memory_layout_solver.dart"
    )
    layout_decision = read(
        "lib/features/travel_book_v2/application/travel_book_memory_layout_decision_service.dart"
    )
    editor_state_service = read(
        "lib/features/travel_book_v2/application/travel_book_editor_state_service.dart"
    )
    composition_options = read(
        "lib/features/travel_book_v2/application/travel_book_memory_composition_options_service.dart"
    )
    preflight = read(
        "lib/features/travel_book_v2/application/travel_book_media_preflight_service.dart"
    )
    resolved_layout = read(
        "lib/features/travel_book_v2/application/travel_book_resolved_photo_layout_service.dart"
    )
    metrics = read(
        "lib/features/travel_book_v2/application/travel_book_photo_metrics_service.dart"
    )
    rhythm = read(
        "lib/features/travel_book_v2/application/travel_book_page_rhythm_optimizer.dart"
    )
    author_intent = read(
        "lib/features/travel_book_v2/application/"
        "travel_book_adaptive_author_intent_reconciler.dart"
    )
    editor_state_domain = read(
        "lib/features/travel_book_v2/domain/travel_book_editor_state.dart"
    )
    author_intent_tests = read("test/travel_book_author_intent_persistence_test.dart")
    narrative = read(
        "lib/features/travel_book_v2/application/travel_book_narrative_layout_service.dart"
    )
    preview = read(
        "lib/features/travel_book_v2/application/rendering/"
        "travel_book_preview_renderer.dart"
    )
    render_facade = read(
        "lib/features/travel_book_v2/application/travel_book_render_service.dart"
    )
    pdf = read(
        "lib/features/travel_book_v2/application/rendering/travel_book_pdf_renderer.dart"
    )
    shared = read(
        "lib/features/travel_book_v2/application/rendering/travel_book_render_shared.dart"
    )
    semantic = read(
        "lib/features/travel_book_v2/application/travel_book_memory_semantic_resolver.dart"
    )
    options = read(
        "lib/features/travel_book_v2/application/"
        "travel_book_memory_composition_options_service.dart"
    )

    invariants = read("lib/features/travel_book_v2/application/rendering/travel_book_render_invariant_validator.dart")
    photo_resolver = read("lib/features/travel_book_v2/application/rendering/travel_book_photo_resolver.dart")
    preview_photo = between(preview, "class _PreviewPhotoBlock", "class _PreviewIntroWelcomeTemplate")

    pdf_build = between(
        pdf, "Future<Uint8List> buildPdfBytes", "Future<pw.Widget> _buildPdfPage"
    )
    preview_story_canvas = between(
        preview,
        "class _PreviewStoryEditorialCanvas",
        "class _PreviewMemoryGalleryTemplate",
    )
    story_raster = between(
        pdf,
        "_renderStoryEditorialPageImage({",
        "Future<pw.MemoryImage?> _renderGalleryEditorialPageImage",
    )
    preview_stage = between(
        preview,
        "class _PreviewAdaptivePhotoStage",
        "class _PreviewMemoryScaffold",
    )
    pdf_stage = between(
        pdf,
        "pw.Widget _buildPdfAdaptivePhotoStage",
        "Future<pw.Widget> _buildPdfMemoryScaffold",
    )
    preview_caption = between(
        preview, "class _PreviewCaptionCard", "class _PreviewChapterHeader"
    )

    checks = [
        Check(
            "single production composition boundary",
            "_compositionService.composeProduction(" in project
            and "TravelBookCompositionMode" not in composition
            and "TravelBookGenerator" not in project,
            "project creation/regeneration must flow through composition service",
        ),
        Check(
            "project service does not call paginator directly",
            ".buildPages(" not in project,
            "prevents a second production page-composition path",
        ),
        Check(
            "source semantic fallback is part of final composition invariants",
            "memories: request.memories" in composition
            and "sourceMemoryById" in composition
            and "memory: sourceMemoryById[memoryId]" in composition
            and "localeTag: localeTag" in composition,
            "blank legacy editor snapshots must not erase source title/place/country/date",
        ),
        Check(
            "editor composition options measure the same source semantics as production",
            "SourceMemory? memory" in options
            and "memory: memory" in options
            and "dateLabel: labels.dateLabel" in options
            and "memory?.date.toIso8601String()" in options,
            "source refresh must invalidate stale compatible-layout choices",
        ),
        Check(
            "semantic resolver has no hard-coded English Memory fallback",
            "return copy.summaryMemorySingular;" in semantics
            and "return 'Memory';" not in semantics,
            "anonymous legacy pages use localized editorial copy",
        ),
        Check(
            "adaptive pages persist exact photo geometry",
            "PhotoLayoutBlock(" in adaptive
            and "TravelBookMemoryLayoutSolver.currentSolverVersion" in adaptive
            and "planId:" in adaptive,
            "preview/PDF must consume one durable no-crop plan",
        ),
        Check(
            "solver supports only renderer-safe 1-6 photo pages",
            "maxPhotosPerPage" in solver and "currentSolverVersion = 4" in solver,
            "oversized selections belong to pagination, never renderer truncation",
        ),
        Check(
            "solver fails closed on invalid archival aspect ratios",
            "void _validateAspectRatios" in solver
            and "Photo aspect ratio must be positive and finite." in solver
            and "return 1.0" not in between(
                solver, "void _validateAspectRatios", "List<TravelBookPhotoLayoutPlan> _dedupePlans"
            )
            and "invalid source ratios fail closed instead of fabricating square geometry"
            in read("test/travel_book_memory_layout_solver_test.dart"),
            "missing/corrupt dimensions can never be disguised as a fake 1:1 photo",
        ),
        Check(
            "solver documents exact source-ratio geometry",
            "slot $i must preserve source aspect ratio exactly"
            in read("test/travel_book_memory_layout_solver_test.dart"),
            "every slot must physically match its source ratio",
        ),
        Check(
            "editor layout choices exclude runtime emergency fallbacks",
            "editorCompatiblePlans(aspectRatios: ratios)" in editor_state_service
            and "isPlanEditoriallyUsable(decision.plan)" in composition_options
            and "List<TravelBookPhotoLayoutPlan> editorCompatiblePlans" in solver,
            "only editorially-legible no-crop arrangements may be user-selectable",
        ),
        Check(
            "composition revision fingerprints semantic author provenance",
            "step.locationLabelIsManual" in composition_options
            and "step.dateLabelIsManual" in composition_options,
            "stale editor options cannot survive a generated-to-manual semantic transition",
        ),
        Check(
            "preview adaptive stage consumes persisted geometry",
            "TravelBookResolvedPhotoLayoutService().resolve" in preview_stage
            and "persistedLayout: layout" in preview_stage,
            "no preview-only layout algorithm",
        ),
        Check(
            "PDF adaptive stage consumes persisted geometry",
            "TravelBookResolvedPhotoLayoutService().resolve" in pdf_stage
            and "persistedLayout: data.photoLayout" in pdf_stage,
            "no PDF-only layout algorithm",
        ),
        Check(
            "adaptive renderer requires explicit book locale",
            "adaptive_memory_locale_missing" in invariants
            and "localeTag: normalizedLocale" in invariants
            and "normalizedLocale == null || normalizedLocale.isEmpty" in invariants
            and "throw StateError(" in invariants
            and "? 'en'" not in invariants
            and render_facade.count("_invariants.validate(") == 2
            and "surface: 'preview'" in render_facade
            and "surface: 'pdf_page_$index'" in render_facade,
            "print-fit validation must use the exact persisted book locale, never an English guess",
        ),
        Check(
            "one physical photo-stage fit contract serves editor scoring and both renderers",
            "TravelBookPhotoStageGeometryService().fit(" in solver
            and "TravelBookPhotoStageGeometryService().fit(" in layout_decision
            and "TravelBookPhotoStageGeometryService().fit(" in preview_stage
            and "TravelBookPhotoStageGeometryService().fit(" in pdf_stage,
            "editor compatibility, resolution ranking, preview and PDF must contain the same exact stage",
        ),
        Check(
            "adaptive image stages preserve full image bounds",
            "preserveFullImageBounds: true" in preview_stage
            and "preserveFullImageBounds: true" in pdf_stage,
            "archival photos cannot be decoratively cropped",
        ),
        Check(
            "canonical adaptive preview uses bounded preview media and fails closed",
            "_resolvePreviewPhotoPath(photo!)" in preview_photo
            and "firstUsablePath([photo.thumbnailPath, photo.localPath])" in photo_resolver
            and "firstUsablePath([photo.localPath, photo.thumbnailPath])" in photo_resolver
            and "photoDecodeWidth: photoDecodeWidth.clamp(1, 4096)" in render_facade
            and "requireResolvedMedia: true" in preview_stage
            and "if (requireResolvedMedia)" in preview_photo
            and "!File(path).existsSync()" in preview_photo
            and "Adaptive memory media became unavailable before canonical preview photo-stage render"
            in preview,
            "preview keeps its bounded thumbnail-first policy; missing/corrupt media must fail closed while geometry stays shared",
        ),
        Check(
            "layout recovery is canonicalized by photo slot",
            "final sortedPhotos = List<PhotoBlock>.from(photos)" in resolved_layout
            and "sort((a, b) => a.slot.compareTo(b.slot))" in resolved_layout
            and "slot: sortedPhotos[index].slot" in resolved_layout,
            "legacy/manual serialization order cannot change which photo receives which no-crop rectangle",
        ),
        Check(
            "media preflight rejects content URIs until materialized",
            "value.startsWith('content://')" in preflight,
            "dart:io renderers cannot consume Android content URIs directly",
        ),
        Check(
            "missing media never receives fabricated square metrics",
            "if (dimensions == null) continue;" in metrics
            and "width: 1200" not in metrics
            and "height: 1200" not in metrics,
            "a missing/corrupt asset must disappear and reflow before layout",
        ),
        Check(
            "photo metric cache fingerprints active source identity",
            "_fileRevisionToken" in metrics
            and "activeRevision != existing.updatedAt" in metrics
            and "for (final codeUnit in path.codeUnits)" in metrics
            and "mixInt(stat.size);" in metrics
            and "mixInt(stat.modified.millisecondsSinceEpoch);" in metrics,
            "thumbnail/original swaps and replaced files must invalidate persisted no-crop geometry",
        ),
        Check(
            "reappearing older original cache regression is covered",
            "older original reappearing after thumbnail fallback invalidates cached geometry by source identity"
            in read("test/travel_book_photo_metrics_service_test.dart")
            and "DateTime.utc(2020, 1, 1)"
            in read("test/travel_book_photo_metrics_service_test.dart"),
            "cache freshness cannot depend on mtime monotonicity",
        ),
        Check(
            "noncompact story preview uses exact PDF story painter",
            "_StoryEditorialPainter(" in preview_story_canvas
            and "TravelBookStorySurfaceContract.rasterPageWidth"
            in preview_story_canvas
            and "TravelBookStorySurfaceContract.rasterPageHeight"
            in preview_story_canvas,
            "WYSIWYG story typography/geometry must not be approximated",
        ),
        Check(
            "PDF story raster uses canonical story dimensions",
            "_StoryEditorialPainter(" in story_raster
            and "TravelBookStorySurfaceContract.rasterPageWidth" in story_raster
            and "TravelBookStorySurfaceContract.rasterPageHeight" in story_raster,
            "story preview/PDF need one physical coordinate system",
        ),
        Check(
            "decoded preview codecs are disposed",
            "codec?.dispose();" in shared,
            "long preview sessions must not leak codec resources",
        ),
        Check(
            "canonical caption preview has no scroll escape hatch",
            "SingleChildScrollView" not in preview_caption,
            "scrolling would hide print-surface overflow instead of failing it",
        ),
        Check(
            "finished PDF has no exporter page-number overlay",
            "context.pageNumber" not in pdf_build
            and "context.pagesCount" not in pdf_build,
            "removes the 5/14-style overlay from the book",
        ),
        Check(
            "PDF pill radii stay inside their physical widgets",
            "pw.BorderRadius.circular(999)" not in pdf
            and "pw.BorderRadius.circular(999)" not in shared,
            "package:pdf does not clamp sentinel radii and can otherwise flood most of a page with the chip color",
        ),
        Check(
            "PDF export is assembled page by page",
            "pdf.addPage(" in pdf_build and "final widgets = <pw.Widget>[]" not in pdf_build,
            "large books must not retain every rendered page widget",
        ),
        Check(
            "composition fails closed on adaptive invariant errors",
            "if (diagnostics.hasErrors)" in composition
            and "Adaptive Travel Book composition invariant failed" in composition,
            "invalid adaptive output cannot silently reach export",
        ),
        Check(
            "page rhythm optimizer is bounded",
            "_beamWidth" in rhythm
            and "expanded.sublist(0, _beamWidth)" in rhythm,
            "sequence optimization must stay deterministic on long books",
        ),
        Check(
            "narrative pagination never manufactures an overflowing remainder",
            "continuation.add(remaining)" not in narrative
            and "narrative cannot fit any continuation text without clipping" in narrative
            and "return best > 0 ? String.fromCharCodes(runes.take(best)) : '';" in narrative,
            "authored prose must either fit a measured page or fail before persistence/rendering",
        ),
        Check(
            "semantic layout measurement is locale-bound",
            "required String localeTag" in semantic
            and "localeTag: localeTag" in options
            and composition.count("localeTag: localeTag") >= 2,
            "composition/options must measure the exact localized strings the renderer will print",
        ),
        Check(
            "semantic diagnostics retain source-memory fallback context",
            "final sourceMemoryById = <String, SourceMemory>" in composition
            and "memory: sourceMemoryById[memoryId]" in composition
            and "final expectedDate = expectedLabels.dateLabel?.trim();" in composition,
            "blank legacy editor snapshots must still be checked against source title/location/country/date",
        ),
        Check(
            "manual exact layout locks are regression-tested",
            "manual exact photo layout lock survives adaptive composition byte-for-byte"
            in read("test/travel_book_composition_service_test.dart"),
            "author intent is immutable unless media geometry invalidates it",
        ),
        Check(
            "300+ page rhythm determinism is regression-tested",
            "300+ page rhythm optimization remains deterministic"
            in read("test/travel_book_page_rhythm_optimizer_test.dart"),
            "long-book quality cannot rely on small fixtures only",
        ),
        Check(
            "editor source sync is a real migration boundary",
            "state.version > travelBookEditorStateCurrentVersion" in editor_state_service
            and "TravelBookEditorStateMigrationService().migrate(state)"
            in editor_state_service
            and "source sync structurally migrates legacy state before merging source data"
            in author_intent_tests,
            "older durable states cannot be version-stamped current without structural repair",
        ),
        Check(
            "durable semantic provenance covers title note location and date",
            all(
                token in editor_state_domain
                for token in (
                    "final bool titleIsManual;",
                    "final bool noteIsManual;",
                    "final bool locationLabelIsManual;",
                    "final bool dateLabelIsManual;",
                )
            )
            and "existing.titleIsManual ? existing.title : seeded.title"
            in editor_state_service
            and "existing.noteIsManual ? existing.note : seeded.note"
            in editor_state_service,
            "regeneration cannot silently replace authored memory semantics with refreshed source text",
        ),
        Check(
            "manual chapter order survives source synchronization",
            "final bool memoryOrderIsManual;" in editor_state_domain
            and "if (state.memoryOrderIsManual)" in editor_state_service
            and "memoryOrderIsManual: true" in editor_state_service
            and "manual memory order survives source refresh and appends new memories"
            in author_intent_tests,
            "explicit chapter order is durable author intent rather than a transient UI sort",
        ),
        Check(
            "hero identity is separate from authored photo order",
            "final String? heroPhotoIdOverride;" in editor_state_domain
            and "heroPhotoIdOverride: 'p2'" in author_intent_tests
            and "expect(group.photoIds, const <String>['p1', 'p2', 'p3']);"
            in author_intent_tests,
            "choosing a hero must not rewrite the user's page membership/order",
        ),
        Check(
            "hero and layout locks are revalidated as one physical contract",
            "editorHeroCompatiblePlans" in author_intent
            and "isLeadSlotDominant" in author_intent
            and "author_layout_lock_cleared_hero_incompatible" in author_intent,
            "media dimension changes cannot leave an impossible persisted hero/layout pair",
        ),
    ]

    return checks


def main() -> int:
    checks = collect_checks()
    failures = [c for c in checks if not c.ok]
    for check in checks:
        mark = "PASS" if check.ok else "FAIL"
        print(f"[{mark}] {check.name}: {check.detail}")
    print()
    print(f"Static Patch 1 contracts: {len(checks) - len(failures)}/{len(checks)} passed")
    if failures:
        return 1
    print("NOTE: Flutter analyze/test/golden validation is still required.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
