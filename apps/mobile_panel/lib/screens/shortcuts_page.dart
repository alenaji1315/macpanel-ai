import 'package:material_ui/material_ui.dart';

import '../models/shortcut_item.dart';
import '../services/agent_client.dart';
import '../theme/app_theme.dart';
import '../widgets/shortcut_brand_icon.dart';

/// Slide 6: Dynamic Stream Deck-style shortcut keys grid with real brand symbols.
class ShortcutsPage extends StatelessWidget {
  const ShortcutsPage({
    super.key,
    required this.agent,
    required this.onAction,
  });

  final AgentClient agent;
  final void Function(String action, String label, Map<String, dynamic> params)
      onAction;

  static const List<(String, String)> _iconOptions = [
    ('web', 'Auto Website Logo'),
    ('youtube', 'YouTube'),
    ('youtube_music', 'YT Music'),
    ('chrome', 'Chrome'),
    ('spotify', 'Spotify'),
    ('vscode', 'VS Code'),
    ('lock', 'Lock'),
    ('sleep', 'Sleep'),
    ('screenshot', 'Screenshot'),
    ('dark_mode', 'Dark Mode'),
    ('mute', 'Mute'),
    ('trash', 'Trash'),
  ];

  Future<void> _showAddOrEditDialog(
    BuildContext context, {
    ShortcutItem? existing,
  }) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final subCtrl = TextEditingController(text: existing?.subtitle ?? '');
    final paramCtrl = TextEditingController(
      text: (existing?.params['name'] ?? existing?.params['url'] ?? '')
          .toString(),
    );
    var selectedAction = existing?.action ?? 'chrome.open_url';
    var selectedIcon = existing?.iconKey ?? 'youtube';

    final saved = await showDialog<ShortcutItem>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final needsName = selectedAction == 'app.open';
          final needsUrl =
              selectedAction == 'url.open' || selectedAction == 'chrome.open_url';
          return AlertDialog(
            title: Text(existing == null ? 'Add Shortcut' : 'Edit Shortcut'),
            content: SizedBox(
              width: 380,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(labelText: 'Title'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: subCtrl,
                      decoration: const InputDecoration(labelText: 'Subtitle'),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: selectedIcon,
                      decoration: const InputDecoration(labelText: 'Icon'),
                      items: [
                        for (final opt in _iconOptions)
                          DropdownMenuItem(
                            value: opt.$1,
                            child: Row(
                              children: [
                                ShortcutBrandIcon(iconKey: opt.$1, size: 22),
                                const SizedBox(width: 8),
                                Text(opt.$2),
                              ],
                            ),
                          ),
                      ],
                      onChanged: (v) {
                        if (v != null) setDialogState(() => selectedIcon = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: selectedAction,
                      decoration: const InputDecoration(labelText: 'Action'),
                      items: const [
                        DropdownMenuItem(
                          value: 'chrome.open_url',
                          child: Text('Open URL in Chrome'),
                        ),
                        DropdownMenuItem(
                          value: 'url.open',
                          child: Text('Open URL (Default)'),
                        ),
                        DropdownMenuItem(
                          value: 'app.open',
                          child: Text('Open Mac App'),
                        ),
                        DropdownMenuItem(
                          value: 'system.lock',
                          child: Text('Lock Screen'),
                        ),
                        DropdownMenuItem(
                          value: 'system.sleep',
                          child: Text('Sleep Mac'),
                        ),
                        DropdownMenuItem(
                          value: 'system.screenshot',
                          child: Text('Screenshot'),
                        ),
                        DropdownMenuItem(
                          value: 'system.dark_mode',
                          child: Text('Toggle Dark Mode'),
                        ),
                        DropdownMenuItem(
                          value: 'volume.mute.toggle',
                          child: Text('Mute / Unmute'),
                        ),
                        DropdownMenuItem(
                          value: 'media.play_pause',
                          child: Text('Play / Pause'),
                        ),
                        DropdownMenuItem(
                          value: 'system.empty_trash',
                          child: Text('Empty Trash'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          setDialogState(() => selectedAction = v);
                        }
                      },
                    ),
                    if (needsName || needsUrl) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          if (needsUrl) ...[
                            ShortcutBrandIcon(
                              iconKey: selectedIcon,
                              url: paramCtrl.text.trim(),
                              size: 42,
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: TextField(
                              controller: paramCtrl,
                              onChanged: (_) {
                                if (needsUrl) setDialogState(() {});
                              },
                              decoration: InputDecoration(
                                labelText: needsName ? 'App Name' : 'Website URL',
                                hintText: needsName
                                    ? 'e.g. Google Chrome'
                                    : 'https://github.com',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              if (existing != null)
                TextButton(
                  onPressed: () {
                    final list = agent.shortcuts
                        .where((s) => s.id != existing.id)
                        .toList();
                    agent.saveShortcuts(list);
                    Navigator.of(context).pop();
                  },
                  style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                  child: const Text('Remove'),
                ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  final title = titleCtrl.text.trim();
                  if (title.isEmpty) return;
                  final params = <String, dynamic>{};
                  if (needsName && paramCtrl.text.trim().isNotEmpty) {
                    params['name'] = paramCtrl.text.trim();
                  }
                  if (needsUrl && paramCtrl.text.trim().isNotEmpty) {
                    params['url'] = paramCtrl.text.trim();
                  }
                  Navigator.of(context).pop(
                    ShortcutItem(
                      id: existing?.id ??
                          'sc_${DateTime.now().millisecondsSinceEpoch}',
                      title: title,
                      subtitle: subCtrl.text.trim(),
                      iconKey: selectedIcon,
                      action: selectedAction,
                      params: params,
                    ),
                  );
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
    titleCtrl.dispose();
    subCtrl.dispose();
    paramCtrl.dispose();

    if (saved != null) {
      final list = List<ShortcutItem>.from(agent.shortcuts);
      final idx = list.indexWhere((s) => s.id == saved.id);
      if (idx != -1) {
        list[idx] = saved;
      } else {
        list.add(saved);
      }
      agent.saveShortcuts(list);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = agent.shortcuts;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Shortcut Keys',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  agent.isConnected
                      ? 'Tap to run · long-press to edit'
                      : 'Not connected — tap Connect on Slide 1',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              IconButton.filledTonal(
                onPressed: () => _showAddOrEditDialog(context),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.skyDeep,
                ),
                icon: const Icon(Icons.add_rounded, size: 20),
                tooltip: 'Add Shortcut',
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: GridView.builder(
              itemCount: items.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.35,
              ),
              itemBuilder: (context, index) {
                final item = items[index];
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => onAction(item.action, item.title, item.params),
                    onLongPress: () =>
                        _showAddOrEditDialog(context, existing: item),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: AppTheme.cardDecoration(radius: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          ShortcutBrandIcon(
                            iconKey: item.iconKey,
                            url: item.params['url'] as String?,
                            size: 40,
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (item.subtitle.isNotEmpty)
                                Text(
                                  item.subtitle,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
