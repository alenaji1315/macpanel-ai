import 'dart:convert';

import 'package:material_ui/material_ui.dart';

/// Shared shortcut model for the Flutter Web Shortcuts Editor.
class EditorShortcut {
  const EditorShortcut({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.iconKey,
    required this.action,
    this.params = const {},
  });

  factory EditorShortcut.fromJson(Map<String, dynamic> json) {
    return EditorShortcut(
      id: json['id'] as String? ?? 'sc_${DateTime.now().microsecondsSinceEpoch}',
      title: json['title'] as String? ?? 'Shortcut',
      subtitle: json['subtitle'] as String? ?? '',
      iconKey: json['icon'] as String? ?? 'bolt',
      action: json['action'] as String? ?? 'app.open',
      params: (json['params'] as Map<String, dynamic>? ?? const {}),
    );
  }

  final String id;
  final String title;
  final String subtitle;
  final String iconKey;
  final String action;
  final Map<String, dynamic> params;

  IconData get icon => switch (iconKey) {
        'youtube' => Icons.smart_display_rounded,
        'youtube_music' => Icons.music_note_rounded,
        'chrome' => Icons.public_rounded,
        'spotify' => Icons.graphic_eq_rounded,
        'vscode' => Icons.code_rounded,
        'lock' => Icons.lock_outline_rounded,
        'sleep' => Icons.bedtime_outlined,
        'screenshot' => Icons.screenshot_monitor_rounded,
        'dark_mode' => Icons.dark_mode_outlined,
        'mute' => Icons.volume_off_rounded,
        'trash' => Icons.delete_outline_rounded,
        'play' => Icons.play_arrow_rounded,
        'app' => Icons.apps_rounded,
        'web' => Icons.language_rounded,
        'ai' => Icons.auto_awesome_rounded,
        _ => Icons.bolt_rounded,
      };

  Color get badgeColor => switch (iconKey) {
        'youtube' => const Color(0xFFFF0000),
        'youtube_music' => const Color(0xFFE50914),
        'chrome' => const Color(0xFF4285F4),
        'spotify' => const Color(0xFF1DB954),
        'vscode' => const Color(0xFF007ACC),
        'dark_mode' => const Color(0xFF1E293B),
        'trash' => const Color(0xFFDC2626),
        'mute' => const Color(0xFFD97706),
        _ => const Color(0xFF0284C7),
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'icon': iconKey,
        'action': action,
        'params': params,
      };

  static List<EditorShortcut> defaults() => const [
        EditorShortcut(
          id: 'sc_yt',
          title: 'YouTube',
          subtitle: 'Open in Chrome',
          iconKey: 'youtube',
          action: 'chrome.open_url',
          params: {'url': 'https://youtube.com'},
        ),
        EditorShortcut(
          id: 'sc_ytm',
          title: 'YT Music',
          subtitle: 'Open in Chrome',
          iconKey: 'youtube_music',
          action: 'chrome.open_url',
          params: {'url': 'https://music.youtube.com'},
        ),
        EditorShortcut(
          id: 'sc_chrome',
          title: 'Chrome',
          subtitle: 'Launch browser',
          iconKey: 'chrome',
          action: 'app.open',
          params: {'name': 'Google Chrome'},
        ),
        EditorShortcut(
          id: 'sc_spotify',
          title: 'Spotify',
          subtitle: 'Launch app',
          iconKey: 'spotify',
          action: 'app.open',
          params: {'name': 'Spotify'},
        ),
        EditorShortcut(
          id: 'sc_lock',
          title: 'Lock Screen',
          subtitle: 'Ctrl + Cmd + Q',
          iconKey: 'lock',
          action: 'system.lock',
        ),
        EditorShortcut(
          id: 'sc_shot',
          title: 'Screenshot',
          subtitle: 'Save to Desktop',
          iconKey: 'screenshot',
          action: 'system.screenshot',
        ),
        EditorShortcut(
          id: 'sc_dark',
          title: 'Dark Mode',
          subtitle: 'Toggle theme',
          iconKey: 'dark_mode',
          action: 'system.dark_mode',
        ),
        EditorShortcut(
          id: 'sc_mute',
          title: 'Mute Mac',
          subtitle: 'Toggle silence',
          iconKey: 'mute',
          action: 'volume.mute.toggle',
        ),
      ];

  static String encodeList(List<EditorShortcut> items) =>
      const JsonEncoder.withIndent('  ')
          .convert([for (final s in items) s.toJson()]);
}
