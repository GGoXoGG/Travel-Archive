import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/dashboard_providers.dart';
import '../../../app/providers/database_providers.dart';
import '../../../app/design/app_design.dart';
import '../../../core/widgets/app_adaptive_collection.dart';
import '../../../app/navigation/app_route_contract.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/daos/trip_dao.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/locale_formatters.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../core/widgets/app_screen_header.dart';
import '../../../core/widgets/app_search_field.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/widgets/app_dialog.dart';

class TripsScreen extends ConsumerStatefulWidget {
  final bool pickerMode;

  const TripsScreen({super.key, this.pickerMode = false});

  @override
  ConsumerState<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends ConsumerState<TripsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  bool _createFabExtended = true;

  bool _handleScroll(UserScrollNotification notification) {
    final nextExtended = notification.direction != ScrollDirection.reverse;
    if (_createFabExtended != nextExtended) {
      setState(() => _createFabExtended = nextExtended);
    }
    return false;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _createTrip() async {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    final controller = TextEditingController();
    final title = await showAppDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: colors.surface,
        title: Text(
          l10n.tripNewDialogTitle,
          style: AppTypography.cardTitle(colors.textPrimary),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: AppTypography.body(colors.textPrimary),
          decoration: InputDecoration(
            hintText: l10n.tripTitleHint,
            hintStyle: AppTypography.body(colors.textMuted),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            style: FilledButton.styleFrom(
              backgroundColor: colors.primaryActionDark,
            ),
            child: Text(l10n.commonCreate),
          ),
        ],
      ),
    );
    if (!mounted || title == null || title.isEmpty) return;

    final newTrip = TripsCompanion.insert(
      id: IdGenerator.uuid(),
      title: title,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    await ref.read(tripDaoProvider).insertTrip(newTrip);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tripsAsync = ref.watch(allTripSummariesProvider);
    final showCreateFab =
        !widget.pickerMode &&
        tripsAsync.maybeWhen(
          data: (trips) => trips.isNotEmpty,
          orElse: () => false,
        );
    return Scaffold(
      backgroundColor: AppColorTokens.of(context).appBackground,
      floatingActionButton: showCreateFab
          ? FloatingActionButton.extended(
              key: const ValueKey('trips-create-fab'),
              isExtended: _createFabExtended,
              onPressed: _createTrip,
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.tripNew),
            )
          : null,
      body: SafeArea(
        child: Column(
          children: [
            AppScreenHeader(
              family: AppScreenHeaderFamily.child,
              contentRole: AppContentRole.wide,
              title: widget.pickerMode ? l10n.tripSelectTitle : l10n.tripsLabel,
              leading: const AppRouteLeadingButton(
                fallbackLocation: '/memories',
              ),
              trailing: null,
            ),
            AnimatedSectionReveal(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                child: AppSearchField.inline(
                  controller: _searchController,
                  hintText: l10n.tripsSearchHint,
                  clearTooltip: l10n.searchClear,
                  onChanged: (value) => setState(() => _query = value.trim()),
                  onClear: _query.isEmpty
                      ? null
                      : () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                ),
              ),
            ),
            Expanded(
              child: NotificationListener<UserScrollNotification>(
                onNotification: _handleScroll,
                child: MotionFadeSwitcher(
                  duration: MotionDurations.skeletonSwap,
                  beginOffsetY: 0.01,
                  child: tripsAsync.when(
                    data: (trips) {
                      final normalized = _query.toLowerCase();
                      final filtered = normalized.isEmpty
                          ? trips
                          : trips
                                .where(
                                  (trip) => trip.title.toLowerCase().contains(
                                    normalized,
                                  ),
                                )
                                .toList();

                      if (filtered.isEmpty) {
                        return _TripsEmptyState(
                          key: ValueKey('trips-empty-$normalized'),
                          hasQuery: normalized.isNotEmpty,
                          onCreate: _createTrip,
                        );
                      }

                      return AppAdaptiveCollection(
                        key: ValueKey(
                          'trips-list-$normalized-${filtered.length}',
                        ),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                        itemCount: filtered.length,
                        itemBuilder: (context, index, cards) {
                          final trip = filtered[index];
                          return StaggeredRevealItem(
                            index: index,
                            child: _TripCard(
                              trip: trip,
                              visual: cards,
                              pickerMode: widget.pickerMode,
                              onTap: () {
                                if (widget.pickerMode) {
                                  context.pop(trip);
                                } else {
                                  context.push(
                                    '/trip/${Uri.encodeComponent(trip.id)}',
                                  );
                                }
                              },
                            ),
                          );
                        },
                      );
                    },
                    loading: () => AppStateView(
                      key: ValueKey('trips-loading'),
                      kind: AppStateKind.loading,
                      title: l10n.tripsLabel,
                      message: l10n.commonLoading,
                    ),
                    error: (_, _) => AppStateView(
                      key: const ValueKey('trips-error'),
                      kind: AppStateKind.error,
                      title: l10n.commonSomethingWentWrong,
                      message: l10n.commonTryAgainLater,
                      primaryActionLabel: l10n.commonRetry,
                      onPrimaryAction: () =>
                          ref.invalidate(allTripSummariesProvider),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  final TripSummary trip;
  final bool visual;
  final bool pickerMode;
  final VoidCallback onTap;

  const _TripCard({
    required this.trip,
    this.visual = false,
    required this.pickerMode,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Semantics(
      button: true,
      label: trip.title,
      child: PressableScale(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.borderLg,
            child: Ink(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: colors.surfaceRaised,
                borderRadius: AppRadius.borderLg,
                border: Border.all(color: colors.outlineSoft),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (visual) ...[
                    _TripCover(
                      tripId: trip.id,
                      path: trip.coverPhotoPath,
                      visual: true,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  Row(
                    children: [
                      if (!visual)
                        _TripCover(tripId: trip.id, path: trip.coverPhotoPath),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              trip.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.cardTitle(
                                colors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              _formatDateRange(context, trip),
                              style: AppTypography.caption(
                                colors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _TripMetaPill(
                                  icon: Icons.auto_stories_rounded,
                                  label: context.l10n.tripMemoryCountLabel(
                                    trip.memoryCount,
                                  ),
                                ),
                                _TripMetaPill(
                                  icon: Icons.photo_library_rounded,
                                  label: context.l10n.tripPhotoCountLabel(
                                    trip.photoCount,
                                  ),
                                ),
                                _TripMetaPill(
                                  icon: Icons.place_rounded,
                                  label: context.l10n.tripPlaceCountLabel(
                                    trip.placeCount,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      pickerMode
                          ? Icon(
                              Icons.check_circle_outline_rounded,
                              color: colors.iconMuted,
                            )
                          : DirectionalChevronIcon(
                              rounded: true,
                              color: colors.iconMuted,
                            ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatDateRange(BuildContext context, TripSummary trip) {
    final l10n = context.l10n;
    final start = trip.startDate;
    final end = trip.endDate;
    if (start == null && end == null) {
      return l10n.tripNoMemories;
    }
    if (start != null && end != null) {
      final startText = LocaleFormatters.shortDate(context, start);
      final endText = LocaleFormatters.shortDate(context, end);
      return startText == endText ? startText : '$startText - $endText';
    }
    return LocaleFormatters.shortDate(context, start ?? end!);
  }
}

class _TripCover extends StatelessWidget {
  final String tripId;
  final bool visual;
  final String? path;

  const _TripCover({required this.tripId, this.path, this.visual = false});

  @override
  Widget build(BuildContext context) {
    final cover = ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: visual ? double.infinity : 84,
        height: visual ? 176 : 84,
        child: path != null && path!.isNotEmpty
            ? Image.file(
                File(path!),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _placeholder(context),
              )
            : _placeholder(context),
      ),
    );
    if (path == null || path!.isEmpty || AppMotion.reduceMotionOf(context)) {
      return cover;
    }
    return Hero(
      tag: 'trip_cover_$tripId',
      transitionOnUserGestures: true,
      createRectTween: (begin, end) =>
          MaterialRectArcTween(begin: begin, end: end),
      child: cover,
    );
  }

  Widget _placeholder(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Container(
      color: colors.surfaceSoft,
      child: Icon(Icons.luggage_rounded, color: colors.iconMuted, size: 28),
    );
  }
}

class _TripMetaPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _TripMetaPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.borderPill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: colors.iconMuted),
          const SizedBox(width: AppSpacing.xxs),
          Flexible(
            child: Text(
              label,
              style: AppTypography.caption(
                colors.textSecondary,
              ).copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _TripsEmptyState extends StatelessWidget {
  final bool hasQuery;
  final Future<void> Function() onCreate;

  const _TripsEmptyState({
    super.key,
    required this.hasQuery,
    required this.onCreate,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppStateView(
      kind: hasQuery ? AppStateKind.filteredEmpty : AppStateKind.empty,
      icon: Icons.luggage_rounded,
      title: hasQuery ? l10n.tripsSearchEmptyTitle : l10n.tripsEmptyTitle,
      message: hasQuery
          ? l10n.tripsSearchEmptySubtitle
          : l10n.tripsEmptySubtitle,
      primaryActionLabel: hasQuery ? null : l10n.tripNew,
      onPrimaryAction: hasQuery ? null : onCreate,
    );
  }
}
