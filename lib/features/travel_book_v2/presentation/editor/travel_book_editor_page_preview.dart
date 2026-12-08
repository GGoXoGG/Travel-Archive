import 'package:flutter/material.dart';

import '../../../../app/design/app_design.dart';
import '../../../../core/database/app_database.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/travel_book_page_spec.dart';
import '../../domain/travel_book_theme.dart';
import '../travel_book_page_preview_card.dart';
import '../travel_book_v2_l10n.dart';
import 'travel_book_editor_support.dart';

class TravelBookEditorSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;

  const TravelBookEditorSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: AppColorTokens.of(context).textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  style: TextStyle(
                    color: AppColorTokens.of(context).textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class TravelBookGeneratedPreviewStrip extends StatelessWidget {
  final List<TravelBookPage> pages;
  final TravelBookThemePack theme;
  final String? localeTag;

  const TravelBookGeneratedPreviewStrip({
    super.key,
    required this.pages,
    required this.theme,
    this.localeTag,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColorTokens.of(context).surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColorTokens.of(context).outlineStrong),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TravelBookEditorSectionHeader(
            title: l10n.travelBookEditorGeneratedPreview,
            subtitle: l10n.travelBookEditorGeneratedPreviewSubtitle,
          ),
          const SizedBox(height: 14),
          if (pages.isEmpty)
            Text(
              l10n.travelBookNoPagesGenerated,
              style: TextStyle(color: AppColorTokens.of(context).textSecondary),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var index = 0; index < pages.length; index++) ...[
                    _GeneratedPreviewTile(
                      page: pages[index],
                      index: index,
                      theme: theme,
                      localeTag: localeTag,
                    ),
                    if (index != pages.length - 1) const SizedBox(width: 14),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _GeneratedPreviewTile extends StatelessWidget {
  final TravelBookPage page;
  final int index;
  final TravelBookThemePack theme;
  final String? localeTag;

  const _GeneratedPreviewTile({
    required this.page,
    required this.index,
    required this.theme,
    this.localeTag,
  });

  @override
  Widget build(BuildContext context) {
    final spec = TravelBookPageSpec.fromJsonString(page.specJson);
    final title = travelBookEditorPageTitle(context, spec);

    return SizedBox(
      width: 236,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TravelBookPagePreviewCard(
            spec: spec,
            theme: theme,
            localeTag: localeTag,
            compact: true,
            aspectRatio: 297 / 210,
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n.travelBookEditorPageLabel(index + 1),
            style: TextStyle(
              color: AppColorTokens.of(context).textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.35,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColorTokens.of(context).textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            travelBookEditorPageMetaLabel(context, page, spec),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColorTokens.of(context).textSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
