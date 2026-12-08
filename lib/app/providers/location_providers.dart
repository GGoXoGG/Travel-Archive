import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/connectivity_service.dart';
import '../../core/services/location_service.dart';
import '../../core/services/location_subscription_owner.dart';
import '../../core/services/provider_health_repository.dart';

final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

final providerHealthRepositoryProvider = Provider<ProviderHealthRepository>((
  ref,
) {
  final repository = ProviderHealthRepository();
  ref.onDispose(() => unawaited(repository.dispose()));
  return repository;
});

final locationSubscriptionOwnerProvider = Provider<LocationSubscriptionOwner>((
  ref,
) {
  final owner = LocationSubscriptionOwner(ref.watch(locationServiceProvider));
  ref.onDispose(() => unawaited(owner.dispose()));
  return owner;
});

final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  final service = ConnectivityService(
    providerHealth: ref.watch(providerHealthRepositoryProvider),
  );
  ref.onDispose(() => unawaited(service.dispose()));
  return service;
});

final connectivityStatusProvider = StreamProvider<bool>((ref) {
  return ref.watch(connectivityServiceProvider).watchOfflineStatus();
});
