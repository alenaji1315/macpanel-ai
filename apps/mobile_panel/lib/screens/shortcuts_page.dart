import 'package:material_ui/material_ui.dart';

import '../services/agent_client.dart';
import '../theme/app_theme.dart';

/// Slide 4: Tactile Stream Deck-style shortcut keys grid for macOS.
class ShortcutsPage extends StatelessWidget {
  const ShortcutsPage({
    super.key,
    required this.agent,
    required this.onAction,
    required this.onOpenInsights,
    required this.onOpenLayouts,
  });

  final AgentClient agent;
  final void Function(String action, String label) onAction;
  final VoidCallback onOpenInsights;
  final VoidCallback onOpenLayouts;

  @override
  Widget build(BuildContext context) {
    final tiles = <_ShortcutTileData>[
      _ShortcutTileData(
        icon: Icons.lock_outline_rounded,
        title: 'Lock Screen',
        subtitle: 'Sleep display',
        onTap: () => onAction('system.lock', 'Lock Screen'),
      ),
      _ShortcutTileData(
        icon: Icons.bedtime_outlined,
        title: 'Sleep Mac',
        subtitle: 'Low power mode',
        onTap: () => onAction('system.sleep', 'Sleep Mac'),
      ),
      _ShortcutTileData(
        icon: Icons.screenshot_monitor_rounded,
        title: 'Screenshot',
        subtitle: 'Save to Desktop',
        onTap: () => onAction('system.screenshot', 'Screenshot'),
      ),
      _ShortcutTileData(
        icon: Icons.dark_mode_outlined,
        title: 'Dark Mode',
        subtitle: 'Toggle theme',
        onTap: () => onAction('system.dark_mode', 'Appearance'),
      ),
      _ShortcutTileData(
        icon: Icons.volume_off_rounded,
        title: agent.isMuted ? 'Unmute Mac' : 'Mute Mac',
        subtitle: agent.isMuted ? 'Audio is muted' : 'Silence output',
        onTap: agent.toggleMute,
      ),
      _ShortcutTileData(
        icon: Icons.delete_outline_rounded,
        title: 'Empty Trash',
        subtitle: 'Confirm first',
        onTap: () => onAction('system.empty_trash', 'Empty Trash'),
      ),
      _ShortcutTileData(
        icon: Icons.auto_awesome_rounded,
        title: 'AI Health',
        subtitle: 'Score ${agent.insights.healthScore}/100',
        onTap: onOpenInsights,
      ),
      _ShortcutTileData(
        icon: Icons.view_quilt_rounded,
        title: 'Layouts',
        subtitle: 'Customize panel',
        onTap: onOpenLayouts,
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      children: [
        const Text(
          'Shortcut Keys',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          agent.isConnected
              ? 'Tap any key to trigger on ${agent.macName}'
              : 'Demo mode — pair with your Mac to run live keys',
          style: const TextStyle(
            fontSize: 12.5,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: tiles.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.25,
          ),
          itemBuilder: (context, index) {
            final tile = tiles[index];
            return Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: tile.onTap,
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppTheme.cardDecoration(radius: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [AppColors.skyLight, AppColors.skyPrimary],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.skyPrimary.withValues(alpha: 0.22),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(
                          tile.icon,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tile.title,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            tile.subtitle,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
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

class _ShortcutTileData {
  const _ShortcutTileData({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}
