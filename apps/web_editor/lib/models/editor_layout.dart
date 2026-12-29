import 'dart:convert';

import 'package:material_ui/material_ui.dart';

/// Shared widget catalog matching apps/mobile_panel & docs/protocol.md v1.
enum EditorWidgetType {
  monitoringBar('monitoring_bar', 'Refresh Rate Bar', 'Select update interval', Icons.speed_rounded, 4, 1),
  metricGauges('metric_gauges', 'CPU & Memory Gauges', 'Circular headline gauges', Icons.memory_rounded, 4, 2),
  cpuCores('cpu_cores', 'CPU Cores & Trends', 'Per-core bars and sparkline', Icons.grid_view_rounded, 4, 2),
  networkChart('network_chart', 'Network Activity', 'Download & upload throughput', Icons.wifi_rounded, 4, 1),
  storageBattery('storage_battery', 'Storage & Power', 'Disk space and battery status', Icons.storage_rounded, 4, 1),
  quickControls('quick_controls', 'Quick Controls', 'Volume, media, Lock/Sleep/Shot', Icons.tune_rounded, 4, 2),
  aiInsight('ai_insight', 'AI Insight Banner', 'Smart performance tips', Icons.auto_awesome_rounded, 4, 1);

  const EditorWidgetType(
    this.key,
    this.defaultTitle,
    this.description,
    this.icon,
    this.defaultW,
    this.defaultH,
  );

  final String key;
  final String defaultTitle;
  final String description;
  final IconData icon;
  final int defaultW;
  final int defaultH;

  static EditorWidgetType? fromKey(String key) {
    for (final value in values) {
      if (value.key == key) return value;
    }
    return null;
  }
}

class EditorWidgetItem {
  const EditorWidgetItem({
    required this.id,
    required this.type,
    required this.title,
    this.visible = true,
    this.order = 0,
    this.x = 0,
    this.y = 0,
    this.w = 4,
    this.h = 1,
    this.config = const {},
  });

  factory EditorWidgetItem.fromJson(
    Map<String, dynamic> json, {
    int fallbackOrder = 0,
  }) {
    final type = EditorWidgetType.fromKey(json['type'] as String? ?? '') ??
        EditorWidgetType.metricGauges;
    return EditorWidgetItem(
      id: json['id'] as String? ?? 'w_${type.key}_$fallbackOrder',
      type: type,
      title: json['title'] as String? ?? type.defaultTitle,
      visible: json['visible'] as bool? ?? true,
      order: (json['order'] as num?)?.toInt() ?? fallbackOrder,
      x: (json['x'] as num?)?.toInt() ?? 0,
      y: (json['y'] as num?)?.toInt() ?? fallbackOrder,
      w: ((json['w'] as num?)?.toInt() ?? type.defaultW).clamp(1, 4),
      h: ((json['h'] as num?)?.toInt() ?? type.defaultH).clamp(1, 3),
      config: (json['config'] as Map<String, dynamic>? ?? const {}),
    );
  }

  final String id;
  final EditorWidgetType type;
  final String title;
  final bool visible;
  final int order;
  final int x;
  final int y;
  final int w;
  final int h;
  final Map<String, dynamic> config;

  EditorWidgetItem copyWith({
    String? title,
    bool? visible,
    int? order,
    int? x,
    int? y,
    int? w,
    int? h,
    Map<String, dynamic>? config,
  }) {
    return EditorWidgetItem(
      id: id,
      type: type,
      title: title ?? this.title,
      visible: visible ?? this.visible,
      order: order ?? this.order,
      x: x ?? this.x,
      y: y ?? this.y,
      w: w ?? this.w,
      h: h ?? this.h,
      config: config ?? this.config,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.key,
      'title': title,
      'visible': visible,
      'order': order,
      'x': x,
      'y': y,
      'w': w,
      'h': h,
      'config': config,
    };
  }
}

class EditorLayout {
  const EditorLayout({
    required this.layoutId,
    required this.name,
    this.theme = 'sky_light',
    this.gridColumns = 4,
    required this.widgets,
  });

  factory EditorLayout.fromJson(Map<String, dynamic> json) {
    final raw = (json['widgets'] as List<dynamic>? ?? const []);
    final widgets = <EditorWidgetItem>[
      for (var i = 0; i < raw.length; i++)
        if (raw[i] is Map<String, dynamic>)
          EditorWidgetItem.fromJson(
            raw[i] as Map<String, dynamic>,
            fallbackOrder: i,
          ),
    ]..sort((a, b) => a.order.compareTo(b.order));

    return EditorLayout(
      layoutId: json['layout_id'] as String? ?? 'imported',
      name: json['name'] as String? ?? 'Imported Layout',
      theme: json['theme'] as String? ?? 'sky_light',
      gridColumns: (json['grid_columns'] as num?)?.toInt() ?? 4,
      widgets: widgets,
    );
  }

  final String layoutId;
  final String name;
  final String theme;
  final int gridColumns;
  final List<EditorWidgetItem> widgets;

  EditorLayout copyWith({
    String? layoutId,
    String? name,
    String? theme,
    int? gridColumns,
    List<EditorWidgetItem>? widgets,
  }) {
    return EditorLayout(
      layoutId: layoutId ?? this.layoutId,
      name: name ?? this.name,
      theme: theme ?? this.theme,
      gridColumns: gridColumns ?? this.gridColumns,
      widgets: widgets ?? this.widgets,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'layout_id': layoutId,
      'name': name,
      'theme': theme,
      'grid_columns': gridColumns,
      'widgets': [for (final w in widgets) w.toJson()],
    };
  }

  String toPrettyJson() => const JsonEncoder.withIndent('  ').convert(toJson());

  static List<EditorLayout> presets() {
    List<EditorWidgetItem> build(List<EditorWidgetType> types, {Set<EditorWidgetType> hidden = const {}}) {
      return [
        for (var i = 0; i < types.length; i++)
          EditorWidgetItem(
            id: 'w_${types[i].key}',
            type: types[i],
            title: types[i].defaultTitle,
            visible: !hidden.contains(types[i]),
            order: i,
            y: i,
            w: types[i].defaultW,
            h: types[i].defaultH,
          ),
      ];
    }

    return [
      EditorLayout(
        layoutId: 'everyday',
        name: 'Everyday Monitor',
        theme: 'sky_light',
        widgets: build(EditorWidgetType.values),
      ),
      EditorLayout(
        layoutId: 'creator',
        name: 'Creator Desk',
        theme: 'ice_breeze',
        widgets: build(
          const [
            EditorWidgetType.monitoringBar,
            EditorWidgetType.cpuCores,
            EditorWidgetType.metricGauges,
            EditorWidgetType.quickControls,
            EditorWidgetType.networkChart,
            EditorWidgetType.aiInsight,
          ],
        ),
      ),
      EditorLayout(
        layoutId: 'minimal',
        name: 'Minimal Remote',
        theme: 'ocean_sky',
        widgets: build(
          const [
            EditorWidgetType.quickControls,
            EditorWidgetType.metricGauges,
            EditorWidgetType.aiInsight,
          ],
        ),
      ),
    ];
  }
}
