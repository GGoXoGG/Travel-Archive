import 'package:flutter/widgets.dart';

import 'app_window_class.dart';

enum AppSurfaceRole {
  plainSection,
  groupedList,
  utilityCard,
  richEditorialCard,
  hero,
  mapChrome,
  modal,
}

enum AppButtonSizeRole { prominent, standard, compactVisual, iconOnly }

enum AppScreenHeaderRole { rootEditorial, childCompact, formCompact }

/// Semantic geometry for a screen family.
///
/// Primitive spacing remains in [AppSpacing]. These values describe why space
/// exists, which keeps a dense map surface from shrinking an editorial hero or
/// an accessible form by accident.
@immutable
class AppLayoutMetrics {
  final double childHeaderTop;
  final double rootHeaderTop;
  final double formHeaderTop;
  final double pageHorizontalUtility;
  final double pageHorizontalComfortable;
  final double headerToContentUtility;
  final double sectionGapUtility;
  final double sectionGapEditorial;
  final double utilityCardPadding;
  final double richCardPadding;
  final double mapChromePadding;
  final double searchFieldMinHeight;
  final double chipVisualHeight;
  final double standardActionHeight;
  final double compactActionVisualHeight;

  const AppLayoutMetrics._({
    required this.childHeaderTop,
    required this.rootHeaderTop,
    required this.formHeaderTop,
    required this.pageHorizontalUtility,
    required this.pageHorizontalComfortable,
    required this.headerToContentUtility,
    required this.sectionGapUtility,
    required this.sectionGapEditorial,
    required this.utilityCardPadding,
    required this.richCardPadding,
    required this.mapChromePadding,
    required this.searchFieldMinHeight,
    required this.chipVisualHeight,
    required this.standardActionHeight,
    required this.compactActionVisualHeight,
  });

  static const compact = AppLayoutMetrics._(
    childHeaderTop: 8,
    rootHeaderTop: 12,
    formHeaderTop: 8,
    pageHorizontalUtility: 16,
    pageHorizontalComfortable: 20,
    headerToContentUtility: 12,
    sectionGapUtility: 16,
    sectionGapEditorial: 24,
    utilityCardPadding: 14,
    richCardPadding: 20,
    mapChromePadding: 10,
    searchFieldMinHeight: 54,
    chipVisualHeight: 36,
    standardActionHeight: 48,
    compactActionVisualHeight: 42,
  );

  static const medium = AppLayoutMetrics._(
    childHeaderTop: 12,
    rootHeaderTop: 16,
    formHeaderTop: 12,
    pageHorizontalUtility: 20,
    pageHorizontalComfortable: 24,
    headerToContentUtility: 16,
    sectionGapUtility: 20,
    sectionGapEditorial: 28,
    utilityCardPadding: 16,
    richCardPadding: 20,
    mapChromePadding: 12,
    searchFieldMinHeight: 56,
    chipVisualHeight: 40,
    standardActionHeight: 48,
    compactActionVisualHeight: 44,
  );

  static const expanded = AppLayoutMetrics._(
    childHeaderTop: 16,
    rootHeaderTop: 20,
    formHeaderTop: 16,
    pageHorizontalUtility: 24,
    pageHorizontalComfortable: 32,
    headerToContentUtility: 20,
    sectionGapUtility: 24,
    sectionGapEditorial: 32,
    utilityCardPadding: 16,
    richCardPadding: 20,
    mapChromePadding: 12,
    searchFieldMinHeight: 56,
    chipVisualHeight: 40,
    standardActionHeight: 48,
    compactActionVisualHeight: 44,
  );

  static AppLayoutMetrics of(BuildContext context) {
    return switch (context.appWindowMetrics.widthClass) {
      AppWidthClass.compact => compact,
      AppWidthClass.medium => medium,
      AppWidthClass.expanded ||
      AppWidthClass.large ||
      AppWidthClass.extraLarge => expanded,
    };
  }
}
