import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'models/editor_shortcut.dart';

/// Browser-based editor view for adding, editing, removing, and exporting shortcuts.
/// Automatically previews the real website logo/favicon for any URL shortcut.
class ShortcutsEditorView extends StatefulWidget {
  const ShortcutsEditorView({super.key, required this.onToast});

  final void Function(String message, {bool isError}) onToast;

  @override
  State<ShortcutsEditorView> createState() => _ShortcutsEditorViewState();
}

class _ShortcutsEditorViewState extends State<ShortcutsEditorView> {
  final List<EditorShortcut> _shortcuts = List.of(EditorShortcut.defaults());

  static String? _extractHost(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) return null;
    final trimmed = rawUrl.trim();
    final withScheme = trimmed.contains('://') ? trimmed : 'https://$trimmed';
    final uri = Uri.tryParse(withScheme);
    final host = uri?.host.trim().toLowerCase() ?? '';
    if (host.isEmpty || !host.contains('.')) return null;
    return host.startsWith('www.') ? host.substring(4) : host;
  }

  Widget _buildShortcutBadge(EditorShortcut item) {
    final host = _extractHost(item.params['url'] as String?);
    if (host != null &&
        host != 'youtube.com' &&
        host != 'music.youtube.com' &&
        host != 'open.spotify.com') {
      final faviconUrl = 'https://www.google.com/s2/favicons?domain=$host&sz=128';
      return Container(
        width: 38,
        height: 38,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: const Color(0xFFCDE5F8)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Image.network(
            faviconUrl,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Icon(
              Icons.public_rounded,
              color: Color(0xFF0369A1),
              size: 19,
            ),
          ),
        ),
      );
    }
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: item.badgeColor,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(item.icon, color: Colors.white, size: 19),
    );
  }

  Future<void> _openEditorDialog({EditorShortcut? existing}) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final subCtrl = TextEditingController(text: existing?.subtitle ?? '');
    final paramCtrl = TextEditingController(
      text: (existing?.params['name'] ?? existing?.params['url'] ?? '')
          .toString(),
    );
    var action = existing?.action ?? 'chrome.open_url';
    var iconKey = existing?.iconKey ?? 'web';

    final result = await showDialog<EditorShortcut>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final needsName = action == 'app.open';
          final needsUrl =
              action == 'url.open' || action == 'chrome.open_url';
          return AlertDialog(
            title: Text(existing == null ? 'Add Shortcut' : 'Edit Shortcut'),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Shortcut Title',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: subCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Subtitle',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: action,
                    decoration: const InputDecoration(
                      labelText: 'Mac Action',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'chrome.open_url',
                        child: Text('Open URL in Chrome'),
                      ),
                      DropdownMenuItem(
                        value: 'url.open',
                        child: Text('Open Website URL'),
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
                      DropdownMenuItem(
                        value: 'ui.insights',
                        child: Text('AI Health Sheet'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setDialogState(() {
                        action = v;
                        if (v == 'chrome.open_url' || v == 'url.open') {
                          iconKey = 'web';
                        } else if (v == 'app.open') {
                          iconKey = 'app';
                        } else if (v == 'system.lock') {
                          iconKey = 'lock';
                        } else if (v == 'system.sleep') {
                          iconKey = 'sleep';
                        } else if (v == 'system.screenshot') {
                          iconKey = 'screenshot';
                        } else if (v == 'system.dark_mode') {
                          iconKey = 'dark_mode';
                        } else if (v == 'volume.mute.toggle') {
                          iconKey = 'mute';
                        } else if (v == 'media.play_pause') {
                          iconKey = 'play';
                        } else if (v == 'system.empty_trash') {
                          iconKey = 'trash';
                        } else if (v == 'ui.insights') {
                          iconKey = 'ai';
                        }
                      });
                    },
                  ),
                  if (needsName || needsUrl) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (needsUrl) ...[
                          _buildShortcutBadge(
                            EditorShortcut(
                              id: 'preview',
                              title: '',
                              subtitle: '',
                              iconKey: iconKey,
                              action: action,
                              params: {'url': paramCtrl.text.trim()},
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: TextField(
                            controller: paramCtrl,
                            onChanged: (_) => setDialogState(() {}),
                            decoration: InputDecoration(
                              labelText: needsName ? 'App Name' : 'Website URL',
                              hintText: needsName
                                  ? 'e.g. Visual Studio Code'
                                  : 'https://github.com',
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            actions: [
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
                    EditorShortcut(
                      id: existing?.id ??
                          'sc_${DateTime.now().millisecondsSinceEpoch}',
                      title: title,
                      subtitle: subCtrl.text.trim(),
                      iconKey: iconKey,
                      action: action,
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

    if (result != null) {
      setState(() {
        final idx = _shortcuts.indexWhere((s) => s.id == result.id);
        if (idx != -1) {
          _shortcuts[idx] = result;
        } else {
          _shortcuts.add(result);
        }
      });
      widget.onToast(
        existing == null
            ? 'Added "${result.title}".'
            : 'Updated "${result.title}".',
      );
    }
  }

  Future<void> _exportJson() async {
    final jsonText = EditorShortcut.encodeList(_shortcuts);
    await Clipboard.setData(ClipboardData(text: jsonText));
    widget.onToast(
      'Shortcuts JSON copied to clipboard (${_shortcuts.length} items).',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE6F4FE), Color(0xFFF3F9FE), Color(0xFFD8EEFC)],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Shortcuts Editor',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0C2A42),
                        ),
                      ),
                      Text(
                        'Add, edit, or remove Mac shortcut keys. Any URL automatically uses its website logo.',
                        style: TextStyle(fontSize: 13, color: Color(0xFF4B6D88)),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _exportJson,
                  icon: const Icon(Icons.copy_rounded, size: 17),
                  label: const Text('Copy JSON'),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: () => _openEditorDialog(),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0284C7),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add Shortcut'),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Expanded(
              child: GridView.builder(
                itemCount: _shortcuts.length,
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 260,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  mainAxisExtent: 126,
                ),
                itemBuilder: (context, index) {
                  final item = _shortcuts[index];
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFCDE5F8)),
                      boxShadow: [
                        BoxShadow(
                          color:
                              const Color(0xFF0284C7).withValues(alpha: 0.08),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            _buildShortcutBadge(item),
                            const Spacer(),
                            IconButton(
                              onPressed: () =>
                                  _openEditorDialog(existing: item),
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              tooltip: 'Edit',
                              visualDensity: VisualDensity.compact,
                            ),
                            IconButton(
                              onPressed: () {
                                setState(() => _shortcuts.removeAt(index));
                                widget.onToast('Removed "${item.title}".');
                              },
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: Color(0xFFE11D48),
                              ),
                              tooltip: 'Remove',
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0C2A42),
                              ),
                            ),
                            Text(
                              item.subtitle.isNotEmpty
                                  ? item.subtitle
                                  : item.action,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF4B6D88),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
