import 'network_host_probe_contract.dart';
import 'network_host_probe_stub.dart'
    if (dart.library.io) 'network_host_probe_io.dart'
    as implementation;

export 'network_host_probe_contract.dart';

HostReachabilityProbe createHostReachabilityProbe() =>
    implementation.createHostReachabilityProbe();
