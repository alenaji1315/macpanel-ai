import 'wifi_discovery_stub.dart'
    if (dart.library.io) 'wifi_discovery_io.dart' as impl;

/// A MacPanel AI agent discovered on the local Wi-Fi network.
class DiscoveredMac {
  const DiscoveredMac({
    required this.name,
    required this.host,
    required this.port,
    this.agentVersion = '',
    this.useTls = false,
  });

  final String name;
  final String host;
  final int port;
  final String agentVersion;
  final bool useTls;

  String get subtitle => '$host:$port';
}

/// Scans the current Wi-Fi /24 subnet for running MacPanel AI agents.
Future<List<DiscoveredMac>> discoverWifiMacs({
  int port = 8765,
  void Function(DiscoveredMac found)? onFound,
}) {
  return impl.discoverWifiMacsImpl(port: port, onFound: onFound);
}
