import 'package:material_ui/material_ui.dart';

import '../services/agent_client.dart';
import '../theme/app_theme.dart';
import '../widgets/ai_insight_banner.dart';
import '../widgets/cpu_cores_card.dart';
import '../widgets/metric_gauge_card.dart';
import '../widgets/monitoring_bar.dart';
import '../widgets/network_chart_card.dart';
import '../widgets/storage_battery_card.dart';

/// Slide 2: Full-landscape System Monitor (CPU, GPU, RAM, Cores, Network, Power).
class MonitoringPage extends StatelessWidget {
  const MonitoringPage({
    super.key,
    required this.agent,
    required this.onOpenInsights,
  });

  final AgentClient agent;
  final VoidCallback onOpenInsights;

  @override
  Widget build(BuildContext context) {
    final metrics = agent.metrics;
    final gpuPercent = metrics.gpu?.percent ?? 0.0;
    final gpuSubtitle =
        metrics.gpu != null ? 'Active GPU load' : 'Not exposed by host';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'System Monitor',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      '${agent.macName} · Live CPU, GPU, memory & network',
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
          const SizedBox(height: 10),
          // 3-column headline gauges across landscape width
          Row(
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
              const SizedBox(width: 10),
              Expanded(
                child: MetricGaugeCard(
                  title: 'GPU Load',
                  icon: Icons.speed_rounded,
                  percent: gpuPercent,
                  detail: metrics.gpu != null ? 'Metal' : 'N/A',
                  subtitle: gpuSubtitle,
                  accentStart: const Color(0xFF7DD3FC),
                  accentEnd: const Color(0xFF0369A1),
                ),
              ),
              const SizedBox(width: 10),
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
          const SizedBox(height: 10),
          // 2-column charts row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: CpuCoresCard(
                  cpu: metrics.cpu,
                  cpuHistory: agent.cpuHistory,
                  memoryHistory: agent.memoryHistory,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: NetworkChartCard(
                  current: metrics.network,
                  downloadHistory: agent.downloadHistory,
                  uploadHistory: agent.uploadHistory,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Storage/Battery + AI Insight side-by-side
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 6,
                child: StorageBatteryRow(
                  storage: metrics.storage,
                  battery: metrics.battery,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 5,
                child: AiInsightBanner(
                  insights: agent.insights,
                  onTap: onOpenInsights,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
