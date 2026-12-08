import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../app/router.dart' show AppTransitionPage, AppRouteMotion;

import '../../../l10n/app_localizations.dart';
import '../application/app_release_info.dart';
import '../application/development_license_packages.g.dart';

/// Preserve full notices and shared copyrights, removing only labels proven
/// exclusive to development. Unknown/native/engine labels are never discarded.
Map<String, List<LicenseEntry>> groupRuntimeLicenses(
  Iterable<LicenseEntry> entries,
) {
  final result = <String, List<LicenseEntry>>{};
  for (final entry in entries) {
    for (final package in entry.packages) {
      if (!developmentOnlyLicensePackages.contains(package)) {
        result.putIfAbsent(package, () => []).add(entry);
      }
    }
    // A notice without a package label must still be available.
    if (entry.packages.isEmpty) {
      result.putIfAbsent(AppReleaseInfo.appName, () => []).add(entry);
    }
  }
  return result;
}

class AppLicensesScreen extends StatefulWidget {
  const AppLicensesScreen({super.key});

  @override
  State<AppLicensesScreen> createState() => _AppLicensesScreenState();
}

class _AppLicensesScreenState extends State<AppLicensesScreen> {
  late final _licenses = LicenseRegistry.licenses.toList().then(
    groupRuntimeLicenses,
  );

  @override
  Widget build(BuildContext context) {
    final material = MaterialLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(material.licensesPageTitle)),
      body: FutureBuilder<Map<String, List<LicenseEntry>>>(
        future: _licenses,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            // Keep Flutter's unfiltered viewer available if grouping fails.
            return Center(
              child: TextButton(
                onPressed: () => showLicensePage(context: context),
                child: Text(material.viewLicensesButtonLabel),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final licenses = snapshot.data!;
          final names = licenses.keys.toList()
            ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
          return ListView.builder(
            itemCount: names.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Image.asset(
                        'assets/brand/memory_map_final_logo.png',
                        width: 72,
                        height: 72,
                      ),
                      const SizedBox(height: 16),
                      Text(AppReleaseInfo.versionLabel),
                      const SizedBox(height: 24),
                      Text(context.l10n.aboutPoweredByFlutter),
                    ],
                  ),
                );
              }
              final name = names[index - 1];
              final entries = licenses[name]!;
              return ListTile(
                title: Text(name),
                subtitle: Text(
                  material.licensesPackageDetailText(entries.length),
                ),
                onTap: () => Navigator.of(context).push(
                  AppTransitionPage<void>(
                    motion: AppRouteMotion.standard,
                    child: Scaffold(
                      appBar: AppBar(title: Text(name)),
                      body: SelectionArea(
                        child: ListView(
                          padding: const EdgeInsets.all(24),
                          children: [
                            for (final entry in entries) ...[
                              for (final paragraph in entry.paragraphs)
                                Padding(
                                  padding: EdgeInsetsDirectional.only(
                                    start: paragraph.indent < 0
                                        ? 0
                                        : paragraph.indent * 16.0,
                                    bottom: 12,
                                  ),
                                  child: Text(
                                    paragraph.text,
                                    textAlign:
                                        paragraph.indent ==
                                            LicenseParagraph.centeredIndent
                                        ? TextAlign.center
                                        : TextAlign.start,
                                  ),
                                ),
                              const Divider(height: 40),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ).createRoute(context),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
