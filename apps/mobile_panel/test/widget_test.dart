import 'package:flutter_test/flutter_test.dart';

import 'package:mobile_panel/main.dart';
import 'package:mobile_panel/models/dashboard_layout.dart';
import 'package:mobile_panel/models/performance_insight.dart';
import 'package:mobile_panel/models/system_metrics.dart';
import 'package:mobile_panel/services/agent_client.dart';
import 'package:mobile_panel/services/layout_store.dart';

void main() {
  testWidgets('Slides across Wallpaper, System (CPU/GPU), Music, and Shortcuts', (
    WidgetTester tester,
  ) async {
    final agent = AgentClient(autoStartDemo: false);
    final store = LayoutStore();
    addTearDown(agent.dispose);
    addTearDown(store.dispose);

    await tester.pumpWidget(MacPanelApp(agentClient: agent, layoutStore: store));
    await tester.pumpAndSettle();

    // Slide 1: Wallpaper
    expect(find.text('MacPanel AI'), findsOneWidget);
    expect(find.text('Swipe for CPU, GPU & stats'), findsOneWidget);

    // Slide 2: System (CPU & GPU)
    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();
    expect(find.text('System Monitor'), findsOneWidget);
    expect(find.text('CPU Load'), findsOneWidget);
    expect(find.text('GPU Load'), findsOneWidget);

    // Slide 3: Music / Song settings
    await tester.tap(find.text('Music'));
    await tester.pumpAndSettle();
    expect(find.text('Song & Audio'), findsOneWidget);
    expect(find.text('Master Volume'), findsOneWidget);

    // Slide 4: Shortcut Keys
    await tester.tap(find.text('Shortcuts'));
    await tester.pumpAndSettle();
    expect(find.text('Shortcut Keys'), findsOneWidget);
    expect(find.text('Lock Screen'), findsOneWidget);
    expect(find.text('Screenshot'), findsOneWidget);

    // Slide 5: Running Processes
    await tester.tap(find.text('Processes'));
    await tester.pumpAndSettle();
    expect(find.text('Running Processes'), findsOneWidget);
    expect(find.text('Google Chrome'), findsOneWidget);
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

  testWidgets('Opens pairing sheet from status badge on Wallpaper page', (
    WidgetTester tester,
  ) async {
    final agent = AgentClient(autoStartDemo: false);
    final store = LayoutStore();
    addTearDown(agent.dispose);
    addTearDown(store.dispose);

    await tester.pumpWidget(MacPanelApp(agentClient: agent, layoutStore: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Paused · Pair'));
    await tester.pumpAndSettle();

    expect(find.text('Connect & Pair Mac'), findsOneWidget);
    expect(find.text('Pair & Connect'), findsOneWidget);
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
}
