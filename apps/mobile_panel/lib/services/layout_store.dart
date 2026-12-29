import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/dashboard_layout.dart';

/// Manages saved dashboard layouts, widget ordering, visibility, and sky themes.
class LayoutStore extends ChangeNotifier {
  LayoutStore() : _layouts = DashboardLayout.builtInPresets() {
    _activeLayoutId = _layouts.first.layoutId;
  }

  final List<DashboardLayout> _layouts;
  late String _activeLayoutId;
  int _customCounter = 1;

  List<DashboardLayout> get layouts => List.unmodifiable(_layouts);

  DashboardLayout get activeLayout => _layouts.firstWhere(
        (l) => l.layoutId == _activeLayoutId,
        orElse: () => _layouts.first,
      );

  String get activeTheme => activeLayout.theme;

  void selectLayout(String layoutId) {
    if (_activeLayoutId == layoutId) return;
    if (_layouts.any((l) => l.layoutId == layoutId)) {
      _activeLayoutId = layoutId;
      notifyListeners();
    }
  }

  void setTheme(String themeId) {
    _replaceActive(activeLayout.copyWith(theme: themeId));
  }

  void toggleWidgetVisibility(String widgetId) {
    final updated = [
      for (final w in activeLayout.widgets)
        w.id == widgetId ? w.copyWith(visible: !w.visible) : w,
    ];
    _replaceActive(activeLayout.copyWith(widgets: updated));
  }

  void reorderWidgets(int oldIndex, int newIndex) {
    final current = List<DashboardWidgetConfig>.from(activeLayout.widgets)
      ..sort((a, b) => a.order.compareTo(b.order));
    final moved = current.removeAt(oldIndex);
    current.insert(newIndex, moved);
    final reindexed = [
      for (var i = 0; i < current.length; i++)
        current[i].copyWith(order: i, y: i),
    ];
    _replaceActive(activeLayout.copyWith(widgets: reindexed));
  }

  DashboardLayout createCustomLayout(String name) {
    final trimmed = name.trim().isEmpty ? 'Custom Layout $_customCounter' : name.trim();
    final id = 'custom_${DateTime.now().millisecondsSinceEpoch}_$_customCounter';
    _customCounter += 1;
    final clone = activeLayout.copyWith(
      layoutId: id,
      name: trimmed,
      isBuiltIn: false,
      widgets: [for (final w in activeLayout.widgets) w.copyWith()],
    );
    _layouts.add(clone);
    _activeLayoutId = clone.layoutId;
    notifyListeners();
    return clone;
  }

  bool deleteLayout(String layoutId) {
    final index = _layouts.indexWhere((l) => l.layoutId == layoutId);
    if (index == -1 || _layouts[index].isBuiltIn || _layouts.length <= 1) {
      return false;
    }
    _layouts.removeAt(index);
    if (_activeLayoutId == layoutId) {
      _activeLayoutId = _layouts.first.layoutId;
    }
    notifyListeners();
    return true;
  }

  /// Import or update a layout from JSON (e.g., exported by the Step 8 web editor).
  DashboardLayout importFromJson(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Layout JSON must be an object.');
    }
    final layout = DashboardLayout.fromJson(decoded);
    final existingIdx = _layouts.indexWhere((l) => l.layoutId == layout.layoutId);
    if (existingIdx != -1) {
      _layouts[existingIdx] = layout;
    } else {
      _layouts.add(layout);
    }
    _activeLayoutId = layout.layoutId;
    notifyListeners();
    return layout;
  }

  /// Merge layouts returned from the Mac agent's SQLite database.
  void mergeRemoteLayouts(List<Map<String, dynamic>> remoteLayouts) {
    var changed = false;
    for (final raw in remoteLayouts) {
      final layout = DashboardLayout.fromJson(raw);
      final idx = _layouts.indexWhere((l) => l.layoutId == layout.layoutId);
      if (idx != -1) {
        _layouts[idx] = layout.copyWith(isBuiltIn: _layouts[idx].isBuiltIn);
      } else {
        _layouts.add(layout);
      }
      changed = true;
    }
    if (changed) {
      notifyListeners();
    }
  }

  void _replaceActive(DashboardLayout updated) {
    final idx = _layouts.indexWhere((l) => l.layoutId == updated.layoutId);
    if (idx != -1) {
      _layouts[idx] = updated;
      notifyListeners();
    }
  }
}
