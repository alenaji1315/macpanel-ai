import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/dashboard_layout.dart';
import '../services/agent_client.dart';
import '../services/layout_store.dart';
import '../theme/app_theme.dart';

/// Interactive customizable layouts & widget ordering screen (Step 7).
class LayoutsScreen extends StatelessWidget {
  const LayoutsScreen({
    super.key,
    required this.layoutStore,
    required this.agent,
    required this.onFeedback,
  });

  final LayoutStore layoutStore;
  final AgentClient agent;
  final void Function(String message, {bool isError}) onFeedback;

  static const List<(String, String)> _themeOptions = [
    ('sky_light', 'Sky Light'),
    ('ice_breeze', 'Ice Breeze'),
    ('ocean_sky', 'Ocean Sky'),
  ];

  Future<void> _showCreateLayoutDialog(BuildContext context) async {
    final controller = TextEditingController();
    final createdName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Dashboard Layout'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Layout Name',
            hintText: 'e.g. Coding Focus',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (createdName != null) {
      final layout = layoutStore.createCustomLayout(createdName);
      onFeedback('Created layout "${layout.name}".');
    }
  }

  Future<void> _showExportDialog(BuildContext context) async {
    final jsonText = layoutStore.activeLayout.toPrettyJson();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Export "${layoutStore.activeLayout.name}"'),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: SelectableText(
              jsonText,
              style: const TextStyle(fontSize: 11.5, fontFamily: 'monospace'),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: jsonText));
              if (context.mounted) Navigator.of(context).pop();
              onFeedback('Layout JSON copied to clipboard.');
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

  Future<void> _showImportDialog(BuildContext context) async {
    final controller = TextEditingController();
    final raw = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import Layout JSON'),
        content: SizedBox(
          width: 360,
          child: TextField(
            controller: controller,
            maxLines: 8,
            decoration: const InputDecoration(
              hintText: 'Paste JSON exported from MacPanel Web Editor...',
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
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('Import'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (raw == null || raw.trim().isEmpty) return;
    try {
      final imported = layoutStore.importFromJson(raw);
      onFeedback('Imported layout "${imported.name}".');
    } catch (err) {
      onFeedback('Invalid layout JSON: $err', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = layoutStore.activeLayout;
    final orderedWidgets = List<DashboardWidgetConfig>.from(active.widgets)
      ..sort((a, b) => a.order.compareTo(b.order));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Dashboard Layouts',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            IconButton.filledTonal(
              onPressed: () => _showCreateLayoutDialog(context),
              icon: const Icon(Icons.add_rounded),
              tooltip: 'New Layout',
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Switch presets, drag widgets to reorder, toggle visibility, or sync with Mac.',
          style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 14),
        for (final layout in layoutStore.layouts) ...[
          _LayoutTile(
            layout: layout,
            isActive: layout.layoutId == active.layoutId,
            onTap: () {
              layoutStore.selectLayout(layout.layoutId);
              onFeedback('Switched to "${layout.name}".');
            },
            onDelete: layout.isBuiltIn
                ? null
                : () {
                    layoutStore.deleteLayout(layout.layoutId);
                    onFeedback('Deleted "${layout.name}".');
                  },
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: AppTheme.cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Sky Theme Preset',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in _themeOptions)
                    ChoiceChip(
                      label: Text(option.$2),
                      selected: active.theme == option.$1,
                      selectedColor: AppColors.skyTint,
                      onSelected: (_) => layoutStore.setTheme(option.$1),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: AppTheme.cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Customize Widgets',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    '${active.visibleWidgets.length}/${active.widgets.length} shown',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.skyDeep,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Drag the handle to reorder cards on your Dashboard.',
                style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
              ),
              const SizedBox(height: 8),
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: orderedWidgets.length,
                onReorderItem: layoutStore.reorderWidgets,
                itemBuilder: (context, index) {
                  final w = orderedWidgets[index];
                  return ListTile(
                    key: ValueKey(w.id),
                    contentPadding: EdgeInsets.zero,
                    leading: ReorderableDragStartListener(
                      index: index,
                      child: const Icon(
                        Icons.drag_indicator_rounded,
                        color: AppColors.textMuted,
                      ),
                    ),
                    title: Text(
                      w.title,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      w.type.description,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    trailing: Switch(
                      value: w.visible,
                      activeThumbColor: AppColors.skyDeep,
                      onChanged: (_) => layoutStore.toggleWidgetVisibility(w.id),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            OutlinedButton.icon(
              onPressed: () => _showExportDialog(context),
              icon: const Icon(Icons.upload_file_rounded, size: 18),
              label: const Text('Export JSON'),
            ),
            OutlinedButton.icon(
              onPressed: () => _showImportDialog(context),
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Import JSON'),
            ),
            FilledButton.icon(
              onPressed: () => agent.saveRemoteLayout(active.toJson()),
              icon: const Icon(Icons.sync_rounded, size: 18),
              label: const Text('Save to Mac'),
            ),
            OutlinedButton.icon(
              onPressed: agent.fetchRemoteLayouts,
              icon: const Icon(Icons.cloud_download_outlined, size: 18),
              label: const Text('Load from Mac'),
            ),
          ],
        ),
      ],
    );
  }
}

class _LayoutTile extends StatelessWidget {
  const _LayoutTile({
    required this.layout,
    required this.isActive,
    required this.onTap,
    this.onDelete,
  });

  final DashboardLayout layout;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: AppTheme.cardDecoration(radius: 20),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: isActive
                      ? const LinearGradient(
                          colors: [AppColors.skyLight, AppColors.skyDeep],
                        )
                      : null,
                  color: isActive ? null : AppColors.skyTint,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  isActive ? Icons.dashboard_rounded : Icons.view_quilt_outlined,
                  color: isActive ? Colors.white : AppColors.skyDeep,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      layout.name,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${layout.visibleWidgets.length} visible widgets · ${layout.isBuiltIn ? 'Preset' : 'Custom'}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (onDelete != null)
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded, size: 19),
                  color: AppColors.textMuted,
                  tooltip: 'Delete layout',
                ),
              if (isActive)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.skyTint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Active',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.skyDeep,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
