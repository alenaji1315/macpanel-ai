import 'package:material_ui/material_ui.dart';

import '../services/agent_client.dart';
import '../theme/app_theme.dart';
import '../widgets/ai_insight_banner.dart';
import '../widgets/storage_battery_card.dart';

/// Slide 4: Dedicated fullscreen landscape slide for Storage, Battery & AI Insight.
class StoragePowerPage extends StatelessWidget {
  const StoragePowerPage({
    super.key,
    required this.agent,
    required this.onOpenInsights,
  });

  final AgentClient agent;
  final VoidCallback onOpenInsights;

  @override
  Widget build(BuildContext context) {
    final metrics = agent.metrics;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Storage & Battery',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          Text(
            '${agent.macName} · Disk space, power & health insight',
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StorageBatteryRow(
                      storage: metrics.storage,
                      battery: metrics.battery,
                    ),
                    const SizedBox(height: 14),
                    AiInsightBanner(
                      insights: agent.insights,
                      onTap: onOpenInsights,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
