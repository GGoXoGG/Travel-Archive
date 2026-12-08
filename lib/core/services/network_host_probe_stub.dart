import 'network_host_probe_contract.dart';

HostReachabilityProbe createHostReachabilityProbe() =>
    (String host, Duration timeout) async => false;
