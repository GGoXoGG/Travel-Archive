import 'package:flutter/widgets.dart';

import '../../../app/navigation/navigation_transaction_coordinator.dart';
import 'create_memory_action.dart';

typedef CreateMemoryChooser =
    Future<CreateMemoryAction?> Function(BuildContext context);
typedef CreateMemoryRouteStarter =
    void Function(BuildContext context, String location);

/// Owns the chooser -> route handoff for the global create-memory entry point.
///
/// The entire interaction is one transaction: a second tap cannot open another
/// chooser, and the destination cannot be pushed until the chooser route has
/// completed its reverse transition.
class CreateMemoryEntryFlow {
  const CreateMemoryEntryFlow();

  static const Object transactionKey = _CreateMemoryEntryTransactionKey();

  Future<bool> launch({
    required BuildContext context,
    required NavigationTransactionCoordinator transactions,
    required CreateMemoryChooser showChooser,
    required CreateMemoryRouteStarter startRoute,
  }) async {
    final attempt = await transactions.runExclusive<void>(
      key: transactionKey,
      operation: () async {
        final action = await showChooser(context);
        if (!context.mounted || action == null) return;

        final location = switch (action) {
          CreateMemoryAction.photos => '/import',
          CreateMemoryAction.manual ||
          CreateMemoryAction.search => '/create-memory',
          CreateMemoryAction.nearby => '/nearby?createMemory=1',
          CreateMemoryAction.atlas => '/globe?createMemory=1',
        };
        startRoute(context, location);
        await transactions.settleMutation();
      },
    );
    return attempt.executed;
  }
}

class _CreateMemoryEntryTransactionKey {
  const _CreateMemoryEntryTransactionKey();

  @override
  bool operator ==(Object other) => other is _CreateMemoryEntryTransactionKey;

  @override
  int get hashCode => 0x4d4d4352;
}
