import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'wifi_discovery_service.dart';

/// Native dart:io scanner: probes the phone's Wi-Fi /24 subnet for MacPanel agents
/// on [port] and confirms each hit via the WebSocket agent.welcome message.
Future<List<DiscoveredMac>> discoverWifiMacsImpl({
  int port = 8765,
  void Function(DiscoveredMac found)? onFound,
}) async {
  final found = <DiscoveredMac>[];
  final seenHosts = <String>{};

  final prefixes = await _detectLanPrefixes();
  if (prefixes.isEmpty) {
    return found;
  }

  for (final prefix in prefixes) {
    final candidates = <String>[
      for (var i = 1; i <= 254; i++) '$prefix.$i',
    ];

    const batchSize = 36;
    for (var start = 0; start < candidates.length; start += batchSize) {
      final end = (start + batchSize).clamp(0, candidates.length);
      final batch = candidates.sublist(start, end);

      final hits = await Future.wait(
        batch.map((ip) => _probeHost(ip, port)),
      );

      for (final mac in hits) {
        if (mac != null && seenHosts.add(mac.host)) {
          found.add(mac);
          onFound?.call(mac);
        }
      }
    }
  }

  return found;
}

Future<List<String>> _detectLanPrefixes() async {
  final prefixes = <String>{};
  try {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLoopback: false,
    );
    for (final iface in interfaces) {
      for (final addr in iface.addresses) {
        final ip = addr.address;
        if (_isPrivateIpv4(ip)) {
          final parts = ip.split('.');
          if (parts.length == 4) {
            prefixes.add('${parts[0]}.${parts[1]}.${parts[2]}');
          }
        }
      }
    }
  } catch (_) {
    // Ignore permission or platform errors; caller falls back to manual IP.
  }
  return prefixes.toList();
}

bool _isPrivateIpv4(String ip) {
  return ip.startsWith('192.168.') ||
      ip.startsWith('10.') ||
      RegExp(r'^172\.(1[6-9]|2[0-9]|3[0-1])\.').hasMatch(ip);
}

Future<DiscoveredMac?> _probeHost(String ip, int port) async {
  Socket? socket;
  try {
    socket = await Socket.connect(
      ip,
      port,
      timeout: const Duration(milliseconds: 280),
    );
    await socket.close();
    socket = null;
  } catch (_) {
    socket?.destroy();
    return null;
  }

  // Port is open — verify it's actually a MacPanel AI agent via agent.welcome.
  WebSocket? ws;
  try {
    ws = await WebSocket.connect('ws://$ip:$port')
        .timeout(const Duration(milliseconds: 900));
    final first = await ws.first.timeout(const Duration(milliseconds: 900));
    if (first is String) {
      final decoded = jsonDecode(first) as Map<String, dynamic>;
      if (decoded['type'] == 'agent.welcome') {
        final payload =
            (decoded['payload'] as Map<String, dynamic>? ?? const {});
        final macName = (payload['mac_name'] as String?)?.trim();
        final version = (payload['agent_version'] as String?)?.trim() ?? '';
        await ws.close();
        return DiscoveredMac(
          name: (macName != null && macName.isNotEmpty) ? macName : 'Mac ($ip)',
          host: ip,
          port: port,
          agentVersion: version,
        );
      }
    }
    await ws.close();
  } catch (_) {
    try {
      await ws?.close();
    } catch (_) {}
  }
  return null;
}
