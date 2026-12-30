import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'models/editor_layout.dart';
import 'shortcuts_editor_view.dart';
import 'state/editor_controller.dart';

void main() {
  runApp(const MacPanelWebEditorApp());
}

abstract final class _SkyPalette {
  static const Color deep = Color(0xFF0369A1);
  static const Color primary = Color(0xFF0284C7);
  static const Color bright = Color(0xFF0EA5E9);
  static const Color light = Color(0xFF38BDF8);
  static const Color tint = Color(0xFFE0F2FE);
  static const Color border = Color(0xFFCDE5F8);
  static const Color textPrimary = Color(0xFF0C2A42);
  static const Color textSecondary = Color(0xFF4B6D88);

  static LinearGradient canvasBg(String theme) {
    return switch (theme) {
      'ice_breeze' => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF0F9FF), Color(0xFFE0F2FE), Color(0xFFBAE6FD)],
        ),
      'ocean_sky' => const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFCDE9FB), Color(0xFFE2F2FE), Color(0xFFAEDDF9)],
        ),
      _ => const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE6F4FE), Color(0xFFF3F9FE), Color(0xFFD8EEFC)],
        ),
    };
  }
}

class MacPanelWebEditorApp extends StatelessWidget {
  const MacPanelWebEditorApp({super.key, this.controller});

  final EditorController? controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MacPanel AI · Dashboard Editor',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _SkyPalette.bright,
          primary: _SkyPalette.primary,
          surface: Colors.white,
        ),
        scaffoldBackgroundColor: const Color(0xFFEFF7FD),
      ),
      home: EditorWorkspace(externalController: controller),
    );
  }
}

class EditorWorkspace extends StatefulWidget {
  const EditorWorkspace({super.key, this.externalController});

  final EditorController? externalController;

  @override
  State<EditorWorkspace> createState() => _EditorWorkspaceState();
}

class _EditorWorkspaceState extends State<EditorWorkspace> {
  late final EditorController _controller;
  late final bool _ownsController;
  final TextEditingController _titleController = TextEditingController();
  String? _lastSyncedWidgetId;
  int _activeTab = 0; // 0 = Layouts, 1 = Shortcuts

  @override
  void initState() {
    super.initState();
    _ownsController = widget.externalController == null;
    _controller = widget.externalController ?? EditorController();
  }

  @override
  void dispose() {
    _titleController.dispose();
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  void _toast(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? const Color(0xFFE11D48) : _SkyPalette.textPrimary,
          content: Text(msg),
        ),
      );
  }

  Future<void> _showNewLayoutDialog() async {
    final nameCtrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Dashboard Layout'),
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Layout Name',
            hintText: 'e.g. Desk Monitor Pro',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(nameCtrl.text),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    if (name != null) {
      _controller.createLayout(name);
      _toast('Created "${_controller.activeLayout.name}".');
    }
  }

  Future<void> _showExportDialog() async {
    final jsonText = _controller.activeLayout.toPrettyJson();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Export "${_controller.activeLayout.name}"'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: SelectableText(
              jsonText,
              style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: jsonText));
              if (context.mounted) Navigator.of(context).pop();
              _toast('Layout JSON copied — paste into Android app → Layouts → Import JSON.');
            },
            child: const Text('Copy JSON'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _showImportDialog() async {
    final inputCtrl = TextEditingController();
    final raw = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import Layout JSON'),
        content: SizedBox(
          width: 460,
          child: TextField(
            controller: inputCtrl,
            maxLines: 10,
            decoration: const InputDecoration(
              hintText: 'Paste JSON exported from MacPanel Android app...',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(inputCtrl.text),
            child: const Text('Import'),
          ),
        ],
      ),
    );
    inputCtrl.dispose();
    if (raw == null || raw.trim().isEmpty) return;
    try {
      final layout = _controller.importJson(raw);
      _toast('Imported "${layout.name}".');
    } catch (err) {
      _toast('Invalid JSON: $err', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final active = _controller.activeLayout;
        final selected = _controller.selectedWidget;
        if (selected?.id != _lastSyncedWidgetId) {
          _lastSyncedWidgetId = selected?.id;
          _titleController.text = selected?.title ?? '';
        }

        return Scaffold(
          body: Column(
            children: [
              _buildTopBar(active),
              Expanded(
                child: _activeTab == 1
                    ? ShortcutsEditorView(onToast: _toast)
                    : LayoutBuilder(
                        builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 900;
                    if (!wide) {
                      return ListView(
                        padding: const EdgeInsets.all(14),
                        children: [
                          _buildPalette(),
                          const SizedBox(height: 14),
                          SizedBox(
                            height: 540,
                            child: _buildCanvas(active),
                          ),
                          const SizedBox(height: 14),
                          _buildInspector(selected, active),
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(width: 268, child: _buildPalette()),
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: _SkyPalette.canvasBg(active.theme),
                            ),
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: SizedBox(
                                  width: 400,
                                  child: _buildCanvas(active),
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 300, child: _buildInspector(selected, active)),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTopBar(EditorLayout active) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _SkyPalette.border)),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_SkyPalette.light, _SkyPalette.deep],
                  ),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(Icons.view_quilt_rounded, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 10),
              const Text(
                'MacPanel Studio',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: _SkyPalette.textPrimary,
                ),
              ),
            ],
          ),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, icon: Icon(Icons.dashboard_outlined, size: 16), label: Text('Layouts')),
              ButtonSegment(value: 1, icon: Icon(Icons.grid_view_rounded, size: 16), label: Text('Shortcuts')),
            ],
            selected: {_activeTab},
            onSelectionChanged: (selection) {
              setState(() => _activeTab = selection.first);
            },
          ),
          DropdownButtonHideUnderline(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: _SkyPalette.tint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: DropdownButton<String>(
                value: active.layoutId,
                items: [
                  for (final l in _controller.layouts)
                    DropdownMenuItem(value: l.layoutId, child: Text(l.name)),
                ],
                onChanged: (id) {
                  if (id != null) _controller.selectLayout(id);
                },
              ),
            ),
          ),
          IconButton.filledTonal(
            onPressed: _showNewLayoutDialog,
            icon: const Icon(Icons.add_rounded, size: 19),
            tooltip: 'New Layout',
          ),
          if (_controller.layouts.length > 1)
            IconButton(
              onPressed: _controller.deleteActiveLayout,
              icon: const Icon(Icons.delete_outline_rounded, size: 19),
              tooltip: 'Delete Layout',
            ),
          OutlinedButton.icon(
            onPressed: _showImportDialog,
            icon: const Icon(Icons.download_rounded, size: 17),
            label: const Text('Import JSON'),
          ),
          FilledButton.icon(
            onPressed: _showExportDialog,
            style: FilledButton.styleFrom(backgroundColor: _SkyPalette.primary),
            icon: const Icon(Icons.upload_file_rounded, size: 17),
            label: const Text('Export JSON'),
          ),
        ],
      ),
    );
  }

  Widget _buildPalette() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: _SkyPalette.border)),
      ),
      child: ListView(
        shrinkWrap: true,
        children: [
          const Text(
            'Widget Palette',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: _SkyPalette.textPrimary,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'Drag onto the phone preview or tap + to add.',
            style: TextStyle(fontSize: 11.5, color: _SkyPalette.textSecondary),
          ),
          const SizedBox(height: 12),
          for (final type in EditorWidgetType.values) ...[
            Draggable<EditorWidgetType>(
              data: type,
              feedback: Material(
                elevation: 8,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 220,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: _SkyPalette.tint,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _SkyPalette.primary),
                  ),
                  child: Row(
                    children: [
                      Icon(type.icon, size: 18, color: _SkyPalette.deep),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          type.defaultTitle,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: _SkyPalette.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5FAFE),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _SkyPalette.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: _SkyPalette.tint,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(type.icon, size: 17, color: _SkyPalette.deep),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            type.defaultTitle,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: _SkyPalette.textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            type.description,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: _SkyPalette.textSecondary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => _controller.addWidget(type),
                      icon: const Icon(Icons.add_circle_outline_rounded, size: 19),
                      color: _SkyPalette.primary,
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Add ${type.defaultTitle}',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCanvas(EditorLayout active) {
    final ordered = List<EditorWidgetItem>.from(active.widgets)
      ..sort((a, b) => a.order.compareTo(b.order));

    return DragTarget<EditorWidgetType>(
      onAcceptWithDetails: (details) {
        _controller.addWidget(details.data);
        _toast('Added "${details.data.defaultTitle}".');
      },
      builder: (context, candidates, _) {
        final isHovering = candidates.isNotEmpty;
        return Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF3F9FE),
            borderRadius: BorderRadius.circular(34),
            border: Border.all(
              color: isHovering ? _SkyPalette.primary : _SkyPalette.deep,
              width: isHovering ? 4 : 6,
            ),
            boxShadow: [
              BoxShadow(
                color: _SkyPalette.deep.withValues(alpha: 0.16),
                blurRadius: 28,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                color: Colors.white.withValues(alpha: 0.85),
                child: Row(
                  children: [
                    const Icon(Icons.laptop_mac_rounded, color: _SkyPalette.deep, size: 18),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        active.name,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: _SkyPalette.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '${ordered.length} widgets',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _SkyPalette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ordered.isEmpty
                    ? const Center(
                        child: Text(
                          'Drag widgets here from the left palette',
                          style: TextStyle(color: _SkyPalette.textSecondary),
                        ),
                      )
                    : ReorderableListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: ordered.length,
                        onReorderItem: _controller.reorderWidgets,
                        itemBuilder: (context, index) {
                          final item = ordered[index];
                          final isSelected =
                              _controller.selectedWidget?.id == item.id;
                          return Container(
                            key: ValueKey(item.id),
                            margin: const EdgeInsets.only(bottom: 10),
                            child: Material(
                              color: item.visible
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(16),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () => _controller.selectWidget(item.id),
                                child: Container(
                                  height: 46.0 + item.h * 18.0,
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isSelected
                                          ? _SkyPalette.primary
                                          : _SkyPalette.border,
                                      width: isSelected ? 2 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      ReorderableDragStartListener(
                                        index: index,
                                        child: const Icon(
                                          Icons.drag_indicator_rounded,
                                          size: 18,
                                          color: _SkyPalette.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        width: 30,
                                        height: 30,
                                        decoration: BoxDecoration(
                                          color: _SkyPalette.tint,
                                          borderRadius: BorderRadius.circular(9),
                                        ),
                                        child: Icon(
                                          item.type.icon,
                                          size: 16,
                                          color: _SkyPalette.deep,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.title,
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w700,
                                                color: _SkyPalette.textPrimary,
                                                decoration: item.visible
                                                    ? null
                                                    : TextDecoration.lineThrough,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            Text(
                                              '${item.w}×${item.h} grid · ${item.visible ? 'Shown' : 'Hidden'}',
                                              style: const TextStyle(
                                                fontSize: 10.5,
                                                color: _SkyPalette.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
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
      },
    );
  }

  Widget _buildInspector(EditorWidgetItem? selected, EditorLayout active) {
    return Material(
      color: Colors.white,
      shape: const Border(left: BorderSide(color: _SkyPalette.border)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: ListView(
        shrinkWrap: true,
        children: [
          const Text(
            'Inspector',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: _SkyPalette.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Sky Theme',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _SkyPalette.textSecondary),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final t in const [
                ('sky_light', 'Sky Light'),
                ('ice_breeze', 'Ice Breeze'),
                ('ocean_sky', 'Ocean Sky'),
              ])
                ChoiceChip(
                  label: Text(t.$2, style: const TextStyle(fontSize: 11.5)),
                  selected: active.theme == t.$1,
                  selectedColor: _SkyPalette.tint,
                  onSelected: (_) => _controller.setTheme(t.$1),
                ),
            ],
          ),
          const Divider(height: 24),
          if (selected == null)
            const Text(
              'Click any widget on the phone canvas to customize it.',
              style: TextStyle(color: _SkyPalette.textSecondary, fontSize: 12.5),
            )
          else ...[
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Widget Title',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (value) => _controller.updateSelected(title: value),
            ),
            const SizedBox(height: 10),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Visible on Dashboard', style: TextStyle(fontSize: 13)),
              value: selected.visible,
              activeThumbColor: _SkyPalette.deep,
              onChanged: (value) => _controller.updateSelected(visible: value),
            ),
            const SizedBox(height: 8),
            Text(
              'Width: ${selected.w} / 4 cols',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            Slider(
              value: selected.w.toDouble(),
              min: 1,
              max: 4,
              divisions: 3,
              onChanged: (v) => _controller.updateSelected(w: v.round()),
            ),
            Text(
              'Height: ${selected.h} / 3 rows',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            Slider(
              value: selected.h.toDouble(),
              min: 1,
              max: 3,
              divisions: 2,
              onChanged: (v) => _controller.updateSelected(h: v.round()),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _controller.removeWidget(selected.id),
              icon: const Icon(Icons.delete_outline_rounded, size: 17),
              label: const Text('Remove Widget'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFE11D48),
              ),
            ),
          ],
          const Divider(height: 24),
          const Text(
            'Layout JSON Preview',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _SkyPalette.textSecondary),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F9FE),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _SkyPalette.border),
            ),
            child: Text(
              active.toPrettyJson(),
              maxLines: 14,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10, fontFamily: 'monospace'),
            ),
          ),
        ],
      ),
      ),
    );
  }
}
