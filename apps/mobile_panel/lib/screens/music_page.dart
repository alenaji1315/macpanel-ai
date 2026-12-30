import 'package:material_ui/material_ui.dart';

import '../services/agent_client.dart';
import '../theme/app_theme.dart';
import '../widgets/shortcut_brand_icon.dart';

/// Slide 5: Full-landscape Song & Audio Studio.
/// Tapping the album card or YouTube Music button opens YouTube Music in Chrome on Mac.
class MusicPage extends StatelessWidget {
  const MusicPage({super.key, required this.agent});

  final AgentClient agent;

  static const List<int> _volumePresets = [0, 25, 50, 75, 100];

  void _openYouTubeMusic() {
    agent.executeAction(
      'chrome.open_url',
      'YouTube Music',
      {'url': 'https://music.youtube.com'},
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectiveVolume = agent.isMuted ? 0.0 : agent.volume;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Song & Audio',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  agent.isConnected
                      ? 'Controlling ${agent.macName}'
                      : 'Connect via USB or Wi-Fi for live playback',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: _openYouTubeMusic,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.textPrimary,
                  side: const BorderSide(color: AppColors.surfaceBorder),
                ),
                icon: const ShortcutBrandIcon(
                  iconKey: 'youtube_music',
                  size: 20,
                ),
                label: const Text(
                  'Open YT Music',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Left: Tappable Now Playing card -> opens YouTube Music in Chrome
                Expanded(
                  flex: 6,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _openYouTubeMusic,
                      borderRadius: BorderRadius.circular(26),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        decoration: AppTheme.cardDecoration(radius: 26),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const ShortcutBrandIcon(
                                  iconKey: 'youtube_music',
                                  size: 74,
                                ),
                                const SizedBox(width: 16),
                                Flexible(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        agent.nowPlayingTitle,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 19,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      const Text(
                                        'Tap to open YouTube Music in Chrome',
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: AppColors.skyDeep,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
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
                                    minimumSize: const Size(52, 52),
                                  ),
                                  icon: const Icon(
                                    Icons.skip_previous_rounded,
                                    size: 28,
                                  ),
                                  tooltip: 'Previous',
                                ),
                                const SizedBox(width: 18),
                                IconButton.filled(
                                  onPressed: agent.togglePlayPause,
                                  style: IconButton.styleFrom(
                                    backgroundColor: AppColors.skyPrimary,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size(68, 68),
                                  ),
                                  icon: Icon(
                                    agent.isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    size: 36,
                                  ),
                                  tooltip: agent.isPlaying ? 'Pause' : 'Play',
                                ),
                                const SizedBox(width: 18),
                                IconButton.filledTonal(
                                  onPressed: agent.nextTrack,
                                  style: IconButton.styleFrom(
                                    backgroundColor: AppColors.skyTint,
                                    foregroundColor: AppColors.skyDeep,
                                    minimumSize: const Size(52, 52),
                                  ),
                                  icon: const Icon(
                                    Icons.skip_next_rounded,
                                    size: 28,
                                  ),
                                  tooltip: 'Next',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                // Right: Master Volume control
                Expanded(
                  flex: 5,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: AppTheme.cardDecoration(radius: 26),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.volume_up_rounded,
                              color: AppColors.skyDeep,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Master Volume',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Center(
                          child: Text(
                            agent.isMuted
                                ? 'Muted'
                                : '${agent.volume.round()}%',
                            style: const TextStyle(
                              fontSize: 38,
                              fontWeight: FontWeight.w800,
                              color: AppColors.skyDeep,
                              letterSpacing: -1.0,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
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
                                onChanged: (v) =>
                                    agent.setVolume(v, commit: false),
                                onChangeEnd: (v) =>
                                    agent.setVolume(v, commit: true),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            for (var i = 0; i < _volumePresets.length; i++) ...[
                              Expanded(
                                child: InkWell(
                                  onTap: () => agent.setVolume(
                                    _volumePresets[i].toDouble(),
                                    commit: true,
                                  ),
                                  borderRadius: BorderRadius.circular(11),
                                  child: Container(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 8),
                                    decoration: BoxDecoration(
                                      color: (!agent.isMuted &&
                                              agent.volume.round() ==
                                                  _volumePresets[i])
                                          ? AppColors.skyPrimary
                                          : AppColors.skyTint,
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                    child: Text(
                                      '${_volumePresets[i]}%',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: (!agent.isMuted &&
                                                agent.volume.round() ==
                                                    _volumePresets[i])
                                            ? Colors.white
                                            : AppColors.skyDeep,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (i < _volumePresets.length - 1)
                                const SizedBox(width: 5),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
