import 'package:material_ui/material_ui.dart';

import '../services/agent_client.dart';
import '../theme/app_theme.dart';
import '../widgets/metric_gauge_card.dart';
import '../widgets/monitoring_bar.dart';

/// Slide 2: Dedicated fullscreen landscape gauges for CPU Load, GPU Load, and Memory.
class LoadPage extends StatelessWidget {
  const LoadPage({super.key, required this.agent});

  final AgentClient agent;

  @override
  Widget build(BuildContext context) {
    final metrics = agent.metrics;
    final gpuPercent = metrics.gpu?.percent ?? 0.0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'CPU · GPU · Memory',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      '${agent.macName} · Live utilization gauges',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: MonitoringBar(
                  intervalMs: agent.intervalMs,
                  sampleCount: agent.sampleCount,
                  isConnected: agent.isConnected,
                  onSelectInterval: agent.setIntervalMs,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: MetricGaugeCard(
                        title: 'CPU Load',
                        icon: Icons.memory_rounded,
                        percent: metrics.cpu.percent,
                        detail: metrics.cpu.loadAvg.isNotEmpty
                            ? 'Load ${metrics.cpu.loadAvg.first.toStringAsFixed(2)}'
                            : null,
                        subtitle: '${metrics.cpu.perCore.length} active cores',
                        accentStart: AppColors.skyLight,
                        accentEnd: AppColors.skyDeep,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: MetricGaugeCard(
                        title: 'GPU Load',
                        icon: Icons.speed_rounded,
                        percent: gpuPercent,
                        detail: metrics.gpu != null ? 'Metal' : 'N/A',
                        subtitle: metrics.gpu != null
                            ? 'Active GPU load'
                            : 'Not exposed by host',
                        accentStart: const Color(0xFF7DD3FC),
                        accentEnd: const Color(0xFF0369A1),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: MetricGaugeCard(
                        title: 'Memory',
                        icon: Icons.developer_board_rounded,
                        percent: metrics.memory.percent,
                        detail: '${metrics.memory.usedGb.toStringAsFixed(1)} GB',
                        subtitle:
                            'of ${metrics.memory.totalGb.toStringAsFixed(0)} GB RAM',
                        accentStart: AppColors.skyLight,
                        accentEnd: AppColors.skyPrimary,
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
