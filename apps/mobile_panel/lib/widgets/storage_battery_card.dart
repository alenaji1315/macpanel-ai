import 'package:material_ui/material_ui.dart';

import '../models/system_metrics.dart';
import '../theme/app_theme.dart';

/// Compact side-by-side Storage and Battery status cards.
class StorageBatteryRow extends StatelessWidget {
  const StorageBatteryRow({
    super.key,
    required this.storage,
    required this.battery,
  });

  final ByteUsageMetrics storage;
  final BatteryMetrics? battery;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _StorageCard(storage: storage)),
          const SizedBox(width: 14),
          Expanded(child: _BatteryCard(battery: battery)),
        ],
      ),
    );
  }
}

class _StorageCard extends StatelessWidget {
  const _StorageCard({required this.storage});

  final ByteUsageMetrics storage;

  @override
  Widget build(BuildContext context) {
    final progress = (storage.percent / 100.0).clamp(0.0, 1.0);
    final barColor = storage.percent >= 90
        ? AppColors.danger
        : (storage.percent >= 80 ? AppColors.warning : AppColors.skyBright);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.skyTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.storage_rounded,
                  size: 17,
                  color: AppColors.skyDeep,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Storage',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '${storage.percent.round()}%',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: AppColors.skyTint,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${storage.freeGb.round()} GB free · ${storage.totalGb.round()} GB',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _BatteryCard extends StatelessWidget {
  const _BatteryCard({required this.battery});

  final BatteryMetrics? battery;

  @override
  Widget build(BuildContext context) {
    final current = battery;
    if (current == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: AppTheme.cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppColors.skyTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.power_rounded,
                    size: 17,
                    color: AppColors.skyDeep,
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Power',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'AC',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: const LinearProgressIndicator(
                value: 1.0,
                minHeight: 8,
                backgroundColor: AppColors.skyTint,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.online),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Desktop · Plugged In',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    final progress = (current.percent / 100.0).clamp(0.0, 1.0);
    final statusText = current.pluggedIn ? 'Charging · AC' : 'On Battery';
    final barColor = current.percent <= 20
        ? AppColors.danger
        : (current.pluggedIn ? AppColors.online : AppColors.skyPrimary);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.skyTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  current.pluggedIn
                      ? Icons.battery_charging_full_rounded
                      : Icons.battery_std_rounded,
                  size: 17,
                  color: AppColors.skyDeep,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Battery',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '${current.percent}%',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: AppColors.skyTint,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            statusText,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
