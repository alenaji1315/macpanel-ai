import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/system_metrics.dart';
import '../theme/app_theme.dart';

/// Live dual-series sparkline card for network download and upload throughput.
class NetworkChartCard extends StatelessWidget {
  const NetworkChartCard({
    super.key,
    required this.current,
    required this.downloadHistory,
    required this.uploadHistory,
  });

  final NetworkMetrics current;
  final List<double> downloadHistory;
  final List<double> uploadHistory;

  @override
  Widget build(BuildContext context) {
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
                  Icons.wifi_rounded,
                  size: 18,
                  color: AppColors.skyDeep,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Network Activity',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              _SpeedPill(
                icon: Icons.arrow_downward_rounded,
                label: NetworkMetrics.formatRate(current.downloadBps),
                color: AppColors.download,
              ),
              const SizedBox(width: 8),
              _SpeedPill(
                icon: Icons.arrow_upward_rounded,
                label: NetworkMetrics.formatRate(current.uploadBps),
                color: AppColors.upload,
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 92,
            width: double.infinity,
            child: CustomPaint(
              painter: _SparklinePainter(
                downloadSeries: downloadHistory,
                uploadSeries: uploadHistory,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Row(
            children: [
              _LegendDot(color: AppColors.download, label: 'Download'),
              SizedBox(width: 16),
              _LegendDot(color: AppColors.upload, label: 'Upload'),
              Spacer(),
              Text(
                'Last 30 sec',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SpeedPill extends StatelessWidget {
  const _SpeedPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.skyTint.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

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
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({
    required this.downloadSeries,
    required this.uploadSeries,
  });

  final List<double> downloadSeries;
  final List<double> uploadSeries;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = AppColors.surfaceBorder.withValues(alpha: 0.65)
      ..strokeWidth = 1;

    for (var i = 1; i <= 3; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (downloadSeries.length < 2) return;

    double maxVal = 1024 * 1024;
    for (final v in downloadSeries) {
      maxVal = math.max(maxVal, v);
    }
    for (final v in uploadSeries) {
      maxVal = math.max(maxVal, v);
    }
    maxVal *= 1.15;

    _drawSeries(
      canvas,
      size,
      downloadSeries,
      maxVal,
      AppColors.download,
      fillAlpha: 0.16,
      strokeWidth: 2.5,
    );
    _drawSeries(
      canvas,
      size,
      uploadSeries,
      maxVal,
      AppColors.upload,
      fillAlpha: 0.08,
      strokeWidth: 2.0,
    );
  }

  void _drawSeries(
    Canvas canvas,
    Size size,
    List<double> values,
    double maxVal,
    Color color, {
    required double fillAlpha,
    required double strokeWidth,
  }) {
    final stepX = size.width / (values.length - 1);
    final points = <Offset>[
      for (var i = 0; i < values.length; i++)
        Offset(
          i * stepX,
          size.height - (values[i] / maxVal).clamp(0.0, 1.0) * size.height,
        ),
    ];

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final curr = points[i];
      final midX = (prev.dx + curr.dx) / 2;
      path.cubicTo(midX, prev.dy, midX, curr.dy, curr.dx, curr.dy);
    }

    final fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: fillAlpha),
          color.withValues(alpha: 0.0),
        ],
      ).createShader(Offset.zero & size);

    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, linePaint);

    final last = points.last;
    canvas.drawCircle(last, 4.2, Paint()..color = Colors.white);
    canvas.drawCircle(last, 2.8, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.downloadSeries != downloadSeries ||
        oldDelegate.uploadSeries != uploadSeries;
  }
}
