import 'package:material_ui/material_ui.dart';

import '../services/agent_client.dart';
import '../theme/app_theme.dart';

/// Sky-blue modal bottom sheet for pairing the app with the Python macOS agent.
class PairingSheet extends StatefulWidget {
  const PairingSheet({super.key, required this.client});

  final AgentClient client;

  @override
  State<PairingSheet> createState() => _PairingSheetState();
}

class _PairingSheetState extends State<PairingSheet> {
  late final TextEditingController _hostController;
  late final TextEditingController _portController;
  late final TextEditingController _codeController;
  late final TextEditingController _deviceController;
  late bool _useTls;

  @override
  void initState() {
    super.initState();
    _hostController = TextEditingController(text: widget.client.lastHost);
    _portController = TextEditingController(text: '${widget.client.lastPort}');
    _codeController = TextEditingController();
    _deviceController = TextEditingController(text: 'Android Panel');
    _useTls = widget.client.lastUseTls;
  }

  @override
  void dispose() {
    _hostController.dispose();
    _portController.dispose();
    _codeController.dispose();
    _deviceController.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    final port = int.tryParse(_portController.text.trim()) ?? 8765;
    Navigator.of(context).pop();
    await widget.client.pairAndConnect(
      host: _hostController.text,
      port: port,
      pairCode: _codeController.text,
      deviceName: _deviceController.text,
      useTls: _useTls,
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.viewInsetsOf(context);
    return Material(
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + viewInsets.bottom),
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
            const SizedBox(height: 14),
            const Row(
              children: [
                Icon(Icons.link_rounded, color: AppColors.skyDeep),
                SizedBox(width: 8),
                Text(
                  'Connect & Pair Mac',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Enter your Mac agent address and the 6-digit code shown in the Mac terminal.',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                height: 1.35,
              ),
            ),
            if (widget.client.lastError != null) ...[
              const SizedBox(height: 12),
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
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _hostController,
                    decoration: _inputDecoration('Mac Host / IP', '192.168.1.10'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 1,
                  child: TextField(
                    controller: _portController,
                    keyboardType: TextInputType.number,
                    decoration: _inputDecoration('Port', '8765'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _codeController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: _inputDecoration('6-Digit Pairing Code', '482910')
                  .copyWith(counterText: ''),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _deviceController,
              decoration: _inputDecoration('Device Name', 'Android Panel'),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Use TLS (wss://)',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              value: _useTls,
              activeThumbColor: AppColors.skyDeep,
              onChanged: (value) => setState(() => _useTls = value),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.client.switchToDemo();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.skyDeep,
                      side: const BorderSide(color: AppColors.skySoft),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Use Demo Mode'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: _connect,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.skyPrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Pair & Connect'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      ),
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
