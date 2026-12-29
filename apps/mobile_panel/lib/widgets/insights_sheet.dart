import 'package:material_ui/material_ui.dart';

import '../models/performance_insight.dart';
import '../services/agent_client.dart';
import '../theme/app_theme.dart';

/// Detailed AI Insights modal showing health score, alerts, and top Mac processes.
class InsightsSheet extends StatelessWidget {
  const InsightsSheet({super.key, required this.client});

  final AgentClient client;

  Color _severityColor(String severity) {
    return switch (severity) {
      'critical' => AppColors.danger,
      'warning' => AppColors.warning,
      _ => AppColors.skyDeep,
    };
  }

  Color _severityBg(String severity) {
    return switch (severity) {
      'critical' => AppColors.dangerBg,
      'warning' => AppColors.warningBg,
      _ => AppColors.skyTint,
    };
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: client,
      builder: (context, _) {
        final report = client.insights;
        return Material(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.skySoft,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome_rounded, color: AppColors.skyDeep),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'AI Performance Insights',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.skyTint,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Health ${report.healthScore}/100',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.skyDeep,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Active Alerts',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (report.alerts.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.onlineBg,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.check_circle_outline_rounded, color: AppColors.online),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'No issues detected. CPU, RAM, storage, and power look healthy.',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    for (final alert in report.alerts) ...[
                      _AlertCard(
                        alert: alert,
                        color: _severityColor(alert.severity),
                        bg: _severityBg(alert.severity),
                      ),
                      const SizedBox(height: 8),
                    ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Top Processes',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (client.isConnected)
                        TextButton.icon(
                          onPressed: client.requestInsights,
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: const Text('Refresh'),
                        ),
                    ],
                  ),
                  if (report.topProcesses.isEmpty)
                    const Text(
                      'No process sample available yet.',
                      style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                    )
                  else
                    for (final proc in report.topProcesses)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                proc.name,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              'CPU ${proc.cpuPercent.toStringAsFixed(1)}%',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'RAM ${proc.memoryPercent.toStringAsFixed(1)}%',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.skyDeep,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({
    required this.alert,
    required this.color,
    required this.bg,
  });

  final InsightAlert alert;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            alert.title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            alert.message,
            style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
          ),
          if (alert.suggestion.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Tip: ${alert.suggestion}',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
