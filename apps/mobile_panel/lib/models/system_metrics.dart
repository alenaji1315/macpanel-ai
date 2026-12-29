/// Data models matching docs/protocol.md (WebSocket protocol v1).
class CpuMetrics {
  const CpuMetrics({
    required this.percent,
    required this.perCore,
    required this.loadAvg,
  });

  factory CpuMetrics.fromJson(Map<String, dynamic> json) {
    final perCoreRaw = (json['per_core'] as List<dynamic>? ?? const []);
    final loadAvgRaw = (json['load_avg'] as List<dynamic>? ?? const []);
    return CpuMetrics(
      percent: (json['percent'] as num? ?? 0).toDouble(),
      perCore: perCoreRaw.map((e) => (e as num).toDouble()).toList(),
      loadAvg: loadAvgRaw.map((e) => (e as num).toDouble()).toList(),
    );
  }

  final double percent;
  final List<double> perCore;
  final List<double> loadAvg;
}

class GpuMetrics {
  const GpuMetrics({required this.percent});

  factory GpuMetrics.fromJson(Map<String, dynamic> json) {
    return GpuMetrics(
      percent: (json['percent'] as num? ?? 0).toDouble().clamp(0.0, 100.0),
    );
  }

  final double percent;
}

class ByteUsageMetrics {
  const ByteUsageMetrics({
    required this.percent,
    required this.usedBytes,
    required this.totalBytes,
  });

  factory ByteUsageMetrics.fromJson(Map<String, dynamic> json) {
    return ByteUsageMetrics(
      percent: (json['percent'] as num? ?? 0).toDouble(),
      usedBytes: (json['used_bytes'] as num? ?? 0).round(),
      totalBytes: (json['total_bytes'] as num? ?? 1).round(),
    );
  }

  final double percent;
  final int usedBytes;
  final int totalBytes;

  double get usedGb => usedBytes / (1024 * 1024 * 1024);
  double get totalGb => totalBytes / (1024 * 1024 * 1024);
  double get freeGb => (totalGb - usedGb).clamp(0.0, totalGb);
}

class NetworkMetrics {
  const NetworkMetrics({
    required this.uploadBps,
    required this.downloadBps,
  });

  factory NetworkMetrics.fromJson(Map<String, dynamic> json) {
    return NetworkMetrics(
      uploadBps: (json['upload_bps'] as num? ?? 0).toDouble(),
      downloadBps: (json['download_bps'] as num? ?? 0).toDouble(),
    );
  }

  final double uploadBps;
  final double downloadBps;

  static String formatRate(double bytesPerSecond) {
    if (bytesPerSecond >= 1024 * 1024) {
      return '${(bytesPerSecond / (1024 * 1024)).toStringAsFixed(1)} MB/s';
    }
    if (bytesPerSecond >= 1024) {
      return '${(bytesPerSecond / 1024).toStringAsFixed(0)} KB/s';
    }
    return '${bytesPerSecond.toStringAsFixed(0)} B/s';
  }
}

class BatteryMetrics {
  const BatteryMetrics({
    required this.percent,
    required this.pluggedIn,
  });

  factory BatteryMetrics.fromJson(Map<String, dynamic> json) {
    return BatteryMetrics(
      percent: (json['percent'] as num? ?? 0).round(),
      pluggedIn: json['plugged_in'] as bool? ?? false,
    );
  }

  final int percent;
  final bool pluggedIn;
}

class SystemMetrics {
  const SystemMetrics({
    required this.cpu,
    this.gpu,
    required this.memory,
    required this.storage,
    required this.network,
    required this.battery,
    required this.timestamp,
  });

  factory SystemMetrics.fromJson(
    Map<String, dynamic> json, {
    DateTime? timestamp,
  }) {
    final batteryRaw = json['battery'];
    final gpuRaw = json['gpu'];
    return SystemMetrics(
      cpu: CpuMetrics.fromJson(
        (json['cpu'] as Map<String, dynamic>? ?? const {}),
      ),
      gpu: gpuRaw is Map<String, dynamic> ? GpuMetrics.fromJson(gpuRaw) : null,
      memory: ByteUsageMetrics.fromJson(
        (json['memory'] as Map<String, dynamic>? ?? const {}),
      ),
      storage: ByteUsageMetrics.fromJson(
        (json['storage'] as Map<String, dynamic>? ?? const {}),
      ),
      network: NetworkMetrics.fromJson(
        (json['network'] as Map<String, dynamic>? ?? const {}),
      ),
      battery: batteryRaw is Map<String, dynamic>
          ? BatteryMetrics.fromJson(batteryRaw)
          : null,
      timestamp: timestamp ?? DateTime.now(),
    );
  }

  final CpuMetrics cpu;
  final GpuMetrics? gpu;
  final ByteUsageMetrics memory;
  final ByteUsageMetrics storage;
  final NetworkMetrics network;
  final BatteryMetrics? battery;
  final DateTime timestamp;
}
