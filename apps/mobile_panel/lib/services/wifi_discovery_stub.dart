import 'wifi_discovery_service.dart';

/// Web fallback stub (browsers cannot scan raw LAN sockets).
Future<List<DiscoveredMac>> discoverWifiMacsImpl({
  int port = 8765,
  void Function(DiscoveredMac found)? onFound,
}) async {
  return const [];
}
