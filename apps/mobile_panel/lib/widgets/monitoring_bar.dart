import 'package:material_ui/material_ui.dart';

import '../services/agent_client.dart';
import '../theme/app_theme.dart';

/// Compact live telemetry bar with refresh interval selector and sample count.
class MonitoringBar extends StatelessWidget {
  const MonitoringBar({
    super.key,
    required this.intervalMs,
    required this.sampleCount,
    required this.isConnected,
    required this.onSelectInterval,
  });

  final int intervalMs;
  final int sampleCount;
  final bool isConnected;
  final void Function(int intervalMs) onSelectInterval;

  String _formatInterval(int ms) {
    if (ms < 1000) return '${(ms / 1000).toStringAsFixed(1)}s';
    return '${ms ~/ 1000}s';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: AppTheme.cardDecoration(radius: 16),
      child: Row(
        children: [
          Icon(
            Icons.speed_rounded,
            size: 16,
            color: isConnected ? AppColors.online : AppColors.skyDeep,
          ),
          const SizedBox(width: 6),
          Text(
            isConnected ? 'Live · $sampleCount' : 'Rate',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const Spacer(),
          for (final ms in AgentClient.availableIntervalsMs) ...[
            const SizedBox(width: 6),
            InkWell(
              onTap: () => onSelectInterval(ms),
              borderRadius: BorderRadius.circular(10),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: intervalMs == ms
                      ? AppColors.skyPrimary
                      : AppColors.skyTint.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _formatInterval(ms),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: intervalMs == ms ? Colors.white : AppColors.skyDeep,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
