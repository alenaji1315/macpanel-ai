import 'package:material_ui/material_ui.dart';

import '../models/dashboard_layout.dart';
import '../services/agent_client.dart';
import '../services/layout_store.dart';
import '../theme/app_theme.dart';
import '../widgets/ai_insight_banner.dart';
import '../widgets/connection_header.dart';
import '../widgets/cpu_cores_card.dart';
import '../widgets/insights_sheet.dart';
import '../widgets/metric_gauge_card.dart';
import '../widgets/monitoring_bar.dart';
import '../widgets/network_chart_card.dart';
import '../widgets/quick_controls_section.dart';
import '../widgets/storage_battery_card.dart';

/// Main MacPanel AI sky-blue dashboard screen driven by the active DashboardLayout.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.agent,
    required this.layoutStore,
    required this.onAction,
    required this.onOpenPairing,
  });

  final AgentClient agent;
  final LayoutStore layoutStore;
  final void Function(String action, String label) onAction;
  final VoidCallback onOpenPairing;

  Widget _buildWidget(BuildContext context, DashboardWidgetConfig widgetConfig) {
    final metrics = agent.metrics;
    return switch (widgetConfig.type) {
      DashboardWidgetType.monitoringBar => MonitoringBar(
          intervalMs: agent.intervalMs,
          sampleCount: agent.sampleCount,
          isConnected: agent.isConnected,
          onSelectInterval: agent.setIntervalMs,
        ),
      DashboardWidgetType.metricGauges => Row(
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
                title: 'Memory',
                icon: Icons.developer_board_rounded,
                percent: metrics.memory.percent,
                detail: '${metrics.memory.usedGb.toStringAsFixed(1)} GB',
                subtitle:
                    'of ${metrics.memory.totalGb.toStringAsFixed(0)} GB RAM',
                accentStart: const Color(0xFF7DD3FC),
                accentEnd: AppColors.skyPrimary,
              ),
            ),
          ],
        ),
      DashboardWidgetType.cpuCores => CpuCoresCard(
          cpu: metrics.cpu,
          cpuHistory: agent.cpuHistory,
          memoryHistory: agent.memoryHistory,
        ),
      DashboardWidgetType.networkChart => NetworkChartCard(
          current: metrics.network,
          downloadHistory: agent.downloadHistory,
          uploadHistory: agent.uploadHistory,
        ),
      DashboardWidgetType.storageBattery => StorageBatteryRow(
          storage: metrics.storage,
          battery: metrics.battery,
        ),
      DashboardWidgetType.quickControls => QuickControlsSection(
          agent: agent,
          onAction: onAction,
        ),
      DashboardWidgetType.aiInsight => AiInsightBanner(
          insights: agent.insights,
          onTap: () {
            agent.requestInsights();
            showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => InsightsSheet(client: agent),
            );
          },
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final visibleWidgets = layoutStore.activeLayout.visibleWidgets;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      children: [
        ConnectionHeader(
          macName: agent.macName,
          status: agent.status,
          isStreaming: agent.isStreaming,
          onTapBadge: onOpenPairing,
        ),
        if (agent.lastError != null) ...[
          const SizedBox(height: 12),
          InkWell(
            onTap: onOpenPairing,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.dangerBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.danger.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 18,
                    color: AppColors.danger,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      agent.lastError!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.danger,
                      ),
                    ),
                  ),
                  const Text(
                    'Fix',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.danger,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (visibleWidgets.isEmpty) ...[
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: AppTheme.cardDecoration(),
            child: const Text(
              'All widgets are hidden. Open the Layouts tab to enable widgets.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ] else ...[
          for (final w in visibleWidgets) ...[
            const SizedBox(height: 14),
            _buildWidget(context, w),
          ],
        ],
      ],
    );
  }
}
