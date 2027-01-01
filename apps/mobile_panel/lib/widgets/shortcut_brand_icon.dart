import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Renders authentic vector brand badges for well-known apps/services
/// (YouTube, YouTube Music, Chrome, Spotify, VS Code), automatic website favicons
/// for any custom URL, and clean styled system icons.
class ShortcutBrandIcon extends StatelessWidget {
  const ShortcutBrandIcon({
    super.key,
    required this.iconKey,
    this.url,
    this.size = 40,
  });

  final String iconKey;
  final String? url;
  final double size;

  static String? extractHost(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) return null;
    final trimmed = rawUrl.trim();
    final withScheme = trimmed.contains('://') ? trimmed : 'https://$trimmed';
    final uri = Uri.tryParse(withScheme);
    final host = uri?.host.trim().toLowerCase() ?? '';
    if (host.isEmpty || !host.contains('.')) return null;
    return host.startsWith('www.') ? host.substring(4) : host;
  }

  static String? _brandKeyForHost(String host) {
    if (host == 'music.youtube.com') return 'youtube_music';
    if (host == 'youtube.com' || host == 'm.youtube.com' || host == 'youtu.be') {
      return 'youtube';
    }
    if (host == 'open.spotify.com' || host == 'spotify.com') return 'spotify';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final host = extractHost(url);
    if (host != null) {
      final matchedBrand = _brandKeyForHost(host);
      if (matchedBrand != null) {
        return _buildByKey(matchedBrand);
      }
      return _faviconBadge(host);
    }
    return _buildByKey(iconKey);
  }

  Widget _faviconBadge(String host) {
    final faviconUrl = 'https://www.google.com/s2/favicons?domain=$host&sz=128';
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * 0.30),
        border: Border.all(color: AppColors.surfaceBorder),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.16),
        child: Image.network(
          faviconUrl,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => Icon(
            Icons.public_rounded,
            color: AppColors.skyDeep,
            size: size * 0.54,
          ),
        ),
      ),
    );
  }

  Widget _buildByKey(String key) {
    return switch (key) {
      'youtube' => SizedBox(
          width: size,
          height: size,
          child: CustomPaint(painter: _YouTubeLogoPainter()),
        ),
      'youtube_music' => SizedBox(
          width: size,
          height: size,
          child: CustomPaint(painter: _YouTubeMusicLogoPainter()),
        ),
      'chrome' => SizedBox(
          width: size,
          height: size,
          child: CustomPaint(painter: _ChromeLogoPainter()),
        ),
      'spotify' => SizedBox(
          width: size,
          height: size,
          child: CustomPaint(painter: _SpotifyLogoPainter()),
        ),
      'vscode' => _solidBadge(
          colorA: const Color(0xFF007ACC),
          colorB: const Color(0xFF21A6F3),
          icon: Icons.code_rounded,
        ),
      'lock' => _solidBadge(
          colorA: const Color(0xFF0284C7),
          colorB: const Color(0xFF0369A1),
          icon: Icons.lock_rounded,
        ),
      'sleep' => _solidBadge(
          colorA: const Color(0xFF4F46E5),
          colorB: const Color(0xFF6366F1),
          icon: Icons.bedtime_rounded,
        ),
      'screenshot' => _solidBadge(
          colorA: const Color(0xFF0D9488),
          colorB: const Color(0xFF14B8A6),
          icon: Icons.screenshot_monitor_rounded,
        ),
      'dark_mode' => _solidBadge(
          colorA: const Color(0xFF334155),
          colorB: const Color(0xFF0F172A),
          icon: Icons.dark_mode_rounded,
        ),
      'mute' => _solidBadge(
          colorA: const Color(0xFFD97706),
          colorB: const Color(0xFFF59E0B),
          icon: Icons.volume_off_rounded,
        ),
      'trash' => _solidBadge(
          colorA: const Color(0xFFDC2626),
          colorB: const Color(0xFFEF4444),
          icon: Icons.delete_rounded,
        ),
      'play' => _solidBadge(
          colorA: AppColors.skyBright,
          colorB: AppColors.skyDeep,
          icon: Icons.play_arrow_rounded,
        ),
      'web' => _solidBadge(
          colorA: AppColors.skyBright,
          colorB: const Color(0xFF0284C7),
          icon: Icons.public_rounded,
        ),
      'ai' => _solidBadge(
          colorA: const Color(0xFF0EA5E9),
          colorB: const Color(0xFF2563EB),
          icon: Icons.auto_awesome_rounded,
        ),
      _ => _solidBadge(
          colorA: AppColors.skyLight,
          colorB: AppColors.skyPrimary,
          icon: Icons.bolt_rounded,
        ),
    };
  }

  Widget _solidBadge({
    required Color colorA,
    required Color colorB,
    required IconData icon,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colorA, colorB],
        ),
        borderRadius: BorderRadius.circular(size * 0.30),
      ),
      child: Icon(icon, color: Colors.white, size: size * 0.54),
    );
  }
}

class _YouTubeLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Rect.fromLTWH(0, h * 0.14, w, h * 0.72);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(h * 0.20));
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFFFF0000));

    final play = Path()
      ..moveTo(w * 0.40, h * 0.34)
      ..lineTo(w * 0.40, h * 0.66)
      ..lineTo(w * 0.68, h * 0.50)
      ..close();
    canvas.drawPath(play, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _YouTubeMusicLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.48;
    canvas.drawCircle(center, r, Paint()..color = const Color(0xFFFF0000));
    canvas.drawCircle(
      center,
      r * 0.62,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.055,
    );
    final play = Path()
      ..moveTo(center.dx - r * 0.18, center.dy - r * 0.28)
      ..lineTo(center.dx - r * 0.18, center.dy + r * 0.28)
      ..lineTo(center.dx + r * 0.30, center.dy)
      ..close();
    canvas.drawPath(play, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ChromeLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.48;
    final outer = Rect.fromCircle(center: center, radius: r);

    canvas.drawArc(
      outer,
      -math.pi * 0.85,
      math.pi * 0.72,
      true,
      Paint()..color = const Color(0xFFEA4335),
    );
    canvas.drawArc(
      outer,
      -math.pi * 0.13,
      math.pi * 0.66,
      true,
      Paint()..color = const Color(0xFFFBBC05),
    );
    canvas.drawArc(
      outer,
      math.pi * 0.53,
      math.pi * 0.62,
      true,
      Paint()..color = const Color(0xFF34A853),
    );
    canvas.drawCircle(center, r * 0.46, Paint()..color = Colors.white);
    canvas.drawCircle(
      center,
      r * 0.36,
      Paint()..color = const Color(0xFF4285F4),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SpotifyLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.48;
    canvas.drawCircle(center, r, Paint()..color = const Color(0xFF1DB954));

    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 3; i++) {
      final yOffset = (i - 1) * r * 0.25;
      final width = r * (0.58 - i * 0.10);
      stroke.strokeWidth = r * (0.14 - i * 0.02);
      final path = Path()
        ..moveTo(center.dx - width, center.dy + yOffset)
        ..quadraticBezierTo(
          center.dx,
          center.dy + yOffset - r * 0.16,
          center.dx + width,
          center.dy + yOffset + r * 0.03,
        );
      canvas.drawPath(path, stroke);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
