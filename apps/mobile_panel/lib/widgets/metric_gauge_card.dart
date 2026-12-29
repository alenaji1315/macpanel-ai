import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Circular arc gauge card for headline metrics such as CPU and Memory.
class MetricGaugeCard extends StatelessWidget {
  const MetricGaugeCard({
    super.key,
    required this.title,
    required this.icon,
    required this.percent,
    required this.subtitle,
    this.detail,
    this.accentStart = AppColors.skyLight,
    this.accentEnd = AppColors.skyDeep,
  });

  final String title;
  final IconData icon;
  final double percent;
  final String subtitle;
  final String? detail;
  final Color accentStart;
  final Color accentEnd;

  Color _statusAccent(double value) {
    if (value >= 85) return AppColors.danger;
    if (value >= 70) return AppColors.warning;
    return accentEnd;
  }

  @override
  Widget build(BuildContext context) {
    final clamped = percent.clamp(0.0, 100.0);
    final effectiveEnd = _statusAccent(clamped);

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
                child: Icon(icon, size: 17, color: AppColors.skyDeep),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: clamped),
              duration: const Duration(milliseconds: 550),
              curve: Curves.easeOutCubic,
              builder: (context, animatedValue, _) {
                return SizedBox(
                  width: 108,
                  height: 92,
                  child: CustomPaint(
                    painter: _ArcGaugePainter(
                      value: animatedValue / 100.0,
                      trackColor: AppColors.skyTint,
                      startColor: accentStart,
                      endColor: effectiveEnd,
                    ),
                    child: Align(
                      alignment: const Alignment(0, 0.2),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${animatedValue.round()}%',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                              letterSpacing: -0.6,
                            ),
                          ),
                          if (detail != null)
                            Text(
                              detail!,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _ArcGaugePainter extends CustomPainter {
  _ArcGaugePainter({
    required this.value,
    required this.trackColor,
    required this.startColor,
    required this.endColor,
  });

  final double value;
  final Color trackColor;
  final Color startColor;
  final Color endColor;

  @override
  void paint(Canvas canvas, Size size) {
    const startAngle = math.pi * 0.78;
    const sweepTotal = math.pi * 1.44;
    const strokeWidth = 10.5;

    final center = Offset(size.width / 2, size.height * 0.58);
    final radius = math.min(size.width, size.height) * 0.46;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, startAngle, sweepTotal, false, trackPaint);

    final progressSweep = sweepTotal * value.clamp(0.0, 1.0);
    if (progressSweep > 0.01) {
      final gradient = SweepGradient(
        startAngle: startAngle,
        endAngle: startAngle + sweepTotal,
        colors: [startColor, endColor],
      );

      final progressPaint = Paint()
        ..shader = gradient.createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(rect, startAngle, progressSweep, false, progressPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ArcGaugePainter oldDelegate) {
    return oldDelegate.value != value ||
        oldDelegate.endColor != endColor ||
        oldDelegate.startColor != startColor;
  }
}
