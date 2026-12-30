import 'package:material_ui/material_ui.dart';

import '../services/agent_client.dart';
import '../theme/app_theme.dart';
import '../widgets/cpu_cores_card.dart';
import '../widgets/network_chart_card.dart';

/// Slide 3: Dedicated fullscreen landscape slide for CPU Cores & Trends + Network Activity.
class TrendsNetworkPage extends StatelessWidget {
  const TrendsNetworkPage({super.key, required this.agent});

  final AgentClient agent;

  @override
  Widget build(BuildContext context) {
    final metrics = agent.metrics;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Cores, Trends & Network',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          Text(
            '${agent.macName} · Per-core utilization & throughput',
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: CpuCoresCard(
                        cpu: metrics.cpu,
                        cpuHistory: agent.cpuHistory,
                        memoryHistory: agent.memoryHistory,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: NetworkChartCard(
                        current: metrics.network,
                        downloadHistory: agent.downloadHistory,
                        uploadHistory: agent.uploadHistory,
                      ),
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
