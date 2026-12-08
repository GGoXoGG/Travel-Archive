import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_design.dart';
import '../../../app/navigation/app_route_contract.dart';
import '../../../app/providers/notification_providers.dart';
import '../../../app/providers/offline_map_providers.dart';
import '../../../app/providers/settings_providers.dart';
import '../../../app/providers/trash_providers.dart';
import '../../../core/services/app_settings_service.dart';
import '../../../core/services/app_theme_mode.dart';
import '../../../core/widgets/app_adaptive_modal.dart';
import '../../../core/widgets/app_screen_header.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../l10n/app_localizations.dart';

/// In-app preferences are deliberately short and stable. Task-specific
/// controls live where the task happens; this screen owns only preferences
/// people may reasonably change between visits.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);
    final localePreference = ref.watch(appLocalePreferenceProvider);
    final themeMode = ref.watch(appThemeModeProvider);
    final reminders = ref.watch(onThisDayReminderSettingsProvider);
    final reminderEffective = ref.watch(
      onThisDayReminderEffectiveStateProvider,
    );
    final offlineDestinations = ref.watch(offlineDestinationsProvider);
    final trashItems = ref.watch(trashItemsProvider);

    return Scaffold(
      backgroundColor: colors.appBackground,
      body: AppContentFrame(
        role: AppContentRole.settings,
        child: SafeArea(
          child: Column(
            children: [
              AppScreenHeader(
                contentRole: AppContentRole.settings,
                family: AppScreenHeaderFamily.child,
                title: l10n.settingsTitle,
                leading: const AppRouteLeadingButton(),
              ),
              Expanded(
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageHorizontal,
                    0,
                    AppSpacing.pageHorizontal,
                    AppSpacing.xxxl,
                  ),
                  children: [
                    _SettingsGroup(
                      children: [
                        _SettingsNavigationRow(
                          icon: Icons.palette_outlined,
                          title: l10n.appearanceTitle,
                          value: _themeLabel(l10n, themeMode),
                          onTap: () =>
                              _showThemePicker(context, ref, themeMode),
                        ),
                        SwitchListTile.adaptive(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xxs,
                          ),
                          secondary: _RowIcon(
                            icon: Icons.notifications_none_rounded,
                          ),
                          title: Text(
                            l10n.onThisDayRemindersTitle,
                            style: AppTypography.body(colors.textPrimary),
                          ),
                          subtitle: Text(
                            reminders.enabled &&
                                    reminderEffective ==
                                        OnThisDayReminderEffectiveState.active
                                ? l10n.onThisDayRemindersActive
                                : !reminders.enabled &&
                                      reminderEffective ==
                                          OnThisDayReminderEffectiveState
                                              .inactive
                                ? l10n.onThisDayRemindersOff
                                : l10n.commonTryAgainLater,
                            style: AppTypography.bodySmall(
                              colors.textSecondary,
                            ),
                          ),
                          value: reminders.enabled,
                          onChanged: (enabled) => unawaited(
                            _updateReminderSetting(
                              context,
                              ref,
                              reminders.copyWith(enabled: enabled),
                            ),
                          ),
                        ),
                        _SettingsNavigationRow(
                          icon: Icons.language_rounded,
                          title: l10n.settingsLanguageTitle,
                          value: _localeLabel(l10n, localePreference),
                          onTap: () => _showLanguagePicker(
                            context,
                            ref,
                            localePreference,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _SettingsGroup(
                      children: [
                        _SettingsNavigationRow(
                          icon: Icons.download_for_offline_outlined,
                          title: l10n.offlineMapDownloadsTitle,
                          value: offlineDestinations.when(
                            loading: () => '…',
                            error: (_, _) => '',
                            data: (destinations) => destinations.isEmpty
                                ? '—'
                                : l10n.offlineMapDownloadsCount(
                                    destinations.length,
                                  ),
                          ),
                          onTap: () => context.push('/offline-maps'),
                        ),
                        _SettingsNavigationRow(
                          icon: Icons.backup_outlined,
                          title: l10n.settingsBackup,
                          onTap: () => context.push('/backup'),
                        ),
                        _SettingsNavigationRow(
                          icon: Icons.delete_outline_rounded,
                          title: l10n.trashTitle,
                          value: trashItems.when(
                            loading: () => '…',
                            error: (_, _) => '',
                            data: (items) =>
                                items.isEmpty ? '—' : '${items.length}',
                          ),
                          onTap: () => context.push('/trash'),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _SettingsGroup(
                      children: [
                        _SettingsNavigationRow(
                          icon: Icons.info_outline_rounded,
                          title: l10n.aboutTitle,
                          onTap: () => context.push('/about'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _themeLabel(AppLocalizations l10n, AppThemeMode mode) {
    return switch (mode) {
      AppThemeMode.system => l10n.themeSystemDefault,
      AppThemeMode.light => l10n.themeLight,
      AppThemeMode.dark => l10n.themeDark,
    };
  }

  static String _localeLabel(
    AppLocalizations l10n,
    AppLocalePreference preference,
  ) {
    return preference == AppLocalePreference.system
        ? l10n.settingsLanguageSystem
        : preference.autonym;
  }

  Future<void> _showThemePicker(
    BuildContext context,
    WidgetRef ref,
    AppThemeMode selected,
  ) {
    final l10n = context.l10n;
    return showAppAdaptiveModal<void>(
      context: context,
      task: AppAdaptiveModalTask.appearanceChoice,
      builder: (sheetContext) => _SingleChoiceSheet<AppThemeMode>(
        title: l10n.appearanceTitle,
        selected: selected,
        items: AppThemeMode.values
            .map(
              (value) =>
                  _ChoiceItem(value: value, label: _themeLabel(l10n, value)),
            )
            .toList(growable: false),
        onSelected: (value) async {
          final navigator = Navigator.of(sheetContext);
          final sheetRoute = ModalRoute.of(sheetContext);
          await ref.read(appThemeModeProvider.notifier).update(value);
          if (navigator.mounted && sheetRoute?.isCurrent == true) {
            navigator.pop();
          }
        },
      ),
    );
  }

  Future<void> _showLanguagePicker(
    BuildContext context,
    WidgetRef ref,
    AppLocalePreference selected,
  ) {
    final l10n = context.l10n;
    return showAppAdaptiveModal<void>(
      context: context,
      task: AppAdaptiveModalTask.languageChoice,
      builder: (sheetContext) => _SingleChoiceSheet<AppLocalePreference>(
        title: l10n.settingsLanguageTitle,
        selected: selected,
        items: AppLocalePreference.values
            .map(
              (value) =>
                  _ChoiceItem(value: value, label: _localeLabel(l10n, value)),
            )
            .toList(growable: false),
        onSelected: (value) async {
          final navigator = Navigator.of(sheetContext);
          final sheetRoute = ModalRoute.of(sheetContext);
          await ref.read(appLocalePreferenceProvider.notifier).update(value);
          if (navigator.mounted && sheetRoute?.isCurrent == true) {
            navigator.pop();
          }
        },
      ),
    );
  }

  Future<void> _updateReminderSetting(
    BuildContext context,
    WidgetRef ref,
    OnThisDayReminderSettings next,
  ) async {
    // Resolve every inherited dependency before the first await. The Settings
    // route may be deactivated while Android permission/native reconciliation
    // is in flight even though `context.mounted` still reports true.
    final locale = Localizations.localeOf(context);
    final route = ModalRoute.of(context);
    final permissionDeniedTitle = context.l10n.notificationPermissionDenied;
    final retryTitle = context.l10n.commonTryAgainLater;
    try {
      var permissionDenied = false;
      if (next.enabled) {
        final granted = await ref
            .read(localNotificationServiceProvider)
            .requestPermission();
        permissionDenied = !granted;
      }
      await ref.read(onThisDayReminderSettingsProvider.notifier).update(next);
      final result = await ref
          .read(onThisDayNotificationCoordinatorProvider)
          .reconcile(locale: locale);
      ref
          .read(onThisDayReminderEffectiveStateProvider.notifier)
          .synchronize(result.effectiveState);
      if (!context.mounted) return;
      if (permissionDenied && route?.isCurrent == true) {
        AppFeedback.showStatus(
          context,
          kind: AppFeedbackKind.blocked,
          title: permissionDeniedTitle,
        );
      }
    } catch (_) {
      if (!context.mounted) return;
      if (route?.isCurrent == true) {
        AppFeedback.showStatus(
          context,
          kind: AppFeedbackKind.error,
          title: retryTitle,
        );
      }
    }
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Material(
          color: colors.surfaceRaised,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.borderLg,
            side: BorderSide(color: colors.outlineSoft),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: List<Widget>.generate(children.length, (index) {
              return Column(
                children: [
                  children[index],
                  if (index < children.length - 1)
                    Divider(height: 1, color: colors.dividerSoft),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }
}

class _SettingsNavigationRow extends StatelessWidget {
  const _SettingsNavigationRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.value,
  });

  final IconData icon;
  final String title;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      minTileHeight: 56,
      leading: _RowIcon(icon: icon),
      title: Text(title, style: AppTypography.body(colors.textPrimary)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if ((value ?? '').isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 126),
              child: Text(
                value!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: AppTypography.bodySmall(colors.textSecondary),
              ),
            ),
          const SizedBox(width: AppSpacing.xs),
          DirectionalChevronIcon(color: colors.iconMuted),
        ],
      ),
      onTap: onTap,
    );
  }
}

class _RowIcon extends StatelessWidget {
  const _RowIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.borderMd,
      ),
      child: SizedBox.square(
        dimension: 40,
        child: Icon(icon, color: colors.iconPrimary, size: 21),
      ),
    );
  }
}

class _ChoiceItem<T> {
  const _ChoiceItem({required this.value, required this.label});

  final T value;
  final String label;
}

class _SingleChoiceSheet<T> extends StatelessWidget {
  const _SingleChoiceSheet({
    required this.title,
    required this.selected,
    required this.items,
    required this.onSelected,
  });

  final String title;
  final T selected;
  final List<_ChoiceItem<T>> items;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final choices = RadioGroup<T>(
      groupValue: selected,
      onChanged: (value) {
        if (value != null) onSelected(value);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: items
            .map(
              (item) => RadioListTile<T>(
                value: item.value,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  item.label,
                  style: AppTypography.body(colors.textPrimary),
                ),
              ),
            )
            .toList(growable: false),
      ),
    );
    final contentPadding = const EdgeInsets.fromLTRB(
      AppSpacing.lg,
      AppSpacing.sm,
      AppSpacing.lg,
      AppSpacing.xl,
    );
    return Padding(
      padding: contentPadding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.sectionTitle(colors.textPrimary),
                ),
              ),
              IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Divider(height: 1, color: colors.dividerSoft),
          Flexible(
            child: SingleChildScrollView(
              primary: true,
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: choices,
            ),
          ),
        ],
      ),
    );
  }
}
