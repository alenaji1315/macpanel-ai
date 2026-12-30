/// Shared customizable shortcut model synced between MacPanel Android and Web Editor.
class ShortcutItem {
  const ShortcutItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.iconKey,
    required this.action,
    this.params = const {},
  });

  factory ShortcutItem.fromJson(Map<String, dynamic> json) {
    return ShortcutItem(
      id: json['id'] as String? ?? 'sc_${DateTime.now().microsecondsSinceEpoch}',
      title: json['title'] as String? ?? 'Shortcut',
      subtitle: json['subtitle'] as String? ?? '',
      iconKey: json['icon'] as String? ?? 'bolt',
      action: json['action'] as String? ?? 'system.lock',
      params: (json['params'] as Map<String, dynamic>? ?? const {}),
    );
  }

  final String id;
  final String title;
  final String subtitle;
  final String iconKey;
  final String action;
  final Map<String, dynamic> params;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'subtitle': subtitle,
      'icon': iconKey,
      'action': action,
      'params': params,
    };
  }

  ShortcutItem copyWith({
    String? title,
    String? subtitle,
    String? iconKey,
    String? action,
    Map<String, dynamic>? params,
  }) {
    return ShortcutItem(
      id: id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      iconKey: iconKey ?? this.iconKey,
      action: action ?? this.action,
      params: params ?? this.params,
    );
  }

  static List<ShortcutItem> defaults() {
    return const [
      ShortcutItem(
        id: 'sc_yt',
        title: 'YouTube',
        subtitle: 'Open in Chrome',
        iconKey: 'youtube',
        action: 'chrome.open_url',
        params: {'url': 'https://youtube.com'},
      ),
      ShortcutItem(
        id: 'sc_ytm',
        title: 'YT Music',
        subtitle: 'Open in Chrome',
        iconKey: 'youtube_music',
        action: 'chrome.open_url',
        params: {'url': 'https://music.youtube.com'},
      ),
      ShortcutItem(
        id: 'sc_chrome',
        title: 'Chrome',
        subtitle: 'Launch browser',
        iconKey: 'chrome',
        action: 'app.open',
        params: {'name': 'Google Chrome'},
      ),
      ShortcutItem(
        id: 'sc_spotify',
        title: 'Spotify',
        subtitle: 'Launch app',
        iconKey: 'spotify',
        action: 'app.open',
        params: {'name': 'Spotify'},
      ),
      ShortcutItem(
        id: 'sc_lock',
        title: 'Lock Screen',
        subtitle: 'Ctrl + Cmd + Q',
        iconKey: 'lock',
        action: 'system.lock',
      ),
      ShortcutItem(
        id: 'sc_shot',
        title: 'Screenshot',
        subtitle: 'Save to Desktop',
        iconKey: 'screenshot',
        action: 'system.screenshot',
      ),
      ShortcutItem(
        id: 'sc_dark',
        title: 'Dark Mode',
        subtitle: 'Toggle theme',
        iconKey: 'dark_mode',
        action: 'system.dark_mode',
      ),
      ShortcutItem(
        id: 'sc_mute',
        title: 'Mute Mac',
        subtitle: 'Toggle silence',
        iconKey: 'mute',
        action: 'volume.mute.toggle',
      ),
    ];
  }
}
