import 'package:flutter/material.dart';

import '../../../app/design/app_design.dart';
import '../../../app/navigation/app_route_contract.dart';
import '../../../core/widgets/app_screen_header.dart';
import '../../../l10n/app_localizations.dart';
import 'quick_memory_sheet.dart';

/// Place-first create hub. The old `/quick-memory` route redirects here, but
/// the public route and visible terminology are now `/create-memory` / Add
/// memory. Quick vs detailed entry is offered only after a place is selected.
class QuickMemoryHubScreen extends StatelessWidget {
  const QuickMemoryHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColorTokens.of(context);

    return Scaffold(
      backgroundColor: colors.appBackground,
      body: AppContentFrame(
        role: AppContentRole.form,
        child: SafeArea(
          child: Column(
            children: [
              AppScreenHeader(
                family: AppScreenHeaderFamily.create,
                title: l10n.createMemorySheetTitle,
                leading: const AppRouteLeadingButton(
                  close: true,
                  fallbackLocation: '/home',
                ),
              ),
              const Expanded(child: QuickMemorySheet(routeMode: true)),
            ],
          ),
        ),
      ),
    );
  }
}
