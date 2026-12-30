import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'models/editor_shortcut.dart';

/// Browser-based editor view for adding, editing, removing, and exporting shortcuts.
class ShortcutsEditorView extends StatefulWidget {
  const ShortcutsEditorView({super.key, required this.onToast});

  final void Function(String message, {bool isError}) onToast;

  @override
  State<ShortcutsEditorView> createState() => _ShortcutsEditorViewState();
}

class _ShortcutsEditorViewState extends State<ShortcutsEditorView> {
  final List<EditorShortcut> _shortcuts = List.of(EditorShortcut.defaults());

  Future<void> _openEditorDialog({EditorShortcut? existing}) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final subCtrl = TextEditingController(text: existing?.subtitle ?? '');
    final paramCtrl = TextEditingController(
      text: (existing?.params['name'] ?? existing?.params['url'] ?? '')
          .toString(),
    );
    var action = existing?.action ?? 'app.open';
    var iconKey = existing?.iconKey ?? 'app';

    final result = await showDialog<EditorShortcut>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final needsName = action == 'app.open';
          final needsUrl = action == 'url.open';
          return AlertDialog(
            title: Text(existing == null ? 'Add Shortcut' : 'Edit Shortcut'),
            content: SizedBox(
              width: 400,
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
                      DropdownMenuItem(value: 'chrome.open_url', child: Text('Open URL in Chrome')),
                      DropdownMenuItem(value: 'url.open', child: Text('Open Website URL')),
                      DropdownMenuItem(value: 'app.open', child: Text('Open Mac App')),
                      DropdownMenuItem(value: 'system.lock', child: Text('Lock Screen')),
                      DropdownMenuItem(value: 'system.sleep', child: Text('Sleep Mac')),
                      DropdownMenuItem(value: 'system.screenshot', child: Text('Screenshot')),
                      DropdownMenuItem(value: 'system.dark_mode', child: Text('Toggle Dark Mode')),
                      DropdownMenuItem(value: 'volume.mute.toggle', child: Text('Mute / Unmute')),
                      DropdownMenuItem(value: 'media.play_pause', child: Text('Play / Pause')),
                      DropdownMenuItem(value: 'system.empty_trash', child: Text('Empty Trash')),
                      DropdownMenuItem(value: 'ui.insights', child: Text('AI Health Sheet')),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setDialogState(() {
                        action = v;
                        if (v == 'chrome.open_url') iconKey = 'youtube';
                        if (v == 'url.open') iconKey = 'web';
                        if (v == 'app.open') iconKey = 'app';
                        if (v == 'system.lock') iconKey = 'lock';
                        if (v == 'system.sleep') iconKey = 'sleep';
                        if (v == 'system.screenshot') iconKey = 'screenshot';
                        if (v == 'system.dark_mode') iconKey = 'dark_mode';
                        if (v == 'volume.mute.toggle') iconKey = 'mute';
                        if (v == 'media.play_pause') iconKey = 'play';
                        if (v == 'system.empty_trash') iconKey = 'trash';
                        if (v == 'ui.insights') iconKey = 'ai';
                      });
                    },
                  ),
                  if (needsName || needsUrl || action == 'chrome.open_url') ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: paramCtrl,
                      decoration: InputDecoration(
                        labelText: needsName ? 'App Name' : 'Website URL',
                        hintText: needsName ? 'e.g. Visual Studio Code' : 'https://youtube.com',
                        border: const OutlineInputBorder(),
                      ),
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
                  if ((needsUrl || action == 'chrome.open_url') && paramCtrl.text.trim().isNotEmpty) {
                    params['url'] = paramCtrl.text.trim();
                  }
                  Navigator.of(context).pop(
                    EditorShortcut(
                      id: existing?.id ?? 'sc_${DateTime.now().millisecondsSinceEpoch}',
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
      widget.onToast(existing == null ? 'Added "${result.title}".' : 'Updated "${result.title}".');
    }
  }

  Future<void> _exportJson() async {
    final jsonText = EditorShortcut.encodeList(_shortcuts);
    await Clipboard.setData(ClipboardData(text: jsonText));
    widget.onToast('Shortcuts JSON copied to clipboard (${_shortcuts.length} items).');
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
                        'Add, edit, or remove Mac shortcut keys for your Android control panel.',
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
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0284C7)),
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
                          color: const Color(0xFF0284C7).withValues(alpha: 0.08),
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
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: item.badgeColor,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Icon(item.icon, color: Colors.white, size: 19),
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: () => _openEditorDialog(existing: item),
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
                              item.subtitle.isNotEmpty ? item.subtitle : item.action,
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
