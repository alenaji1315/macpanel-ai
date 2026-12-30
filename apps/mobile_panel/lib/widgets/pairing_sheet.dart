import 'package:material_ui/material_ui.dart';

import '../services/agent_client.dart';
import '../services/wifi_discovery_service.dart';
import '../theme/app_theme.dart';

/// Clean one-tap connection sheet with USB and Wi-Fi tabs.
/// No 6-digit code needed — tapping Connect pops up Allow/Deny on your Mac!
class PairingSheet extends StatefulWidget {
  const PairingSheet({super.key, required this.client});

  final AgentClient client;

  @override
  State<PairingSheet> createState() => _PairingSheetState();
}

class _PairingSheetState extends State<PairingSheet> {
  int _modeTab = 0; // 0 = USB, 1 = Wi-Fi
  late final TextEditingController _manualHostController;
  late final TextEditingController _portController;
  bool _useTls = false;
  bool _showManualWifi = false;

  bool _isScanning = false;
  final List<DiscoveredMac> _discovered = [];
  String? _scanNote;

  @override
  void initState() {
    super.initState();
    _manualHostController = TextEditingController(
      text: widget.client.lastHost == '127.0.0.1' ? '' : widget.client.lastHost,
    );
    _portController = TextEditingController(text: '${widget.client.lastPort}');
    _useTls = widget.client.lastUseTls;
  }

  @override
  void dispose() {
    _manualHostController.dispose();
    _portController.dispose();
    super.dispose();
  }

  Future<void> _scanWifi() async {
    if (_isScanning) return;
    setState(() {
      _isScanning = true;
      _discovered.clear();
      _scanNote = 'Scanning your Wi-Fi network…';
    });

    final port = int.tryParse(_portController.text.trim()) ?? 8765;
    final results = await discoverWifiMacs(
      port: port,
      onFound: (mac) {
        if (!mounted) return;
        setState(() {
          if (!_discovered.any((d) => d.host == mac.host)) {
            _discovered.add(mac);
          }
        });
      },
    );

    if (!mounted) return;
    setState(() {
      _isScanning = false;
      _scanNote = results.isEmpty
          ? 'No MacPanel agent found. Make sure your Mac runs:\npython main.py --host 0.0.0.0 --no-mdns'
          : 'Tap your Mac below — then click Allow on your Mac popup.';
    });
  }

  Future<void> _connectUsb() async {
    final port = int.tryParse(_portController.text.trim()) ?? 8765;
    Navigator.of(context).pop();
    await widget.client.pairAndConnect(
      host: '127.0.0.1',
      port: port,
      pairCode: '',
      deviceName: 'Android Panel',
      useTls: false,
    );
  }

  Future<void> _connectToMac(String host, int port, {bool useTls = false}) async {
    Navigator.of(context).pop();
    await widget.client.pairAndConnect(
      host: host,
      port: port,
      pairCode: '',
      deviceName: 'Android Panel',
      useTls: useTls,
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.viewInsetsOf(context);
    return Material(
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 14, 20, 18 + viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.skySoft,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.link_rounded, color: AppColors.skyDeep),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Connect to Mac',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(
                        value: 0,
                        icon: Icon(Icons.usb_rounded, size: 16),
                        label: Text('USB'),
                      ),
                      ButtonSegment(
                        value: 1,
                        icon: Icon(Icons.wifi_rounded, size: 16),
                        label: Text('Wi-Fi'),
                      ),
                    ],
                    selected: {_modeTab},
                    onSelectionChanged: (sel) {
                      final next = sel.first;
                      setState(() => _modeTab = next);
                      if (next == 1 && _discovered.isEmpty && !_isScanning) {
                        _scanWifi();
                      }
                    },
                  ),
                ],
              ),
              if (widget.client.lastError != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.dangerBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    widget.client.lastError!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              if (_modeTab == 0) _buildUsbTab() else _buildWifiTab(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUsbTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.skyTint.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.skySoft),
          ),
          child: const Row(
            children: [
              Icon(Icons.verified_user_outlined, color: AppColors.skyDeep, size: 22),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'No code needed! Tap Connect via USB, then click Allow in the popup on your Mac.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textPrimary,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: _connectUsb,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.skyPrimary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          icon: const Icon(Icons.usb_rounded, size: 20),
          label: const Text(
            'Connect via USB',
            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _buildWifiTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _isScanning
                    ? 'Searching same Wi-Fi network…'
                    : '${_discovered.length} device(s) found on Wi-Fi',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: _isScanning ? null : _scanWifi,
              icon: _isScanning
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded, size: 17),
              label: const Text('Scan'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (_discovered.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.bgMiddle,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.surfaceBorder),
            ),
            child: Text(
              _scanNote ?? 'Tap Scan to discover Macs on the same Wi-Fi.',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                height: 1.35,
              ),
            ),
          )
        else
          for (final mac in _discovered) ...[
            Material(
              color: AppColors.skyTint.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                onTap: () =>
                    _connectToMac(mac.host, mac.port, useTls: mac.useTls),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.skySoft),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.skyLight, AppColors.skyDeep],
                          ),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.laptop_mac_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              mac.name,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              mac.subtitle,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Text(
                        'Connect',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.skyDeep,
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.skyDeep,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () =>
                setState(() => _showManualWifi = !_showManualWifi),
            child: Text(
              _showManualWifi ? 'Hide manual IP' : 'Enter IP manually instead',
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ),
        if (_showManualWifi) ...[
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _manualHostController,
                  decoration: _inputDecoration('Mac IP', '192.168.1.10'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 1,
                child: TextField(
                  controller: _portController,
                  keyboardType: TextInputType.number,
                  decoration: _inputDecoration('Port', '8765'),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () {
                  final host = _manualHostController.text.trim();
                  if (host.isEmpty) return;
                  final port = int.tryParse(_portController.text.trim()) ?? 8765;
                  _connectToMac(host, port, useTls: _useTls);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.skyPrimary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Go'),
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Use TLS (wss://)',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
            value: _useTls,
            activeThumbColor: AppColors.skyDeep,
            onChanged: (v) => setState(() => _useTls = v),
          ),
        ],
      ],
    );
  }

  InputDecoration _inputDecoration(String label, String hint) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: AppColors.bgMiddle,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.surfaceBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.surfaceBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.skyPrimary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }
}
