import 'package:material_ui/material_ui.dart';

import '../services/agent_client.dart';
import '../theme/app_theme.dart';

/// Quick Controls panel with volume slider, media buttons, and Mac action chips.
class QuickControlsSection extends StatelessWidget {
  const QuickControlsSection({
    super.key,
    required this.agent,
    required this.onAction,
  });

  final AgentClient agent;
  final void Function(String action, String label) onAction;

  @override
  Widget build(BuildContext context) {
    final effectiveVolume = agent.isMuted ? 0.0 : agent.volume;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.skyTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.tune_rounded,
                  size: 18,
                  color: AppColors.skyDeep,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Quick Controls',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                agent.isMuted ? 'Muted' : '${agent.volume.round()}%',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.skyDeep,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              IconButton(
                onPressed: agent.toggleMute,
                icon: Icon(
                  agent.isMuted || agent.volume == 0
                      ? Icons.volume_off_rounded
                      : Icons.volume_up_rounded,
                  color: AppColors.skyDeep,
                ),
                tooltip: agent.isMuted ? 'Unmute' : 'Mute',
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.skyTint,
                ),
              ),
              Expanded(
                child: Slider(
                  value: effectiveVolume,
                  min: 0,
                  max: 100,
                  onChanged: (v) => agent.setVolume(v, commit: false),
                  onChangeEnd: (v) => agent.setVolume(v, commit: true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.skyTint.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.surfaceBorder),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.skyLight, AppColors.skyPrimary],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.music_note_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        agent.nowPlayingTitle,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        agent.nowPlayingArtist,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: agent.prevTrack,
                  icon: const Icon(Icons.skip_previous_rounded),
                  color: AppColors.skyDeep,
                  tooltip: 'Previous',
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  onPressed: agent.togglePlayPause,
                  icon: Icon(
                    agent.isPlaying
                        ? Icons.pause_circle_filled_rounded
                        : Icons.play_circle_filled_rounded,
                    size: 34,
                  ),
                  color: AppColors.skyPrimary,
                  tooltip: agent.isPlaying ? 'Pause' : 'Play',
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  onPressed: agent.nextTrack,
                  icon: const Icon(Icons.skip_next_rounded),
                  color: AppColors.skyDeep,
                  tooltip: 'Next',
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _QuickActionChip(
                  icon: Icons.lock_outline_rounded,
                  label: 'Lock',
                  onTap: () => onAction('system.lock', 'Lock Screen'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickActionChip(
                  icon: Icons.bedtime_outlined,
                  label: 'Sleep',
                  onTap: () => onAction('system.sleep', 'Sleep Mac'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickActionChip(
                  icon: Icons.screenshot_monitor_rounded,
                  label: 'Capture',
                  onTap: () => onAction('system.screenshot', 'Screenshot'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  const _QuickActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.skyTint.withValues(alpha: 0.72),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.skySoft),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: AppColors.skyDeep),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
