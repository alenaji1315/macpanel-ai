import 'dart:convert';

/// Widget types supported on the MacPanel AI dashboard.
/// Shared JSON schema between Android (Step 7) and Flutter Web Editor (Step 8).
enum DashboardWidgetType {
  monitoringBar('monitoring_bar', 'Refresh Rate Bar', 'Select update interval'),
  metricGauges('metric_gauges', 'CPU & Memory Gauges', 'Circular headline gauges'),
  cpuCores('cpu_cores', 'CPU Cores & Trends', 'Per-core bars and sparkline'),
  networkChart('network_chart', 'Network Activity', 'Download & upload throughput'),
  storageBattery('storage_battery', 'Storage & Power', 'Disk space and battery status'),
  quickControls('quick_controls', 'Quick Controls', 'Volume, media, Lock/Sleep/Shot'),
  aiInsight('ai_insight', 'AI Insight Banner', 'Smart performance tips');

  const DashboardWidgetType(this.key, this.defaultTitle, this.description);

  final String key;
  final String defaultTitle;
  final String description;

  static DashboardWidgetType? fromKey(String key) {
    for (final value in values) {
      if (value.key == key) return value;
    }
    return null;
  }
}

class DashboardWidgetConfig {
  const DashboardWidgetConfig({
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

  factory DashboardWidgetConfig.fromJson(
    Map<String, dynamic> json, {
    int fallbackOrder = 0,
  }) {
    final type = DashboardWidgetType.fromKey(json['type'] as String? ?? '') ??
        DashboardWidgetType.metricGauges;
    return DashboardWidgetConfig(
      id: json['id'] as String? ?? 'w_${type.key}',
      type: type,
      title: json['title'] as String? ?? type.defaultTitle,
      visible: json['visible'] as bool? ?? true,
      order: (json['order'] as num?)?.toInt() ?? fallbackOrder,
      x: (json['x'] as num?)?.toInt() ?? 0,
      y: (json['y'] as num?)?.toInt() ?? fallbackOrder,
      w: (json['w'] as num?)?.toInt() ?? 4,
      h: (json['h'] as num?)?.toInt() ?? 1,
      config: (json['config'] as Map<String, dynamic>? ?? const {}),
    );
  }

  final String id;
  final DashboardWidgetType type;
  final String title;
  final bool visible;
  final int order;
  final int x;
  final int y;
  final int w;
  final int h;
  final Map<String, dynamic> config;

  DashboardWidgetConfig copyWith({
    String? title,
    bool? visible,
    int? order,
    int? x,
    int? y,
    int? w,
    int? h,
    Map<String, dynamic>? config,
  }) {
    return DashboardWidgetConfig(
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

class DashboardLayout {
  const DashboardLayout({
    required this.layoutId,
    required this.name,
    this.theme = 'sky_light',
    this.gridColumns = 4,
    required this.widgets,
    this.isBuiltIn = false,
  });

  factory DashboardLayout.fromJson(Map<String, dynamic> json) {
    final rawWidgets = (json['widgets'] as List<dynamic>? ?? const []);
    final widgets = <DashboardWidgetConfig>[
      for (var i = 0; i < rawWidgets.length; i++)
        if (rawWidgets[i] is Map<String, dynamic>)
          DashboardWidgetConfig.fromJson(
            rawWidgets[i] as Map<String, dynamic>,
            fallbackOrder: i,
          ),
    ]..sort((a, b) => a.order.compareTo(b.order));

    return DashboardLayout(
      layoutId: json['layout_id'] as String? ?? 'imported',
      name: json['name'] as String? ?? 'Imported Layout',
      theme: json['theme'] as String? ?? 'sky_light',
      gridColumns: (json['grid_columns'] as num?)?.toInt() ?? 4,
      widgets: widgets,
      isBuiltIn: false,
    );
  }

  final String layoutId;
  final String name;
  final String theme;
  final int gridColumns;
  final List<DashboardWidgetConfig> widgets;
  final bool isBuiltIn;

  List<DashboardWidgetConfig> get visibleWidgets {
    final items = widgets.where((w) => w.visible).toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    return items;
  }

  DashboardLayout copyWith({
    String? layoutId,
    String? name,
    String? theme,
    int? gridColumns,
    List<DashboardWidgetConfig>? widgets,
    bool? isBuiltIn,
  }) {
    return DashboardLayout(
      layoutId: layoutId ?? this.layoutId,
      name: name ?? this.name,
      theme: theme ?? this.theme,
      gridColumns: gridColumns ?? this.gridColumns,
      widgets: widgets ?? this.widgets,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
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

  static List<DashboardWidgetConfig> _allWidgets({
    Set<DashboardWidgetType> hidden = const {},
    List<DashboardWidgetType>? orderOverride,
  }) {
    final ordered = orderOverride ?? DashboardWidgetType.values;
    return [
      for (var i = 0; i < ordered.length; i++)
        DashboardWidgetConfig(
          id: 'w_${ordered[i].key}',
          type: ordered[i],
          title: ordered[i].defaultTitle,
          visible: !hidden.contains(ordered[i]),
          order: i,
          y: i,
          w: 4,
          h: ordered[i] == DashboardWidgetType.metricGauges ? 2 : 1,
        ),
    ];
  }

  static List<DashboardLayout> builtInPresets() {
    return [
      DashboardLayout(
        layoutId: 'everyday',
        name: 'Everyday Monitor',
        theme: 'sky_light',
        widgets: _allWidgets(),
        isBuiltIn: true,
      ),
      DashboardLayout(
        layoutId: 'creator',
        name: 'Creator Desk',
        theme: 'ice_breeze',
        widgets: _allWidgets(
          hidden: {DashboardWidgetType.storageBattery},
          orderOverride: const [
            DashboardWidgetType.monitoringBar,
            DashboardWidgetType.cpuCores,
            DashboardWidgetType.metricGauges,
            DashboardWidgetType.quickControls,
            DashboardWidgetType.networkChart,
            DashboardWidgetType.aiInsight,
            DashboardWidgetType.storageBattery,
          ],
        ),
        isBuiltIn: true,
      ),
      DashboardLayout(
        layoutId: 'minimal',
        name: 'Minimal Remote',
        theme: 'ocean_sky',
        widgets: _allWidgets(
          hidden: {
            DashboardWidgetType.monitoringBar,
            DashboardWidgetType.cpuCores,
            DashboardWidgetType.networkChart,
            DashboardWidgetType.storageBattery,
          },
          orderOverride: const [
            DashboardWidgetType.quickControls,
            DashboardWidgetType.metricGauges,
            DashboardWidgetType.aiInsight,
            DashboardWidgetType.monitoringBar,
            DashboardWidgetType.cpuCores,
            DashboardWidgetType.networkChart,
            DashboardWidgetType.storageBattery,
          ],
        ),
        isBuiltIn: true,
      ),
    ];
  }
}
