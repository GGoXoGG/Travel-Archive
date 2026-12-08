import 'dart:io';

import 'network_host_probe_contract.dart';

HostReachabilityProbe createHostReachabilityProbe() {
  return (String host, Duration timeout) async {
    try {
      final result = await InternetAddress.lookup(host).timeout(timeout);
      return result.isNotEmpty &&
          result.any((entry) => entry.rawAddress.isNotEmpty);
    } catch (_) {
      return false;
    }
  };
}
