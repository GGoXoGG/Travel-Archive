import 'package:flutter/material.dart';

import '../../../app/design/app_design.dart';
import '../../../l10n/app_localizations.dart';

class TravelBookCreationProgress extends StatelessWidget {
  final int currentIndex;

  const TravelBookCreationProgress({super.key, required this.currentIndex});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final labels = [
      context.l10n.travelBookStudioSource,
      context.l10n.travelBookWizardChooseMemoriesTitle,
      context.l10n.travelBookEditorAppearance,
    ];
    return Semantics(
      label: '${labels[currentIndex]}, ${currentIndex + 1}/${labels.length}',
      child: Row(
        children: [
          for (var index = 0; index < labels.length; index++) ...[
            Expanded(
              child: Column(
                children: [
                  AnimatedContainer(
                    duration: AppMotion.fast,
                    height: 4,
                    decoration: BoxDecoration(
                      color: index <= currentIndex
                          ? colors.accentWarm
                          : colors.outlineSoft,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    labels[index],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption(
                      index == currentIndex
                          ? colors.textPrimary
                          : colors.textMuted,
                    ).copyWith(fontSize: 10, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            if (index != labels.length - 1)
              const SizedBox(width: AppSpacing.xs),
          ],
        ],
      ),
    );
  }
}
