import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers/location_providers.dart';
import '../../l10n/app_localizations.dart';
import 'app_state_widgets.dart';

/// Connectivity banner that shows when device is offline.
/// Displayed at the top of screens that depend on network data.
class ConnectivityBanner extends ConsumerWidget {
  const ConnectivityBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final connectivity = ref.watch(connectivityStatusProvider);
    final isOffline = connectivity.maybeWhen(
      data: (value) => value,
      orElse: () => false,
    );
    if (!isOffline) return const SizedBox.shrink();

    return AppStateBanner(
      kind: AppStateKind.offline,
      message: l10n.connectivityOfflineBanner,
      actionLabel: l10n.commonRetry,
      onAction: () => ref.read(connectivityServiceProvider).refresh(),
    );
  }
}
