import 'package:flutter/material.dart';

import '../../../../app/design/app_design.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/widgets/motion_widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/travel_book_page_spec.dart';
import '../../domain/travel_book_theme.dart';
import '../../domain/travel_book_types.dart';
import '../travel_book_page_preview_card.dart';
import '../travel_book_v2_l10n.dart';
import 'travel_book_editor_support.dart';

class TravelBookEditorPageListTile extends StatelessWidget {
  final TravelBookPage page;
  final TravelBookPageSpec? spec;
  final TravelBookThemePack theme;
  final String localeTag;
  final bool selected;
  final int index;
  final int totalPages;
  final VoidCallback onTap;
  final VoidCallback? onInspect;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;

  const TravelBookEditorPageListTile({
    super.key,
    required this.page,
    required this.spec,
    required this.theme,
    required this.localeTag,
    required this.selected,
    required this.index,
    required this.totalPages,
    required this.onTap,
    required this.onInspect,
    required this.onMoveUp,
    required this.onMoveDown,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final title = spec == null
        ? l10n.travelBookPageKindName(
            TravelBookPageKind.values.byName(page.pageKind),
          )
        : travelBookEditorPageTitle(context, spec!);

    return PressableScale(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColorTokens.of(context).surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? AppColorTokens.of(context).visited
                  : AppColorTokens.of(context).outlineStrong,
              width: selected ? 1.2 : 1,
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 96,
                child: spec == null
                    ? Container(
                        height: 132,
                        decoration: BoxDecoration(
                          color: AppColorTokens.of(context).surfaceSoft,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          Icons.article_outlined,
                          color: AppColorTokens.of(context).textMuted,
                        ),
                      )
                    : TravelBookPagePreviewCard(
                        spec: spec!,
                        theme: theme,
                        localeTag: localeTag,
                        compact: true,
                        aspectRatio: 297 / 210,
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.travelBookPageLabel(index + 1, totalPages),
                      style: TextStyle(
                        color: AppColorTokens.of(context).textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColorTokens.of(context).textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      spec == null
                          ? l10n.travelBookTemplateName(
                              TravelBookTemplateId.values.byName(
                                page.templateId,
                              ),
                            )
                          : travelBookEditorPageMetaLabel(context, page, spec!),
                      style: TextStyle(
                        color: AppColorTokens.of(context).textSecondary,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        FilledButton.tonal(
                          onPressed: onInspect,
                          child: Text(l10n.commonEdit),
                        ),
                        const SizedBox(width: 8),
                        if (page.isManual)
                          Text(
                            l10n.travelBookManualTag,
                            style: TextStyle(
                              color: AppColorTokens.of(context).planned,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (TravelBookPageKind.values.byName(page.pageKind).isStructural)
                Padding(
                  padding: EdgeInsets.only(left: 8),
                  child: Icon(
                    Icons.lock_outline_rounded,
                    color: AppColorTokens.of(context).textMuted,
                  ),
                )
              else
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      button: true,
                      enabled: onMoveUp != null,
                      label: l10n.a11yMoveUp,
                      child: IconButton(
                        tooltip: l10n.a11yMoveUp,
                        onPressed: onMoveUp,
                        icon: const Icon(Icons.keyboard_arrow_up_rounded),
                        constraints: const BoxConstraints.tightFor(
                          width: 48,
                          height: 48,
                        ),
                        color: AppColorTokens.of(context).textSecondary,
                      ),
                    ),
                    ReorderableDragStartListener(
                      index: index,
                      child: Semantics(
                        button: true,
                        label: l10n.a11yMoveDown,
                        hint: l10n.a11yMoveUp,
                        child: SizedBox.square(
                          dimension: 48,
                          child: Icon(
                            Icons.drag_handle_rounded,
                            color: AppColorTokens.of(context).textMuted,
                          ),
                        ),
                      ),
                    ),
                    Semantics(
                      button: true,
                      enabled: onMoveDown != null,
                      label: l10n.a11yMoveDown,
                      child: IconButton(
                        tooltip: l10n.a11yMoveDown,
                        onPressed: onMoveDown,
                        icon: const Icon(Icons.keyboard_arrow_down_rounded),
                        constraints: const BoxConstraints.tightFor(
                          width: 48,
                          height: 48,
                        ),
                        color: AppColorTokens.of(context).textSecondary,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
