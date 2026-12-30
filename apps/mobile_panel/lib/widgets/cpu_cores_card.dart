import 'package:material_ui/material_ui.dart';

import '../models/system_metrics.dart';
import '../theme/app_theme.dart';

/// Displays per-core CPU utilization bars, load averages, and CPU/RAM trend sparkline.
class CpuCoresCard extends StatelessWidget {
  const CpuCoresCard({
    super.key,
    required this.cpu,
    required this.cpuHistory,
    required this.memoryHistory,
  });

  final CpuMetrics cpu;
  final List<double> cpuHistory;
  final List<double> memoryHistory;

  Color _barColor(double percent) {
    if (percent >= 85) return AppColors.danger;
    if (percent >= 70) return AppColors.warning;
    if (percent >= 45) return AppColors.skyPrimary;
    return AppColors.skyLight;
  }

  @override
  Widget build(BuildContext context) {
    final loadText = cpu.loadAvg.length >= 3
        ? '${cpu.loadAvg[0].toStringAsFixed(2)} · ${cpu.loadAvg[1].toStringAsFixed(2)} · ${cpu.loadAvg[2].toStringAsFixed(2)}'
        : '—';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.skyTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.grid_view_rounded,
                  size: 18,
                  color: AppColors.skyDeep,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'CPU Cores & Trends',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                '${cpu.perCore.length} cores',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.skyDeep,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 62,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < cpu.perCore.length; i++) ...[
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final pct = (cpu.perCore[i] / 100.0).clamp(0.06, 1.0);
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 350),
                                  width: double.infinity,
                                  height: constraints.maxHeight * pct,
                                  decoration: BoxDecoration(
                                    color: _barColor(cpu.perCore[i]),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${i + 1}',
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (i < cpu.perCore.length - 1) const SizedBox(width: 5),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 54,
            width: double.infinity,
            child: CustomPaint(
              painter: _PercentTrendPainter(
                cpuSeries: cpuHistory,
                memorySeries: memoryHistory,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const _MiniLegend(color: AppColors.skyDeep, label: 'CPU %'),
              const SizedBox(width: 12),
              const _MiniLegend(color: AppColors.skyLight, label: 'RAM %'),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Load: $loadText',
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniLegend extends StatelessWidget {
  const _MiniLegend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _PercentTrendPainter extends CustomPainter {
  _PercentTrendPainter({
    required this.cpuSeries,
    required this.memorySeries,
  });

  final List<double> cpuSeries;
  final List<double> memorySeries;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = AppColors.surfaceBorder.withValues(alpha: 0.6)
      ..strokeWidth = 1;

    canvas.drawLine(
      Offset(0, size.height * 0.5),
      Offset(size.width, size.height * 0.5),
      gridPaint,
    );
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      gridPaint,
    );

    _drawLine(canvas, size, memorySeries, AppColors.skyLight, 2.0);
    _drawLine(canvas, size, cpuSeries, AppColors.skyDeep, 2.4);
  }

  void _drawLine(
    Canvas canvas,
    Size size,
    List<double> values,
    Color color,
    double strokeWidth,
  ) {
    if (values.length < 2) return;
    final stepX = size.width / (values.length - 1);
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = i * stepX;
      final y = size.height - (values[i] / 100.0).clamp(0.0, 1.0) * size.height;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _PercentTrendPainter oldDelegate) {
    return oldDelegate.cpuSeries != cpuSeries ||
        oldDelegate.memorySeries != memorySeries;
  }
}
