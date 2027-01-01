import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:mobile_panel/main.dart';
import 'package:mobile_panel/models/dashboard_layout.dart';
import 'package:mobile_panel/models/performance_insight.dart';
import 'package:mobile_panel/models/system_metrics.dart';
import 'package:mobile_panel/services/agent_client.dart';
import 'package:mobile_panel/services/layout_store.dart';
import 'package:mobile_panel/widgets/shortcut_brand_icon.dart';

void main() {
  testWidgets('Slides across all 7 fullscreen landscape pages', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final agent = AgentClient(autoStartDemo: false);
    final store = LayoutStore();
    addTearDown(agent.dispose);
    addTearDown(store.dispose);

    await tester.pumpWidget(MacPanelApp(agentClient: agent, layoutStore: store));
    await tester.pumpAndSettle();

    Future<void> swipeNext() async {
      await tester.drag(find.byType(MacPanelApp), const Offset(-700, 0));
      await tester.pumpAndSettle();
    }

    // Slide 1: Wallpaper
    expect(find.text('MacPanel AI'), findsOneWidget);
    expect(find.text('Swipe for stats'), findsOneWidget);

    // Slide 2: CPU, GPU, Memory
    await swipeNext();
    expect(find.text('CPU Load'), findsOneWidget);
    expect(find.text('GPU Load'), findsOneWidget);
    expect(find.text('Memory'), findsOneWidget);

    // Slide 3: CPU Cores & Trends, Network Activity
    await swipeNext();
    expect(find.text('CPU Cores & Trends'), findsOneWidget);
    expect(find.text('Network Activity'), findsOneWidget);

    // Slide 4: Storage & Battery
    await swipeNext();
    expect(find.text('Storage & Battery'), findsOneWidget);
    expect(find.text('Storage'), findsOneWidget);

    // Slide 5: Music / YouTube Music
    await swipeNext();
    expect(find.text('Song & Audio'), findsOneWidget);
    expect(find.text('Open YT Music'), findsOneWidget);

    // Slide 6: Shortcut Keys with brand logos
    await swipeNext();
    expect(find.text('Shortcut Keys'), findsOneWidget);
    expect(find.text('YouTube'), findsOneWidget);
    expect(find.text('YT Music'), findsOneWidget);
    expect(find.text('Lock Screen'), findsOneWidget);

    // Slide 7: Running Processes
    await swipeNext();
    expect(find.text('Running Processes'), findsOneWidget);
    expect(find.text('Google Chrome'), findsOneWidget);
    await tester.tap(find.text('Google Chrome'));
    await tester.pumpAndSettle();
    expect(find.text('Force Quit'), findsOneWidget);
  });

  test('LayoutStore supports create, reorder, visibility, and JSON roundtrip', () {
    final store = LayoutStore();
    final created = store.createCustomLayout('Study Setup');
    expect(store.activeLayout.name, 'Study Setup');

    final firstId = store.activeLayout.widgets.first.id;
    store.toggleWidgetVisibility(firstId);
    expect(
      store.activeLayout.widgets.firstWhere((w) => w.id == firstId).visible,
      isFalse,
    );

    final exported = store.activeLayout.toPrettyJson();
    final parsed = DashboardLayout.fromJson(
      store.importFromJson(exported).toJson(),
    );
    expect(parsed.layoutId, created.layoutId);
    expect(parsed.name, 'Study Setup');

    expect(store.deleteLayout(created.layoutId), isTrue);
    expect(store.layouts.any((l) => l.layoutId == created.layoutId), isFalse);
  });

  testWidgets('Opens USB & Wi-Fi connection sheet from Connect badge', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final agent = AgentClient(autoStartDemo: false);
    final store = LayoutStore();
    addTearDown(agent.dispose);
    addTearDown(store.dispose);

    await tester.pumpWidget(MacPanelApp(agentClient: agent, layoutStore: store));
    await tester.pumpAndSettle();

    expect(find.text('Demo · Pair'), findsNothing);
    await tester.tap(find.text('Connect'));
    await tester.pumpAndSettle();

    expect(find.text('Connect to Mac'), findsOneWidget);
    expect(find.text('USB'), findsOneWidget);
    expect(find.text('Wi-Fi'), findsOneWidget);
    expect(find.text('Connect via USB'), findsOneWidget);
  });

  test('SystemMetrics.fromJson parses GPU, battery, and null values', () {
    final base = {
      'cpu': {
        'percent': 19.5,
        'per_core': [22.0, 17.0],
        'load_avg': [1.2, 1.1, 1.0],
      },
      'gpu': {'percent': 31.0},
      'memory': {
        'percent': 50.0,
        'used_bytes': 8 * 1024 * 1024 * 1024,
        'total_bytes': 16 * 1024 * 1024 * 1024,
      },
      'storage': {
        'percent': 40.0,
        'used_bytes': 200 * 1024 * 1024 * 1024,
        'total_bytes': 500 * 1024 * 1024 * 1024,
      },
      'network': {'upload_bps': 1024, 'download_bps': 2048},
    };

    final laptop = SystemMetrics.fromJson({
      ...base,
      'battery': {'percent': 88, 'plugged_in': true},
    });
    expect(laptop.gpu?.percent, 31.0);
    expect(laptop.battery?.percent, 88);
    expect(laptop.storage.freeGb, closeTo(300.0, 0.01));

    final desktop = SystemMetrics.fromJson({
      ...base,
      'gpu': null,
      'battery': null,
    });
    expect(desktop.gpu, isNull);
    expect(desktop.battery, isNull);
  });

  test('PerformanceInsights.fromJson parses alerts and processes', () {
    final report = PerformanceInsights.fromJson({
      'health_score': 72,
      'summary': 'CPU load is elevated.',
      'alerts': [
        {
          'code': 'CPU_HIGH',
          'severity': 'warning',
          'title': 'High CPU load (76%)',
          'message': 'CPU load is elevated.',
          'suggestion': 'Check background tasks.',
        },
      ],
      'top_processes': [
        {'name': 'Xcode', 'cpu_percent': 42.1, 'memory_percent': 14.3},
      ],
    });

    expect(report.healthScore, 72);
    expect(report.highestSeverity, 'warning');
    expect(report.topProcesses.first.name, 'Xcode');
  });

  test('ShortcutBrandIcon.extractHost normalizes website URLs', () {
    expect(ShortcutBrandIcon.extractHost('https://www.github.com/org/repo'), 'github.com');
    expect(ShortcutBrandIcon.extractHost('music.youtube.com'), 'music.youtube.com');
    expect(ShortcutBrandIcon.extractHost(''), isNull);
  });
}
