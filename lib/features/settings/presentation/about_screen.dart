import 'package:flutter/material.dart';
import '../../../app/router.dart' show AppTransitionPage, AppRouteMotion;
import 'package:url_launcher/url_launcher.dart';

import '../../../app/design/app_design.dart';
import '../../../app/navigation/app_route_contract.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../core/widgets/app_screen_header.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../application/app_release_info.dart';
import 'app_licenses_screen.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Future<void> _openUri(BuildContext context, String raw) async {
    final errorTitle = context.l10n.commonSomethingWentWrong;
    final errorMessage = context.l10n.commonTryAgainLater;
    final uri = Uri.tryParse(raw);
    var opened = false;
    try {
      opened =
          uri != null &&
          await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (!opened && context.mounted) {
      AppFeedback.showStatus(
        context,
        kind: AppFeedbackKind.error,
        title: errorTitle,
        detail: errorMessage,
      );
    }
  }

  Future<void> _openSupport(BuildContext context) async {
    await _openUri(
      context,
      Uri(
        scheme: 'mailto',
        path: AppReleaseInfo.supportEmail,
        queryParameters: <String, String>{
          'subject': 'Travel Archive ${AppReleaseInfo.versionLabel}',
        },
      ).toString(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: colors.appBackground,
      body: SafeArea(
        child: Column(
          children: [
            AppScreenHeader(
              family: AppScreenHeaderFamily.child,
              title: l10n.aboutTitle,
              leading: const AppRouteLeadingButton(
                fallbackLocation: '/settings',
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, viewport) {
                  final horizontalPadding = viewport.maxWidth < 600
                      ? AppSpacing.md
                      : AppSpacing.xl;
                  return ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      AppSpacing.md,
                      horizontalPadding,
                      AppSpacing.xxxl,
                    ),
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: AppContentRole.readable.maxWidth,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const AnimatedSectionReveal(child: _AboutHero()),
                              const SizedBox(height: AppSpacing.xxl),
                              _SectionHeading(
                                label: l10n.aboutTrustSectionTitle,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              _TrustFactsGroup(
                                facts: [
                                  _TrustFactData(
                                    id: 'no-account',
                                    icon: Icons.person_off_outlined,
                                    title: l10n.aboutNoAccountTitle,
                                    body: l10n.aboutNoAccountBody,
                                  ),
                                  _TrustFactData(
                                    id: 'no-tracking',
                                    icon: Icons.visibility_off_outlined,
                                    title: l10n.aboutNoTrackingTitle,
                                    body: l10n.aboutNoTrackingBody,
                                  ),
                                  _TrustFactData(
                                    id: 'offline',
                                    icon: Icons.cloud_off_outlined,
                                    title: l10n.aboutOfflineFirstTitle,
                                    body: l10n.aboutOfflineFirstBody,
                                  ),
                                  _TrustFactData(
                                    id: 'local-storage',
                                    icon: Icons.mobile_friendly_outlined,
                                    title: l10n.aboutDataStorageTitle,
                                    body: l10n.aboutDataStorageBody,
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xxl),
                              _SectionHeading(
                                label: l10n.aboutInformationSectionTitle,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              _AboutActionGroup(
                                children: [
                                  _AboutActionRow(
                                    icon: Icons.language_rounded,
                                    title: l10n.aboutWebsite,
                                    subtitle: 'travelarchive.app',
                                    onTap: () => _openUri(
                                      context,
                                      AppReleaseInfo.websiteUrl,
                                    ),
                                  ),
                                  _AboutActionRow(
                                    icon: Icons.privacy_tip_outlined,
                                    title: l10n.aboutPrivacyPolicy,
                                    onTap: () => _openUri(
                                      context,
                                      AppReleaseInfo.privacyPolicyUrl,
                                    ),
                                  ),
                                  _AboutActionRow(
                                    icon: Icons.mark_email_read_outlined,
                                    title: l10n.aboutPrivacyRequests,
                                    subtitle: AppReleaseInfo.privacyEmail,
                                    onTap: () => _openUri(
                                      context,
                                      Uri(
                                        scheme: 'mailto',
                                        path: AppReleaseInfo.privacyEmail,
                                      ).toString(),
                                    ),
                                  ),
                                  _AboutActionRow(
                                    icon: Icons.code_rounded,
                                    title: l10n.aboutOpenSourceLicenses,
                                    onTap: () => Navigator.of(context).push(
                                      const AppTransitionPage<void>(
                                        motion: AppRouteMotion.standard,
                                        child: AppLicensesScreen(),
                                      ).createRoute(context),
                                    ),
                                  ),
                                  _AboutActionRow(
                                    icon: Icons.support_agent_rounded,
                                    title: l10n.aboutSupport,
                                    subtitle: AppReleaseInfo.supportEmail,
                                    onTap: () => _openSupport(context),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AboutHero extends StatelessWidget {
  const _AboutHero();

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final l10n = context.l10n;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.borderXl,
        border: Border.all(color: colors.outlineSoft),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final logo = ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.xl),
              child: Image.asset(
                'assets/brand/memory_map_final_logo.png',
                width: 88,
                height: 88,
                fit: BoxFit.cover,
              ),
            );
            final copy = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.aboutHeroTitle,
                    style: AppTypography.editorialPageTitle(colors.textPrimary),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.aboutHeroBody,
                  style: AppTypography.body(colors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceRaised,
                    borderRadius: AppRadius.borderPill,
                    border: Border.all(color: colors.outlineSoft),
                  ),
                  child: Text(
                    AppReleaseInfo.version,
                    style: AppTypography.caption(colors.textSecondary),
                  ),
                ),
              ],
            );
            if (constraints.maxWidth < 620) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  logo,
                  const SizedBox(height: AppSpacing.lg),
                  copy,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                logo,
                const SizedBox(width: AppSpacing.xl),
                Expanded(child: copy),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String label;

  const _SectionHeading({required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Semantics(
      header: true,
      child: Text(label, style: AppTypography.sectionTitle(colors.textPrimary)),
    );
  }
}

class _TrustFactData {
  final String id;
  final IconData icon;
  final String title;
  final String body;

  const _TrustFactData({
    required this.id,
    required this.icon,
    required this.title,
    required this.body,
  });
}

class _TrustFactsGroup extends StatelessWidget {
  final List<_TrustFactData> facts;
  const _TrustFactsGroup({required this.facts});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          key: const ValueKey('about-trust-group'),
          decoration: BoxDecoration(
            color: colors.surfaceRaised,
            borderRadius: AppRadius.borderLg,
            border: Border.all(color: colors.outlineSoft),
          ),
          child: Column(
            children: [
              for (var index = 0; index < facts.length; index++) ...[
                Padding(
                  key: ValueKey('about-trust-${facts[index].id}'),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        facts[index].icon,
                        size: 22,
                        color: colors.accentWarm,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              facts[index].title,
                              style: AppTypography.cardTitle(
                                colors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              facts[index].body,
                              style: AppTypography.bodySmall(
                                colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (index < facts.length - 1)
                  Divider(
                    height: 1,
                    indent: 54,
                    endIndent: AppSpacing.md,
                    color: colors.dividerSoft,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _AboutActionGroup extends StatelessWidget {
  final List<_AboutActionRow> children;

  const _AboutActionGroup({required this.children});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Material(
      color: colors.surfaceRaised,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.borderLg,
        side: BorderSide(color: colors.outlineSoft),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var index = 0; index < children.length; index++) ...[
            children[index],
            if (index != children.length - 1)
              Divider(height: 1, indent: 64, color: colors.dividerSoft),
          ],
        ],
      ),
    );
  }
}

class _AboutActionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const _AboutActionRow({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Semantics(
      enabled: true,
      button: true,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xxs,
        ),
        leading: Icon(icon, color: colors.iconPrimary),
        title: Text(
          title,
          style: AppTypography.body(
            colors.textPrimary,
          ).copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: subtitle == null
            ? null
            : Text(subtitle!, style: AppTypography.bodySmall(colors.textMuted)),
        trailing: DirectionalChevronIcon(color: colors.textMuted),
        onTap: onTap,
      ),
    );
  }
}
