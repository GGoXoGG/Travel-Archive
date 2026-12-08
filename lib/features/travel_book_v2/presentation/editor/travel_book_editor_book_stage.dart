import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/design/app_design.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/widgets/motion_widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/travel_book_page_spec.dart';
import '../../domain/travel_book_page_spec_editing.dart';
import '../../domain/travel_book_theme.dart';
import '../travel_book_color_utils.dart';
import '../travel_book_page_preview_card.dart';

class TravelBookBookViewerStage extends StatelessWidget {
  final List<TravelBookPage> pages;
  final String selectedPageId;
  final TravelBookThemePack theme;
  final String? localeTag;
  final ValueChanged<String> onPageSelected;

  const TravelBookBookViewerStage({
    super.key,
    required this.pages,
    required this.selectedPageId,
    required this.theme,
    this.localeTag,
    required this.onPageSelected,
  });

  @override
  Widget build(BuildContext context) {
    final selectedIndex = pages.indexWhere((page) => page.id == selectedPageId);
    final currentIndex = selectedIndex >= 0 ? selectedIndex : 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final showSpread = constraints.maxWidth >= 920;
        final spreadStart = showSpread
            ? (currentIndex.isOdd ? currentIndex - 1 : currentIndex)
            : currentIndex;
        final visibleCount = showSpread ? 2 : 1;
        final lastVisiblePage = math.min(
          spreadStart + visibleCount,
          pages.length,
        );
        final progressValue = pages.isEmpty
            ? 0.0
            : lastVisiblePage / pages.length;
        final pageLabel = showSpread
            ? '${spreadStart + 1}-${math.min(spreadStart + 2, pages.length)} / ${pages.length}'
            : '${currentIndex + 1} / ${pages.length}';
        final canGoBack = showSpread ? spreadStart > 0 : currentIndex > 0;
        final canGoForward = showSpread
            ? spreadStart + 2 < pages.length
            : currentIndex < pages.length - 1;
        final previousIndex = showSpread
            ? math.max(0, spreadStart - 2)
            : currentIndex - 1;
        final nextIndex = showSpread
            ? math.min(pages.length - 1, spreadStart + 2)
            : currentIndex + 1;

        return Container(
          padding: EdgeInsets.all(showSpread ? 20 : 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1B2433), Color(0xFF0E141D)],
            ),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.24),
                blurRadius: 30,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              MotionFadeSwitcher(
                duration: MotionDurations.page,
                beginOffsetY: 0,
                child: KeyedSubtree(
                  key: ValueKey(
                    '${showSpread ? spreadStart : currentIndex}-$showSpread',
                  ),
                  child: AspectRatio(
                    aspectRatio: showSpread ? 29.7 / 21 : 210 / 297,
                    child: _BookViewerCanvas(
                      pages: pages,
                      selectedIndex: currentIndex,
                      startIndex: spreadStart,
                      showSpread: showSpread,
                      theme: theme,
                      localeTag: localeTag,
                      onPageSelected: onPageSelected,
                    ),
                  ),
                ),
              ),
              if (canGoBack)
                Positioned(
                  left: showSpread ? 18 : 10,
                  child: _BookNavButton(
                    icon: Icons.chevron_left_rounded,
                    onTap: () => onPageSelected(pages[previousIndex].id),
                  ),
                ),
              if (canGoForward)
                Positioned(
                  right: showSpread ? 18 : 10,
                  child: _BookNavButton(
                    icon: Icons.chevron_right_rounded,
                    onTap: () => onPageSelected(pages[nextIndex].id),
                  ),
                ),
              Positioned(
                right: 16,
                bottom: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    pageLabel,
                    style: TextStyle(
                      color: travelBookColorFromHex(theme.colors.textPrimary),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(12),
                  ),
                  child: LinearProgressIndicator(
                    value: progressValue,
                    minHeight: 4,
                    backgroundColor: Colors.white.withValues(alpha: 0.12),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      travelBookColorFromHex(theme.colors.accent),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BookViewerCanvas extends StatelessWidget {
  final List<TravelBookPage> pages;
  final int selectedIndex;
  final int startIndex;
  final bool showSpread;
  final TravelBookThemePack theme;
  final String? localeTag;
  final ValueChanged<String> onPageSelected;

  const _BookViewerCanvas({
    required this.pages,
    required this.selectedIndex,
    required this.startIndex,
    required this.showSpread,
    required this.theme,
    this.localeTag,
    required this.onPageSelected,
  });

  @override
  Widget build(BuildContext context) {
    final paperTone = travelBookColorFromHex(
      theme.colors.surface,
    ).withValues(alpha: 0.96);
    final leftPage = pages[startIndex];
    final leftSpec = tryParseTravelBookPageSpec(leftPage.specJson);
    final rightIndex = showSpread && startIndex + 1 < pages.length
        ? startIndex + 1
        : null;
    final rightPage = rightIndex == null ? null : pages[rightIndex];
    final rightSpec = rightPage == null
        ? null
        : tryParseTravelBookPageSpec(rightPage.specJson);

    if (!showSpread) {
      return _BookStagePage(
        page: leftPage,
        spec: leftSpec,
        theme: theme,
        localeTag: localeTag,
        selected: selectedIndex == startIndex,
        totalPages: pages.length,
        pageNumber: startIndex + 1,
        onTap: () => onPageSelected(leftPage.id),
      );
    }

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: paperTone,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: _BookStagePage(
              page: leftPage,
              spec: leftSpec,
              theme: theme,
              localeTag: localeTag,
              selected: selectedIndex == startIndex,
              totalPages: pages.length,
              pageNumber: startIndex + 1,
              onTap: () => onPageSelected(leftPage.id),
            ),
          ),
          Container(
            width: 18,
            margin: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Colors.black.withValues(alpha: 0.14),
                  Colors.white.withValues(alpha: 0.08),
                  Colors.black.withValues(alpha: 0.12),
                ],
              ),
            ),
          ),
          Expanded(
            child: rightPage == null
                ? _BookStagePlaceholderPage(theme: theme)
                : _BookStagePage(
                    page: rightPage,
                    spec: rightSpec,
                    theme: theme,
                    localeTag: localeTag,
                    selected: selectedIndex == rightIndex,
                    totalPages: pages.length,
                    pageNumber: rightIndex! + 1,
                    onTap: () => onPageSelected(rightPage.id),
                  ),
          ),
        ],
      ),
    );
  }
}

class _BookStagePage extends StatelessWidget {
  final TravelBookPage page;
  final TravelBookPageSpec? spec;
  final TravelBookThemePack theme;
  final String? localeTag;
  final bool selected;
  final int totalPages;
  final int pageNumber;
  final VoidCallback onTap;

  const _BookStagePage({
    required this.page,
    required this.spec,
    required this.theme,
    this.localeTag,
    required this.selected,
    required this.totalPages,
    required this.pageNumber,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accentColor = travelBookColorFromHex(theme.colors.accent);

    return PressableScale(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: MotionDurations.card,
          curve: MotionCurves.entrance,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? accentColor.withValues(alpha: 0.95)
                  : Colors.transparent,
              width: 2,
            ),
          ),
          child: Stack(
            children: [
              spec == null
                  ? _BookStagePlaceholderPage(theme: theme)
                  : TravelBookPagePreviewCard(
                      spec: spec!,
                      theme: theme,
                      localeTag: localeTag,
                      bookStyle: true,
                      aspectRatio: 297 / 210,
                    ),
              Positioned(
                top: 12,
                left: 12,
                child: TravelBookEditorInfoPill(
                  icon: Icons.auto_stories_outlined,
                  label: context.l10n.travelBookPageLabel(
                    pageNumber,
                    totalPages,
                  ),
                  accentColor: selected ? accentColor : null,
                ),
              ),
              if (page.isManual)
                Positioned(
                  top: 12,
                  right: 12,
                  child: TravelBookEditorInfoPill(
                    icon: Icons.edit_note_rounded,
                    label: context.l10n.travelBookManualTag,
                    accentColor: AppColorTokens.of(context).planned,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BookStagePlaceholderPage extends StatelessWidget {
  final TravelBookThemePack theme;

  const _BookStagePlaceholderPage({required this.theme});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 210 / 297,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.74),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
        ),
        child: Center(
          child: Icon(
            Icons.menu_book_rounded,
            size: 42,
            color: travelBookColorFromHex(
              theme.colors.textSecondary,
            ).withValues(alpha: 0.45),
          ),
        ),
      ),
    );
  }
}

class _BookNavButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _BookNavButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.94),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 46,
          height: 46,
          child: Icon(icon, color: const Color(0xFF243243)),
        ),
      ),
    );
  }
}

class TravelBookEditorInfoPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? accentColor;

  const TravelBookEditorInfoPill({
    super.key,
    required this.icon,
    required this.label,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final tint = accentColor ?? AppColorTokens.of(context).textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tint.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: tint),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: tint,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
