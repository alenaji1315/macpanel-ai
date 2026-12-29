import 'package:material_ui/material_ui.dart';

import '../services/agent_client.dart';
import '../theme/app_theme.dart';
import '../widgets/quick_controls_section.dart';

/// Expanded Controls & Shortcuts tab connected to allowlisted macOS actions.
class ControlsScreen extends StatelessWidget {
  const ControlsScreen({
    super.key,
    required this.agent,
    required this.onAction,
  });

  final AgentClient agent;
  final void Function(String action, String label) onAction;

  static const List<(IconData, String, String, String)> _shortcuts = [
    (Icons.lock_outline_rounded, 'system.lock', 'Lock Screen', 'Display sleep'),
    (Icons.bedtime_outlined, 'system.sleep', 'Sleep Mac', 'Low power'),
    (
      Icons.screenshot_monitor_rounded,
      'system.screenshot',
      'Screenshot',
      'Save to Desktop',
    ),
    (
      Icons.dark_mode_outlined,
      'system.dark_mode',
      'Appearance',
      'Toggle dark mode',
    ),
    (
      Icons.delete_outline_rounded,
      'system.empty_trash',
      'Empty Trash',
      'Confirm first',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final subtitle = agent.isConnected
        ? 'Connected to ${agent.macName} — live macOS controls active.'
        : 'Demo mode — pair with your Mac to run controls live.';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        const Text(
          'Controls & Shortcuts',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        QuickControlsSection(agent: agent, onAction: onAction),
        const SizedBox(height: 18),
        const Text(
          'System Shortcuts',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _shortcuts.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.5,
          ),
          itemBuilder: (context, index) {
            final item = _shortcuts[index];
            return Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => onAction(item.$2, item.$3),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: AppTheme.cardDecoration(radius: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppColors.skyTint,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          item.$1,
                          size: 19,
                          color: AppColors.skyDeep,
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.$3,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            item.$4,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
