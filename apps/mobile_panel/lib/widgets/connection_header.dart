import 'package:material_ui/material_ui.dart';

import '../services/agent_client.dart';
import '../theme/app_theme.dart';

/// Top header displaying MacPanel branding, device name, and live pairing badge.
class ConnectionHeader extends StatelessWidget {
  const ConnectionHeader({
    super.key,
    required this.macName,
    required this.status,
    required this.isStreaming,
    required this.onTapBadge,
  });

  final String macName;
  final AgentConnectionStatus status;
  final bool isStreaming;
  final VoidCallback onTapBadge;

  @override
  Widget build(BuildContext context) {
    final (badgeBg, badgeFg, badgeText) = switch (status) {
      AgentConnectionStatus.connected => (
          AppColors.onlineBg,
          AppColors.online,
          'Paired Live',
        ),
      AgentConnectionStatus.connecting => (
          AppColors.skyTint,
          AppColors.skyDeep,
          'Connecting…',
        ),
      AgentConnectionStatus.pairing => (
          AppColors.skyTint,
          AppColors.skyDeep,
          'Pairing…',
        ),
      AgentConnectionStatus.reconnecting => (
          AppColors.warningBg,
          AppColors.warning,
          'Reconnecting…',
        ),
      AgentConnectionStatus.error => (
          AppColors.dangerBg,
          AppColors.danger,
          'Reconnect',
        ),
      AgentConnectionStatus.demo => isStreaming
          ? (AppColors.onlineBg, AppColors.online, 'Demo · Pair')
          : (AppColors.warningBg, AppColors.warning, 'Paused · Pair'),
    };

    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.skyLight, AppColors.skyDeep],
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: AppColors.skyPrimary.withValues(alpha: 0.28),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: const Icon(
            Icons.laptop_mac_rounded,
            color: Colors.white,
            size: 24,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'MacPanel AI',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$macName · macOS Control',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: onTapBadge,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: badgeFg.withValues(alpha: 0.25)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: badgeFg,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: badgeFg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
