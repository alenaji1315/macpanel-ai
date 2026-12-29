import 'system_metrics.dart';

class InsightAlert {
  const InsightAlert({
    required this.code,
    required this.severity,
    required this.title,
    required this.message,
    required this.suggestion,
  });

  factory InsightAlert.fromJson(Map<String, dynamic> json) {
    return InsightAlert(
      code: json['code'] as String? ?? 'INFO',
      severity: json['severity'] as String? ?? 'info',
      title: json['title'] as String? ?? 'System Notice',
      message: json['message'] as String? ?? '',
      suggestion: json['suggestion'] as String? ?? '',
    );
  }

  final String code;
  final String severity; // info | warning | critical
  final String title;
  final String message;
  final String suggestion;
}

class ProcessSummary {
  const ProcessSummary({
    this.pid = 0,
    required this.name,
    required this.cpuPercent,
    required this.memoryPercent,
    this.memoryMb = 0.0,
    this.status = 'running',
  });

  factory ProcessSummary.fromJson(Map<String, dynamic> json) {
    return ProcessSummary(
      pid: (json['pid'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? 'Process',
      cpuPercent: (json['cpu_percent'] as num? ?? 0).toDouble(),
      memoryPercent: (json['memory_percent'] as num? ?? 0).toDouble(),
      memoryMb: (json['memory_mb'] as num? ?? 0).toDouble(),
      status: json['status'] as String? ?? 'running',
    );
  }

  final int pid;
  final String name;
  final double cpuPercent;
  final double memoryPercent;
  final double memoryMb;
  final String status;
}

class PerformanceInsights {
  const PerformanceInsights({
    required this.healthScore,
    required this.summary,
    required this.alerts,
    this.topProcesses = const [],
  });

  factory PerformanceInsights.fromJson(
    Map<String, dynamic> json, {
    List<ProcessSummary> fallbackProcesses = const [],
  }) {
    final alertsRaw = (json['alerts'] as List<dynamic>? ?? const []);
    final procsRaw = json['top_processes'];
    return PerformanceInsights(
      healthScore: ((json['health_score'] as num?)?.round() ?? 100).clamp(0, 100),
      summary: json['summary'] as String? ??
          'Your Mac is running smoothly.',
      alerts: [
        for (final item in alertsRaw)
          if (item is Map<String, dynamic>) InsightAlert.fromJson(item),
      ],
      topProcesses: procsRaw is List<dynamic>
          ? [
              for (final p in procsRaw)
                if (p is Map<String, dynamic>) ProcessSummary.fromJson(p),
            ]
          : fallbackProcesses,
    );
  }

  /// Local fallback used in Demo Mode when not paired with the Mac agent.
  factory PerformanceInsights.fromDemoMetrics(SystemMetrics m) {
    final alerts = <InsightAlert>[];
    var score = 100;
    if (m.cpu.percent >= 70) {
      score -= 15;
      alerts.add(
        InsightAlert(
          code: 'CPU_HIGH',
          severity: 'warning',
          title: 'High CPU load (${m.cpu.percent.round()}%)',
          message: 'CPU usage is elevated above normal desktop levels.',
          suggestion: 'Close idle tabs or background builds.',
        ),
      );
    }
    if (m.memory.percent >= 75) {
      score -= 12;
      alerts.add(
        InsightAlert(
          code: 'MEM_HIGH',
          severity: 'warning',
          title: 'High memory usage (${m.memory.percent.round()}%)',
          message: 'Memory usage is climbing toward pressure territory.',
          suggestion: 'Review browser tabs or Docker containers.',
        ),
      );
    }
    return PerformanceInsights(
      healthScore: score.clamp(0, 100),
      summary: alerts.isNotEmpty
          ? alerts.first.message
          : 'Your Mac is running smoothly. CPU, memory, and power look balanced.',
      alerts: alerts,
      topProcesses: const [
        ProcessSummary(name: 'Google Chrome', cpuPercent: 12.4, memoryPercent: 18.2),
        ProcessSummary(name: 'Code / IDE', cpuPercent: 6.1, memoryPercent: 11.5),
        ProcessSummary(name: 'WindowServer', cpuPercent: 4.8, memoryPercent: 3.4),
      ],
    );
  }

  final int healthScore;
  final String summary;
  final List<InsightAlert> alerts;
  final List<ProcessSummary> topProcesses;

  String get highestSeverity {
    if (alerts.any((a) => a.severity == 'critical')) return 'critical';
    if (alerts.any((a) => a.severity == 'warning')) return 'warning';
    return 'info';
  }
}
