import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/agent_client.dart';
import '../services/layout_store.dart';
import '../theme/app_theme.dart';
import '../widgets/connection_header.dart';

/// Slide 1: Full-landscape sky-blue Wallpaper & Clock desk display.
class WallpaperPage extends StatefulWidget {
  const WallpaperPage({
    super.key,
    required this.agent,
    required this.layoutStore,
    required this.onOpenPairing,
    required this.onOpenLayouts,
    required this.onOpenInsights,
    required this.onSwipeNext,
  });

  final AgentClient agent;
  final LayoutStore layoutStore;
  final VoidCallback onOpenPairing;
  final VoidCallback onOpenLayouts;
  final VoidCallback onOpenInsights;
  final VoidCallback onSwipeNext;

  @override
  State<WallpaperPage> createState() => _WallpaperPageState();
}

class _WallpaperPageState extends State<WallpaperPage> {
  Timer? _clockTimer;
  DateTime _now = DateTime.now();

  static const List<String> _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const List<(String, String, Color)> _wallpapers = [
    ('sky_light', 'Sky', Color(0xFF38BDF8)),
    ('ice_breeze', 'Ice', Color(0xFFBAE6FD)),
    ('ocean_sky', 'Ocean', Color(0xFF0284C7)),
  ];

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  String _formatTime(DateTime dt) {
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour12:$minute';
  }

  String _formatAmPm(DateTime dt) => dt.hour >= 12 ? 'PM' : 'AM';

  String _formatDate(DateTime dt) {
    final weekday = _weekdays[(dt.weekday - 1).clamp(0, 6)];
    final month = _months[(dt.month - 1).clamp(0, 11)];
    return '$weekday, ${dt.day} $month';
  }

  @override
  Widget build(BuildContext context) {
    final metrics = widget.agent.metrics;
    final activeTheme = widget.layoutStore.activeTheme;

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          top: -90,
          right: -40,
          child: Container(
            width: 300,
            height: 300,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  Colors.white.withValues(alpha: 0.72),
                  AppColors.skySoft.withValues(alpha: 0.16),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -80,
          left: -70,
          child: Container(
            width: 320,
            height: 320,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.skyLight.withValues(alpha: 0.34),
                  AppColors.skyTint.withValues(alpha: 0.08),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 12),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: ConnectionHeader(
                      macName: widget.agent.macName,
                      status: widget.agent.status,
                      isStreaming: widget.agent.isStreaming,
                      onTapBadge: widget.onOpenPairing,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    onPressed: widget.onOpenLayouts,
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.85),
                      foregroundColor: AppColors.skyDeep,
                    ),
                    icon: const Icon(Icons.view_quilt_outlined, size: 20),
                    tooltip: 'Customize Layouts',
                  ),
                ],
              ),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Left: Hero clock & date
                    Expanded(
                      flex: 6,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  _formatTime(_now),
                                  style: const TextStyle(
                                    fontSize: 96,
                                    fontWeight: FontWeight.w800,
                                    height: 0.95,
                                    color: AppColors.textPrimary,
                                    letterSpacing: -3.5,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _formatAmPm(_now),
                                  style: const TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.skyDeep,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _formatDate(_now),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 18),
                    // Right: Quick stats, wallpaper selector & swipe cue
                    Expanded(
                      flex: 5,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Wrap(
                            alignment: WrapAlignment.end,
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _WallpaperPill(
                                icon: Icons.memory_rounded,
                                label: 'CPU ${metrics.cpu.percent.round()}%',
                                onTap: widget.onSwipeNext,
                              ),
                              _WallpaperPill(
                                icon: Icons.videogame_asset_outlined,
                                label: metrics.gpu != null
                                    ? 'GPU ${metrics.gpu!.percent.round()}%'
                                    : 'GPU —',
                                onTap: widget.onSwipeNext,
                              ),
                              _WallpaperPill(
                                icon: Icons.developer_board_rounded,
                                label: 'RAM ${metrics.memory.percent.round()}%',
                                onTap: widget.onSwipeNext,
                              ),
                              _WallpaperPill(
                                icon: Icons.auto_awesome_rounded,
                                label:
                                    'Health ${widget.agent.insights.healthScore}',
                                onTap: widget.onOpenInsights,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: AppTheme.cardDecoration(radius: 22),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.wallpaper_rounded,
                                  size: 15,
                                  color: AppColors.skyDeep,
                                ),
                                const SizedBox(width: 6),
                                for (final wp in _wallpapers)
                                  InkWell(
                                    onTap: () =>
                                        widget.layoutStore.setTheme(wp.$1),
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: activeTheme == wp.$1
                                            ? AppColors.skyTint
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 10,
                                            height: 10,
                                            decoration: BoxDecoration(
                                              color: wp.$3,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: Colors.white,
                                                width: 1.4,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            wp.$2,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: activeTheme == wp.$1
                                                  ? FontWeight.w800
                                                  : FontWeight.w600,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          InkWell(
                            onTap: widget.onSwipeNext,
                            borderRadius: BorderRadius.circular(18),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      'Swipe for stats',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.skyDeep,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 4),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 16,
                                    color: AppColors.skyDeep,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WallpaperPill extends StatelessWidget {
  const _WallpaperPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.88),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.surfaceBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: AppColors.skyDeep),
              const SizedBox(width: 5),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
