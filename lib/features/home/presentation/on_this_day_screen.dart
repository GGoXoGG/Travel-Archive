import '../../../core/widgets/app_aspect_media.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/providers/content_providers.dart';
import '../../../app/providers/dashboard_providers.dart';
import '../../../app/design/app_design.dart';
import '../../../app/navigation/app_route_contract.dart';
import '../../../core/services/on_this_day_service.dart';
import '../../../core/widgets/app_screen_header.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/editorial_widgets.dart';
import '../../../core/widgets/memory_hero.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../memory/presentation/memory_detail_screen.dart';

/// On This Day screen — shows memories from the same day in previous years.
class OnThisDayScreen extends ConsumerStatefulWidget {
  final DateTime? referenceDate;

  const OnThisDayScreen({super.key, this.referenceDate});

  @override
  ConsumerState<OnThisDayScreen> createState() => _OnThisDayScreenState();
}

class _OnThisDayScreenState extends ConsumerState<OnThisDayScreen> {
  List<OnThisDayMemory>? _memories;
  bool _loading = true;
  bool _loadFailed = false;
  bool _emptyDismissScheduled = false;

  @override
  void initState() {
    super.initState();
    _loadMemories();
  }

  Future<void> _loadMemories() async {
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final service = ref.read(onThisDayServiceProvider);
      final memories = await service.getOnThisDayMemories(
        referenceDate: widget.referenceDate,
        limit: 10,
      );
      if (mounted) {
        setState(() {
          _memories = memories;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadFailed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = widget.referenceDate ?? DateTime.now();
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);

    return Scaffold(
      backgroundColor: colors.appBackground,
      body: AppContentFrame(
        role: AppContentRole.explorer,
        child: SafeArea(
          child: Column(
            children: [
              AppScreenHeader(
                family: AppScreenHeaderFamily.child,
                title: l10n.onThisDayTitle,
                subtitle: MaterialLocalizations.of(
                  context,
                ).formatMediumDate(today),
                leading: const AppRouteLeadingButton(
                  fallbackLocation: '/memories',
                ),
              ),
              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return AppStateView(
        kind: AppStateKind.loading,
        title: context.l10n.onThisDayTitle,
        message: context.l10n.commonLoading,
      );
    }

    if (_loadFailed) {
      return AppStateView(
        kind: AppStateKind.error,
        title: context.l10n.onThisDayTitle,
        message: context.l10n.commonTryAgainLater,
        primaryActionLabel: MaterialLocalizations.of(
          context,
        ).refreshIndicatorSemanticLabel,
        onPrimaryAction: _loadMemories,
      );
    }

    if (_memories == null || _memories!.isEmpty) {
      if (!_emptyDismissScheduled) {
        _emptyDismissScheduled = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/memories');
          }
        });
      }
      return const Center(child: CircularProgressIndicator());
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.headerToContent,
        AppSpacing.pageHorizontal,
        AppSpacing.xl,
      ),
      itemCount: _memories!.length,
      itemBuilder: (context, index) {
        return StaggeredRevealItem(
          index: index,
          child: _OnThisDayCard(
            memory: _memories![index],
            featured: index == 0,
          ),
        );
      },
    );
  }
}

class _OnThisDayCard extends ConsumerWidget {
  final OnThisDayMemory memory;
  final bool featured;

  const _OnThisDayCard({required this.memory, required this.featured});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColorTokens.of(context);
    final localizedContent = ref.read(localizedContentServiceProvider);
    final locale = Localizations.localeOf(context);
    final localizedPoiName = memory.poiId == null
        ? null
        : ref
              .watch(
                localizedPoiNameByIdProvider((
                  poiId: memory.poiId!,
                  fallbackName: memory.poiName ?? '',
                  languageCode: locale.languageCode,
                )),
              )
              .maybeWhen(data: (value) => value, orElse: () => memory.poiName);
    final localizedPlaceName =
        memory.placeId == null || memory.placeName == null
        ? memory.placeName
        : ref
              .watch(
                localizedPlaceNameByIdProvider((
                  placeId: memory.placeId!,
                  fallbackName: memory.placeName!,
                  languageCode: locale.languageCode,
                )),
              )
              .maybeWhen(
                data: (value) => value,
                orElse: () => memory.placeName,
              );
    final displayTitle = memory.title?.trim().isNotEmpty == true
        ? memory.title!.trim()
        : (localizedPoiName?.trim().isNotEmpty == true
              ? localizedPoiName!.trim()
              : context.l10n.quickAddDefaultTitle);
    final locationLabel = localizedContent.locationLabel(
      placeName: localizedPlaceName,
      countryId: memory.countryId,
      countryName: memory.countryName,
      locale: locale,
    );
    return Semantics(
      button: true,
      label: '$displayTitle, $locationLabel',
      child: EditorialCard(
        onTap: () async {
          unawaited(
            precacheMemoryDetailCover(context, path: memory.firstThumbnailPath),
          );
          await context.push(
            '/memory/${Uri.encodeComponent(memory.id)}',
            extra: memory.firstThumbnailPath == null
                ? null
                : MemoryDetailRouteArgs(
                    coverPath: memory.firstThumbnailPath,
                    coverAspectRatio: null,
                  ),
          );
        },
        margin: const EdgeInsets.only(bottom: AppSpacing.md),
        padding: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Years ago badge
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: colors.visited.withValues(alpha: 0.15),
              ),
              child: Row(
                children: [
                  Icon(Icons.calendar_today, size: 16, color: colors.visited),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.l10n.homeSuggestionOnThisDayHeadline(
                        memory.yearsAgo,
                      ),
                      maxLines: 2,
                      style: TextStyle(
                        color: colors.visited,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '${memory.entryDateTime.year}',
                    style: TextStyle(color: colors.textSecondary, fontSize: 13),
                  ),
                ],
              ),
            ),

            // Photo if exists
            if (memory.hasPhoto && memory.firstThumbnailPath != null)
              ClipRRect(
                child: AppLocalAspectMedia(
                  imagePath:
                      memory.firstPhotoPath ?? memory.firstThumbnailPath!,
                  maxHeight: featured ? 420 : 320,
                  errorBuilder: (_, _, _) => Container(
                    height: featured ? 260 : 190,
                    color: colors.surfaceSoft,
                    child: Icon(
                      Icons.image_not_supported,
                      color: colors.textMuted,
                      size: 40,
                    ),
                  ),
                ),
              ),

            // Content
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    displayTitle,
                    style: featured
                        ? AppTypography.sectionHeading(colors.textPrimary)
                        : AppTypography.cardHeading(colors.textPrimary),
                  ),
                  const SizedBox(height: 6),

                  // Location
                  if (locationLabel.isNotEmpty)
                    Row(
                      children: [
                        Icon(Icons.place, size: 14, color: colors.textMuted),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            locationLabel,
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 13,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),

                  // Note preview
                  if (memory.note != null && memory.note!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      memory.note!,
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 14,
                        height: 1.4,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],

                  // Rating
                  if (memory.rating != null && memory.rating! > 0) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: List.generate(5, (i) {
                        return Icon(
                          i < memory.rating! ? Icons.star : Icons.star_border,
                          size: 18,
                          color: i < memory.rating!
                              ? colors.wishlist
                              : colors.textMuted,
                        );
                      }),
                    ),
                  ],
                  // Photo count badge
                  if (memory.photoCount > 1) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(
                          Icons.photo_library,
                          size: 14,
                          color: colors.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          context.l10n.poiPhotosCount(memory.photoCount),
                          style: TextStyle(
                            color: colors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
