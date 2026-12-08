import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_design.dart';
import '../../../app/navigation/app_route_contract.dart';
import '../../../app/providers/travel_book_providers.dart';
import '../../../core/database/daos/trip_dao.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../application/travel_book_source_service.dart';
import '../domain/travel_book_source_spec.dart';
import 'travel_book_creation_progress.dart';

/// Selects the real memories that will become a Travel Book.
///
/// Every option produces a durable [TravelBookSourceSpec]. Date, place and
/// explicit-memory sources never create a synthetic Trip row.
class TravelBookSourcePickerScreen extends ConsumerStatefulWidget {
  const TravelBookSourcePickerScreen({super.key});

  @override
  ConsumerState<TravelBookSourcePickerScreen> createState() =>
      _TravelBookSourcePickerScreenState();
}

class _TravelBookSourcePickerScreenState
    extends ConsumerState<TravelBookSourcePickerScreen> {
  bool _busy = false;
  bool _elementActive = true;

  bool get _canUseContext => mounted && _elementActive;

  @override
  void activate() {
    super.activate();
    _elementActive = true;
  }

  @override
  void deactivate() {
    _elementActive = false;
    super.deactivate();
  }

  @override
  void dispose() {
    _elementActive = false;
    super.dispose();
  }

  Future<T?> _run<T>(Future<T> Function() action) async {
    if (_busy) return null;
    setState(() => _busy = true);
    try {
      return await action();
    } catch (_) {
      if (mounted && _elementActive) {
        AppFeedback.showStatus(
          context,
          kind: AppFeedbackKind.error,
          title: context.l10n.commonSomethingWentWrong,
          detail: context.l10n.commonTryAgainLater,
        );
      }
      return null;
    } finally {
      if (_canUseContext) setState(() => _busy = false);
    }
  }

  void _continueWith(TravelBookSourceSpec spec) {
    if (!_canUseContext) return;
    context.push('/travel-book/new/configure', extra: spec.normalized());
  }

  Future<void> _chooseTrip() async {
    final selected = await _run(() async {
      final trips = await ref
          .read(travelBookSourceServiceProvider)
          .loadTripChoices();
      if (!mounted) return null;
      if (!_elementActive) return null;
      if (trips.isEmpty) {
        AppFeedback.showStatus(
          context,
          kind: AppFeedbackKind.neutral,
          title: context.l10n.travelBookSourceNoTripsTitle,
          detail: context.l10n.travelBookSourceNoTripsMessage,
        );
        return null;
      }
      return showAppModalBottomSheet<TripSummary>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        builder: (context) => _TripSourceSheet(trips: trips),
      );
    });
    if (!mounted) return;
    if (!_elementActive || selected == null) return;
    _continueWith(
      TravelBookSourceSpec.trip(tripId: selected.id, title: selected.title),
    );
  }

  Future<void> _chooseDateRange() async {
    final bounds = await _run(
      () => ref.read(travelBookSourceServiceProvider).loadDateBounds(),
    );
    if (!mounted) return;
    if (!_elementActive) return;
    if (bounds == null) {
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.neutral,
        title: context.l10n.travelBookSourceNoMemoriesTitle,
        detail: context.l10n.travelBookSourceNoMemoriesMessage,
      );
      return;
    }
    final first = DateTime(
      bounds.first.year,
      bounds.first.month,
      bounds.first.day,
    );
    final last = DateTime(bounds.last.year, bounds.last.month, bounds.last.day);
    final range = await showDateRangePicker(
      context: context,
      firstDate: first,
      lastDate: last,
      initialDateRange: DateTimeRange(start: first, end: last),
      helpText: context.l10n.travelBookSourceDateRangeTitle,
      saveText: context.l10n.commonContinue,
    );
    if (!mounted) return;
    if (!_elementActive || range == null) return;
    final material = MaterialLocalizations.of(context);
    final title = context.l10n.travelBookSourceDateRangeName(
      material.formatMediumDate(range.start),
      material.formatMediumDate(range.end),
    );
    _continueWith(
      TravelBookSourceSpec.dateRange(
        startDate: DateTime(
          range.start.year,
          range.start.month,
          range.start.day,
        ),
        endDate: DateTime(
          range.end.year,
          range.end.month,
          range.end.day,
          23,
          59,
          59,
          999,
        ),
        title: title,
      ),
    );
  }

  Future<void> _choosePlace() async {
    final selected = await _run(() async {
      final options = await ref
          .read(travelBookSourceServiceProvider)
          .loadPlaceSourceOptions(
            localeTag: Localizations.localeOf(context).toLanguageTag(),
          );
      if (!mounted) return null;
      if (!_elementActive) return null;
      if (options.isEmpty) {
        AppFeedback.showStatus(
          context,
          kind: AppFeedbackKind.neutral,
          title: context.l10n.travelBookSourceNoDestinationsTitle,
          detail: context.l10n.travelBookSourceNoDestinationsMessage,
        );
        return null;
      }
      return showAppModalBottomSheet<TravelBookPlaceSourceOption>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        builder: (context) => _PlaceSourceSheet(options: options),
      );
    });
    if (!mounted) return;
    if (!_elementActive || selected == null) return;
    _continueWith(selected.toSourceSpec());
  }

  Future<void> _chooseMemories() async {
    final memories = await _run(() async {
      final memories = await ref
          .read(travelBookSourceServiceProvider)
          .loadAllMemories(
            localeTag: Localizations.localeOf(context).toLanguageTag(),
          );
      if (!mounted) return null;
      if (!_elementActive) return null;
      if (memories.isEmpty) {
        AppFeedback.showStatus(
          context,
          kind: AppFeedbackKind.neutral,
          title: context.l10n.travelBookSourceNoMemoriesTitle,
          detail: context.l10n.travelBookSourceNoMemoriesMessage,
        );
        return null;
      }
      return memories;
    });
    if (!mounted) return;
    if (!_elementActive || memories == null || memories.isEmpty) return;
    _continueWith(
      TravelBookSourceSpec.selectedMemories(
        memoryIds: memories.map((memory) => memory.id).toSet(),
        // Empty title means the wizard owns the live selection-count title.
        title: '',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: colors.appBackground,
      body: AppContentFrame(
        role: AppContentRole.form,
        child: Stack(
          children: [
            SafeArea(
              child: Column(
                children: [
                  _SourcePickerHeader(title: l10n.travelBookSourcePickerTitle),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.sm,
                        AppSpacing.lg,
                        AppSpacing.xxl,
                      ),
                      children: [
                        const TravelBookCreationProgress(currentIndex: 0),
                        const SizedBox(height: AppSpacing.xl),
                        Semantics(
                          header: true,
                          child: Text(
                            l10n.travelBookSourcePickerHeadline,
                            style: AppTypography.editorialPageTitle(
                              colors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          l10n.travelBookSourcePickerSubtitle,
                          style: AppTypography.body(colors.textSecondary),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        _SourceOptionCard(
                          icon: Icons.collections_bookmark_rounded,
                          title: l10n.travelBookSourceMemoriesTitle,
                          subtitle: l10n.travelBookSourceMemoriesSubtitle,
                          onTap: _busy ? null : _chooseMemories,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _SourceOptionCard(
                          icon: Icons.route_rounded,
                          title: l10n.travelBookSourceTripTitle,
                          subtitle: l10n.travelBookSourceTripSubtitle,
                          onTap: _busy ? null : _chooseTrip,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _SourceOptionCard(
                          icon: Icons.date_range_rounded,
                          title: l10n.travelBookSourceDateRangeTitle,
                          subtitle: l10n.travelBookSourceDateRangeSubtitle,
                          onTap: _busy ? null : _chooseDateRange,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _SourceOptionCard(
                          icon: Icons.public_rounded,
                          title: l10n.travelBookSourceDestinationTitle,
                          subtitle: l10n.travelBookSourceDestinationSubtitle,
                          onTap: _busy ? null : _choosePlace,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_busy)
              Positioned.fill(
                child: AbsorbPointer(
                  child: ColoredBox(
                    color: colors.appBackground.withValues(alpha: 0.42),
                    child: const Center(child: CircularProgressIndicator()),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SourceOptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _SourceOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: '$title. $subtitle',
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
                boxShadow: AppShadows.softCard,
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: colors.primaryActionDark.withValues(alpha: 0.12),
                      borderRadius: AppRadius.borderMd,
                    ),
                    child: Icon(icon, color: colors.primaryActionDark),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppTypography.cardTitle(colors.textPrimary),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          subtitle,
                          style: AppTypography.bodySmall(colors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward_rounded, color: colors.iconMuted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SourcePickerHeader extends StatelessWidget {
  final String title;

  const _SourcePickerHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, AppSpacing.lg, 8),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.all(4),
            child: AppRouteLeadingButton(fallbackLocation: '/travel-books'),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.sectionTitle(colors.textPrimary),
            ),
          ),
          Icon(Icons.auto_stories_rounded, color: colors.accentWarm),
        ],
      ),
    );
  }
}

class _TripSourceSheet extends StatelessWidget {
  final List<TripSummary> trips;

  const _TripSourceSheet({required this.trips});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    return FractionallySizedBox(
      heightFactor: 0.78,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Text(
              l10n.travelBookSourceChooseTrip,
              style: AppTypography.sectionTitle(colors.textPrimary),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.xl,
              ),
              itemCount: trips.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
              itemBuilder: (context, index) {
                final trip = trips[index];
                return ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.borderMd,
                  ),
                  tileColor: colors.surfaceSoft,
                  leading: const Icon(Icons.route_rounded),
                  title: Text(trip.title),
                  subtitle: Text(
                    l10n.travelBookSourceTripCounts(
                      trip.memoryCount,
                      trip.photoCount,
                    ),
                  ),
                  trailing: const Icon(Icons.arrow_forward_rounded),
                  onTap: () => Navigator.pop(context, trip),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaceSourceSheet extends StatefulWidget {
  final List<TravelBookPlaceSourceOption> options;

  const _PlaceSourceSheet({required this.options});

  @override
  State<_PlaceSourceSheet> createState() => _PlaceSourceSheetState();
}

class _PlaceSourceSheetState extends State<_PlaceSourceSheet> {
  final TextEditingController _queryController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    final query = _query.trim().toLowerCase();
    final visible = query.isEmpty
        ? widget.options
        : widget.options
              .where((option) => option.title.toLowerCase().contains(query))
              .toList(growable: false);
    return FractionallySizedBox(
      heightFactor: 0.88,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Text(
              l10n.travelBookSourceChooseDestination,
              style: AppTypography.sectionTitle(colors.textPrimary),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: TextField(
              controller: _queryController,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: l10n.commonSearch,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _queryController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: visible.isEmpty
                ? AppStateView(
                    kind: AppStateKind.empty,
                    title: l10n.commonNoResults,
                    message: l10n.travelBookSourceNoDestinationsMessage,
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      0,
                      AppSpacing.md,
                      AppSpacing.xl,
                    ),
                    itemCount: visible.length,
                    itemBuilder: (context, index) {
                      final option = visible[index];
                      return ListTile(
                        leading: Icon(
                          option.isCountry
                              ? Icons.public_rounded
                              : Icons.travel_explore_rounded,
                        ),
                        title: Text(option.title),
                        subtitle: Text(
                          l10n.travelBookSourceMemoryCount(option.memoryCount),
                        ),
                        trailing: const Icon(Icons.arrow_forward_rounded),
                        onTap: () => Navigator.pop(context, option),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
