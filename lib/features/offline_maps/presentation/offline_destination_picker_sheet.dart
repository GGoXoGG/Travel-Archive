import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design/app_design.dart';
import '../../../app/providers/content_providers.dart';
import '../../../app/providers/geographic_providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/country_flag.dart';
import '../../../l10n/app_localizations.dart';

/// Offline destination selection is fully local in VNext. The picker reads
/// immutable
/// countries/destinations from geo_core + locale packs and returns the stable
/// destination DTO directly; it never materializes one into AppDatabase.
class OfflineDestinationPickerSheet extends ConsumerStatefulWidget {
  const OfflineDestinationPickerSheet({super.key});

  @override
  ConsumerState<OfflineDestinationPickerSheet> createState() =>
      _OfflineDestinationPickerSheetState();
}

class _OfflineDestinationPickerSheetState
    extends ConsumerState<OfflineDestinationPickerSheet> {
  final TextEditingController _queryController = TextEditingController();
  Timer? _debounce;
  int _requestSerial = 0;
  bool _loading = true;
  String? _error;
  Country? _browsingCountry;
  List<Country> _countries = const <Country>[];
  List<TravelDestination> _destinations = const <TravelDestination>[];

  @override
  void initState() {
    super.initState();
    unawaited(_loadCountries());
  }

  @override
  void dispose() {
    _requestSerial++;
    _debounce?.cancel();
    _queryController.dispose();
    super.dispose();
  }

  int _nextRequest() => ++_requestSerial;
  bool _current(int serial) => mounted && serial == _requestSerial;

  Future<void> _loadCountries() async {
    final serial = _nextRequest();
    setState(() {
      _loading = true;
      _error = null;
      _browsingCountry = null;
    });
    try {
      final repository = await ref.read(geoEntityRepositoryProvider.future);
      final countries = await repository.countries()
        ..sort((a, b) => a.name.compareTo(b.name));
      if (!_current(serial)) return;
      setState(() {
        _loading = false;
        _countries = countries;
        _destinations = const <TravelDestination>[];
      });
    } catch (_) {
      if (!_current(serial)) return;
      setState(() {
        _loading = false;
        _error = context.l10n.commonSomethingWentWrong;
      });
    }
  }

  void _onQueryChanged(String value) {
    final serial = _nextRequest();
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 220), () {
      if (!_current(serial)) return;
      final query = value.trim();
      if (query.isEmpty) {
        unawaited(_loadCountries());
      } else {
        unawaited(_search(query));
      }
    });
  }

  Future<void> _search(String query) async {
    final serial = _nextRequest();
    setState(() {
      _loading = true;
      _error = null;
      _browsingCountry = null;
    });
    try {
      final repository = await ref.read(geoEntityRepositoryProvider.future);
      final hits = await repository.immutableSearch(query, limit: 100);
      final projection = await repository.projectSearchHits(hits);
      final countries = projection.countries.values.toList(growable: false);
      final destinations = projection.destinations.values.toList(
        growable: false,
      )..sort(_compareDestinations);
      if (!_current(serial) || _queryController.text.trim() != query) return;
      setState(() {
        _loading = false;
        _countries = countries;
        _destinations = destinations.take(80).toList(growable: false);
      });
    } catch (_) {
      if (!_current(serial)) return;
      setState(() {
        _loading = false;
        _error = context.l10n.commonSomethingWentWrong;
      });
    }
  }

  Future<void> _browseCountry(Country country) async {
    final serial = _nextRequest();
    setState(() {
      _loading = true;
      _error = null;
      _browsingCountry = country;
      _countries = const <Country>[];
    });
    try {
      final repository = await ref.read(geoEntityRepositoryProvider.future);
      final destinations = await repository.destinations(country.id)
        ..sort(_compareDestinations);
      if (!_current(serial) || _browsingCountry?.id != country.id) return;
      setState(() {
        _loading = false;
        _destinations = destinations.take(160).toList(growable: false);
      });
    } catch (_) {
      if (!_current(serial)) return;
      setState(() {
        _loading = false;
        _error = context.l10n.commonSomethingWentWrong;
      });
    }
  }

  int _compareDestinations(TravelDestination left, TravelDestination right) {
    final population = right.population.compareTo(left.population);
    return population == 0 ? left.name.compareTo(right.name) : population;
  }

  void _goBack() {
    _queryController.clear();
    unawaited(_loadCountries());
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);
    final localized = ref.read(localizedContentServiceProvider);
    final isEmpty = _countries.isEmpty && _destinations.isEmpty;
    return SafeArea(
      top: false,
      child: DraggableScrollableSheet(
        initialChildSize: 0.82,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xs,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Column(
                children: <Widget>[
                  Text(
                    l10n.offlineMapChooseDestinationTitle,
                    style: AppTypography.sectionTitle(colors.textPrimary),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    l10n.offlineMapChooseDestinationSubtitle,
                    textAlign: TextAlign.center,
                    style: AppTypography.bodySmall(colors.textSecondary),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: TextField(
                controller: _queryController,
                onChanged: _onQueryChanged,
                decoration: InputDecoration(
                  hintText: l10n.offlineMapSearchDestinationHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _queryController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: MaterialLocalizations.of(
                            context,
                          ).deleteButtonTooltip,
                          onPressed: _goBack,
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  0,
                ),
                child: Text(
                  _error!,
                  style: AppTypography.bodySmall(colors.error),
                ),
              ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.md,
                        AppSpacing.lg,
                        AppSpacing.xl,
                      ),
                      children: <Widget>[
                        if (_browsingCountry != null) ...<Widget>[
                          _PickerTile(
                            icon: Icons.arrow_back_rounded,
                            title: localized.countryDisplayName(
                              _browsingCountry!,
                              locale,
                            ),
                            subtitle: l10n.importManualPickerCountries,
                            onTap: _goBack,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                        if (_destinations.isNotEmpty) ...<Widget>[
                          _PickerSection(l10n.importManualPickerDestinations),
                          const SizedBox(height: AppSpacing.xs),
                          ..._destinations.map((destination) {
                            final countryName = localized
                                .countryDisplayNameByCode(
                                  destination.countryId,
                                  locale,
                                  fallbackName: '',
                                )
                                .trim();
                            return _PickerTile(
                              icon: Icons.travel_explore_rounded,
                              title: destination.name,
                              subtitle: countryName.isEmpty
                                  ? null
                                  : countryName,
                              onTap: () =>
                                  Navigator.of(context).pop(destination),
                            );
                          }),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        if (_countries.isNotEmpty) ...<Widget>[
                          _PickerSection(l10n.importManualPickerCountries),
                          const SizedBox(height: AppSpacing.xs),
                          ..._countries.map(
                            (country) => _PickerTile(
                              icon: Icons.flag_outlined,
                              leadingText: CountryFlag.emoji(country.id),
                              title: localized.countryDisplayName(
                                country,
                                locale,
                              ),
                              subtitle: null,
                              onTap: () => unawaited(_browseCountry(country)),
                            ),
                          ),
                        ],
                        if (isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.xxl),
                            child: Center(
                              child: Text(
                                l10n.offlineMapNoDestinationsFound,
                                style: AppTypography.body(colors.textSecondary),
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickerSection extends StatelessWidget {
  const _PickerSection(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: AppTypography.cardTitle(AppColorTokens.of(context).textPrimary),
  );
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.leadingText,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final String? leadingText;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Semantics(
      button: true,
      label: subtitle == null ? title : '$title, $subtitle',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
        child: Material(
          color: colors.surfaceSoft,
          borderRadius: AppRadius.borderMd,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.borderMd,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  children: <Widget>[
                    SizedBox(
                      width: 28,
                      child: leadingText == null
                          ? Icon(icon, color: colors.iconPrimary)
                          : Text(
                              leadingText!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 20),
                            ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            title,
                            style: AppTypography.body(colors.textPrimary),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              subtitle!,
                              style: AppTypography.bodySmall(
                                colors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: colors.iconMuted),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
