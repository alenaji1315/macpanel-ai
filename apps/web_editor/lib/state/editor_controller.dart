import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/editor_layout.dart';

/// State controller for the Flutter Web visual dashboard editor.
class EditorController extends ChangeNotifier {
  EditorController() : _layouts = EditorLayout.presets() {
    _activeLayoutId = _layouts.first.layoutId;
    _selectedWidgetId = _layouts.first.widgets.first.id;
  }

  final List<EditorLayout> _layouts;
  late String _activeLayoutId;
  String? _selectedWidgetId;
  int _seq = 1;

  List<EditorLayout> get layouts => List.unmodifiable(_layouts);

  EditorLayout get activeLayout => _layouts.firstWhere(
        (l) => l.layoutId == _activeLayoutId,
        orElse: () => _layouts.first,
      );

  EditorWidgetItem? get selectedWidget {
    final id = _selectedWidgetId;
    if (id == null) return null;
    for (final w in activeLayout.widgets) {
      if (w.id == id) return w;
    }
    return null;
  }

  void selectLayout(String layoutId) {
    if (!_layouts.any((l) => l.layoutId == layoutId)) return;
    _activeLayoutId = layoutId;
    _selectedWidgetId =
        activeLayout.widgets.isNotEmpty ? activeLayout.widgets.first.id : null;
    notifyListeners();
  }

  void selectWidget(String? widgetId) {
    if (_selectedWidgetId == widgetId) return;
    _selectedWidgetId = widgetId;
    notifyListeners();
  }

  void createLayout(String name) {
    final clean = name.trim().isEmpty ? 'Custom Layout $_seq' : name.trim();
    final id = 'web_${DateTime.now().millisecondsSinceEpoch}_$_seq';
    _seq += 1;
    final created = EditorLayout(
      layoutId: id,
      name: clean,
      theme: activeLayout.theme,
      widgets: [
        for (var i = 0; i < activeLayout.widgets.length; i++)
          activeLayout.widgets[i].copyWith(),
      ],
    );
    _layouts.add(created);
    _activeLayoutId = id;
    _selectedWidgetId = created.widgets.isNotEmpty ? created.widgets.first.id : null;
    notifyListeners();
  }

  void deleteActiveLayout() {
    if (_layouts.length <= 1) return;
    final idx = _layouts.indexWhere((l) => l.layoutId == _activeLayoutId);
    if (idx == -1) return;
    _layouts.removeAt(idx);
    _activeLayoutId = _layouts.first.layoutId;
    _selectedWidgetId =
        activeLayout.widgets.isNotEmpty ? activeLayout.widgets.first.id : null;
    notifyListeners();
  }

  void setTheme(String themeId) {
    _replaceActive(activeLayout.copyWith(theme: themeId));
  }

  void addWidget(EditorWidgetType type) {
    final widgets = List<EditorWidgetItem>.from(activeLayout.widgets);
    final newId = 'w_${type.key}_$_seq';
    _seq += 1;
    final item = EditorWidgetItem(
      id: newId,
      type: type,
      title: type.defaultTitle,
      order: widgets.length,
      y: widgets.length,
      w: type.defaultW,
      h: type.defaultH,
    );
    widgets.add(item);
    _selectedWidgetId = newId;
    _replaceActive(activeLayout.copyWith(widgets: widgets));
  }

  void removeWidget(String widgetId) {
    final widgets = activeLayout.widgets.where((w) => w.id != widgetId).toList();
    final reindexed = _reindex(widgets);
    if (_selectedWidgetId == widgetId) {
      _selectedWidgetId = reindexed.isNotEmpty ? reindexed.first.id : null;
    }
    _replaceActive(activeLayout.copyWith(widgets: reindexed));
  }

  void reorderWidgets(int oldIndex, int newIndex) {
    final widgets = List<EditorWidgetItem>.from(activeLayout.widgets)
      ..sort((a, b) => a.order.compareTo(b.order));
    final moved = widgets.removeAt(oldIndex);
    widgets.insert(newIndex, moved);
    _replaceActive(activeLayout.copyWith(widgets: _reindex(widgets)));
  }

  void updateSelected({
    String? title,
    bool? visible,
    int? w,
    int? h,
  }) {
    final id = _selectedWidgetId;
    if (id == null) return;
    final widgets = [
      for (final item in activeLayout.widgets)
        item.id == id
            ? item.copyWith(
                title: title,
                visible: visible,
                w: w?.clamp(1, 4),
                h: h?.clamp(1, 3),
              )
            : item,
    ];
    _replaceActive(activeLayout.copyWith(widgets: widgets));
  }

  EditorLayout importJson(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Layout JSON must be an object.');
    }
    final imported = EditorLayout.fromJson(decoded);
    final idx = _layouts.indexWhere((l) => l.layoutId == imported.layoutId);
    if (idx != -1) {
      _layouts[idx] = imported;
    } else {
      _layouts.add(imported);
    }
    _activeLayoutId = imported.layoutId;
    _selectedWidgetId =
        imported.widgets.isNotEmpty ? imported.widgets.first.id : null;
    notifyListeners();
    return imported;
  }

  List<EditorWidgetItem> _reindex(List<EditorWidgetItem> list) {
    return [
      for (var i = 0; i < list.length; i++) list[i].copyWith(order: i, y: i),
    ];
  }

  void _replaceActive(EditorLayout updated) {
    final idx = _layouts.indexWhere((l) => l.layoutId == updated.layoutId);
    if (idx != -1) {
      _layouts[idx] = updated;
      notifyListeners();
    }
  }
}
