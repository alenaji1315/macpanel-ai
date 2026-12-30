import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:web_editor/main.dart';
import 'package:web_editor/models/editor_layout.dart';
import 'package:web_editor/state/editor_controller.dart';

void main() {
  testWidgets('Web editor renders studio and adds widget from palette', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = EditorController();
    addTearDown(controller.dispose);
    final initialCount = controller.activeLayout.widgets.length;

    await tester.pumpWidget(MacPanelWebEditorApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('MacPanel Studio'), findsOneWidget);
    expect(find.text('Widget Palette'), findsOneWidget);

    await tester.tap(find.byTooltip('Add AI Insight Banner'));
    await tester.pumpAndSettle();

    expect(controller.activeLayout.widgets.length, initialCount + 1);
  });

  test('EditorController supports create, resize, remove, and JSON roundtrip', () {
    final controller = EditorController();
    controller.createLayout('Focus Desk');
    expect(controller.activeLayout.name, 'Focus Desk');

    controller.updateSelected(w: 2, h: 3, title: 'Custom Title');
    expect(controller.selectedWidget?.w, 2);
    expect(controller.selectedWidget?.h, 3);
    expect(controller.selectedWidget?.title, 'Custom Title');

    final jsonText = controller.activeLayout.toPrettyJson();
    final reimported = controller.importJson(jsonText);
    expect(reimported.name, 'Focus Desk');
    expect(reimported.widgets.first.title, 'Custom Title');
  });

  test('EditorWidgetType keys stay aligned with mobile_panel', () {
    expect(EditorWidgetType.monitoringBar.key, 'monitoring_bar');
    expect(EditorWidgetType.metricGauges.key, 'metric_gauges');
    expect(EditorWidgetType.cpuCores.key, 'cpu_cores');
    expect(EditorWidgetType.networkChart.key, 'network_chart');
    expect(EditorWidgetType.storageBattery.key, 'storage_battery');
    expect(EditorWidgetType.quickControls.key, 'quick_controls');
    expect(EditorWidgetType.aiInsight.key, 'ai_insight');
  });

  testWidgets('Switches to Shortcuts tab and renders editor', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = EditorController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(MacPanelWebEditorApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Shortcuts'));
    await tester.pumpAndSettle();
    expect(find.text('Shortcuts Editor'), findsOneWidget);
    expect(find.text('Add Shortcut'), findsOneWidget);
    expect(find.text('Lock Screen'), findsOneWidget);
  });
}
