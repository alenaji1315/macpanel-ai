import 'package:material_ui/material_ui.dart';

import '../services/agent_client.dart';
import '../theme/app_theme.dart';

/// Slide 3: Dedicated Music / Song Settings & Audio control panel.
class MusicPage extends StatelessWidget {
  const MusicPage({super.key, required this.agent});

  final AgentClient agent;

  static const List<int> _volumePresets = [0, 25, 50, 75, 100];

  @override
  Widget build(BuildContext context) {
    final effectiveVolume = agent.isMuted ? 0.0 : agent.volume;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
      children: [
        const Text(
          'Song & Audio',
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
              ? 'Controlling ${agent.macName} audio & media'
              : 'Demo mode — pair with your Mac for live playback',
          style: const TextStyle(
            fontSize: 12.5,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 18),
        // Now Playing hero card
        Container(
          padding: const EdgeInsets.all(24),
          decoration: AppTheme.cardDecoration(radius: 28),
          child: Column(
            children: [
              Container(
                width: 128,
                height: 128,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.skyLight, AppColors.skyDeep],
                  ),
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.skyPrimary.withValues(alpha: 0.30),
                      blurRadius: 22,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Icon(
                  agent.isPlaying
                      ? Icons.graphic_eq_rounded
                      : Icons.music_note_rounded,
                  color: Colors.white,
                  size: 62,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                agent.nowPlayingTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                agent.nowPlayingArtist,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    onPressed: agent.prevTrack,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.skyTint,
                      foregroundColor: AppColors.skyDeep,
                      minimumSize: const Size(56, 56),
                    ),
                    icon: const Icon(Icons.skip_previous_rounded, size: 30),
                    tooltip: 'Previous',
                  ),
                  const SizedBox(width: 18),
                  IconButton.filled(
                    onPressed: agent.togglePlayPause,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.skyPrimary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(76, 76),
                    ),
                    icon: Icon(
                      agent.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      size: 40,
                    ),
                    tooltip: agent.isPlaying ? 'Pause' : 'Play',
                  ),
                  const SizedBox(width: 18),
                  IconButton.filledTonal(
                    onPressed: agent.nextTrack,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.skyTint,
                      foregroundColor: AppColors.skyDeep,
                      minimumSize: const Size(56, 56),
                    ),
                    icon: const Icon(Icons.skip_next_rounded, size: 30),
                    tooltip: 'Next',
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Volume card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: AppTheme.cardDecoration(radius: 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.volume_up_rounded,
                    color: AppColors.skyDeep,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Master Volume',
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
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.skyDeep,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  IconButton.filledTonal(
                    onPressed: agent.toggleMute,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.skyTint,
                      foregroundColor: AppColors.skyDeep,
                    ),
                    icon: Icon(
                      agent.isMuted || agent.volume == 0
                          ? Icons.volume_off_rounded
                          : Icons.volume_up_rounded,
                    ),
                    tooltip: agent.isMuted ? 'Unmute' : 'Mute',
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
              const SizedBox(height: 12),
              Row(
                children: [
                  for (var i = 0; i < _volumePresets.length; i++) ...[
                    Expanded(
                      child: InkWell(
                        onTap: () => agent.setVolume(
                          _volumePresets[i].toDouble(),
                          commit: true,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: (!agent.isMuted &&
                                    agent.volume.round() == _volumePresets[i])
                                ? AppColors.skyPrimary
                                : AppColors.skyTint,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${_volumePresets[i]}%',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: (!agent.isMuted &&
                                      agent.volume.round() == _volumePresets[i])
                                  ? Colors.white
                                  : AppColors.skyDeep,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (i < _volumePresets.length - 1) const SizedBox(width: 6),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
