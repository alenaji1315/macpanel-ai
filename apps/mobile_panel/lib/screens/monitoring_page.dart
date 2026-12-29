import 'package:material_ui/material_ui.dart';

import '../services/agent_client.dart';
import '../theme/app_theme.dart';
import '../widgets/ai_insight_banner.dart';
import '../widgets/cpu_cores_card.dart';
import '../widgets/metric_gauge_card.dart';
import '../widgets/monitoring_bar.dart';
import '../widgets/network_chart_card.dart';
import '../widgets/storage_battery_card.dart';

/// Slide 2: Real-time CPU, GPU, RAM, Cores, Network, Storage & AI Insights.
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
      children: [
        const Text(
          'System Monitor',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          '${agent.macName} · Live CPU, GPU, memory & network',
          style: const TextStyle(
            fontSize: 12.5,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        MonitoringBar(
          intervalMs: agent.intervalMs,
          sampleCount: agent.sampleCount,
          isConnected: agent.isConnected,
          onSelectInterval: agent.setIntervalMs,
        ),
        const SizedBox(height: 14),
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
            const SizedBox(width: 12),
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
          ],
        ),
        const SizedBox(height: 12),
        MetricGaugeCard(
          title: 'Memory (RAM)',
          icon: Icons.developer_board_rounded,
          percent: metrics.memory.percent,
          detail: '${metrics.memory.usedGb.toStringAsFixed(1)} GB',
          subtitle:
              '${metrics.memory.usedGb.toStringAsFixed(1)} / ${metrics.memory.totalGb.toStringAsFixed(0)} GB used',
          accentStart: AppColors.skyLight,
          accentEnd: AppColors.skyPrimary,
        ),
        const SizedBox(height: 12),
        CpuCoresCard(
          cpu: metrics.cpu,
          cpuHistory: agent.cpuHistory,
          memoryHistory: agent.memoryHistory,
        ),
        const SizedBox(height: 12),
        NetworkChartCard(
          current: metrics.network,
          downloadHistory: agent.downloadHistory,
          uploadHistory: agent.uploadHistory,
        ),
        const SizedBox(height: 12),
        StorageBatteryRow(
          storage: metrics.storage,
          battery: metrics.battery,
        ),
        const SizedBox(height: 12),
        AiInsightBanner(
          insights: agent.insights,
          onTap: onOpenInsights,
        ),
      ],
    );
  }
}
