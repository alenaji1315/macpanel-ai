import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/layouts_screen.dart';
import 'screens/load_page.dart';
import 'screens/music_page.dart';
import 'screens/processes_page.dart';
import 'screens/shortcuts_page.dart';
import 'screens/storage_power_page.dart';
import 'screens/trends_network_page.dart';
import 'screens/wallpaper_page.dart';
import 'services/agent_client.dart';
import 'services/layout_store.dart';
import 'theme/app_theme.dart';
import 'widgets/insights_sheet.dart';
import 'widgets/pairing_sheet.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const MacPanelApp());
}

class MacPanelApp extends StatelessWidget {
  const MacPanelApp({super.key, this.agentClient, this.layoutStore});

  /// Optional injection used for widget tests.
  final AgentClient? agentClient;
  final LayoutStore? layoutStore;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MacPanel AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.skyLight,
      home: HomeShell(
        externalAgent: agentClient,
        externalLayoutStore: layoutStore,
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    this.externalAgent,
    this.externalLayoutStore,
  });

  final AgentClient? externalAgent;
  final LayoutStore? externalLayoutStore;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const int _pageCount = 7;

  late final AgentClient _agent;
  late final LayoutStore _layouts;
  late final PageController _pageController;
  late final bool _ownsAgent;
  late final bool _ownsLayouts;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _ownsAgent = widget.externalAgent == null;
    _ownsLayouts = widget.externalLayoutStore == null;
    _agent = widget.externalAgent ?? AgentClient();
    _layouts = widget.externalLayoutStore ?? LayoutStore();
    _pageController = PageController(initialPage: 0);
    _agent.onFeedback = _showFeedback;
    _agent.onLayoutsLoaded = _layouts.mergeRemoteLayouts;
  }

  @override
  void dispose() {
    _agent.onFeedback = null;
    _agent.onLayoutsLoaded = null;
    _pageController.dispose();
    if (_ownsAgent) _agent.dispose();
    if (_ownsLayouts) _layouts.dispose();
    super.dispose();
  }

  void _goToPage(int index) {
    if (index < 0 || index >= _pageCount) return;
    setState(() => _selectedIndex = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _showFeedback(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: isError ? AppColors.danger : AppColors.textPrimary,
          content: Text(message),
        ),
      );
  }

  Future<void> _handleAction(
    String action,
    String label, [
    Map<String, dynamic> params = const {},
  ]) async {
    if (action == 'volume.mute.toggle') {
      _agent.toggleMute();
      return;
    }
    if (action == 'ui.insights') {
      _openInsightsSheet();
      return;
    }
    if (action == 'ui.layouts') {
      _openLayoutsPage();
      return;
    }
    if (action == 'system.empty_trash') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Empty Mac Trash?'),
          content: const Text(
            'This permanently deletes all items in your Mac Trash.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Empty Trash'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    _agent.executeAction(action, label, params);
  }

  void _openPairingSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PairingSheet(client: _agent),
    );
  }

  void _openInsightsSheet() {
    _agent.requestInsights();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => InsightsSheet(client: _agent),
    );
  }

  void _openLayoutsPage() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ListenableBuilder(
          listenable: Listenable.merge([_agent, _layouts]),
          builder: (context, _) {
            return Container(
              decoration: BoxDecoration(
                gradient: AppTheme.backgroundForTheme(_layouts.activeTheme),
              ),
              child: Scaffold(
                backgroundColor: Colors.transparent,
                appBar: AppBar(title: const Text('Layouts & Widgets')),
                body: LayoutsScreen(
                  layoutStore: _layouts,
                  agent: _agent,
                  onFeedback: _showFeedback,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_agent, _layouts]),
      builder: (context, _) {
        return Container(
          decoration: BoxDecoration(
            gradient: AppTheme.backgroundForTheme(_layouts.activeTheme),
          ),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: SafeArea(
              child: Stack(
                children: [
                  PageView(
                    controller: _pageController,
                    physics: const BouncingScrollPhysics(),
                    onPageChanged: (index) {
                      setState(() => _selectedIndex = index);
                      if (index == 6 && _agent.isConnected) {
                        _agent.requestProcesses();
                      }
                    },
                    children: [
                      // Slide 1: Wallpaper & Clock
                      WallpaperPage(
                        agent: _agent,
                        layoutStore: _layouts,
                        onOpenPairing: _openPairingSheet,
                        onOpenLayouts: _openLayoutsPage,
                        onOpenInsights: _openInsightsSheet,
                        onSwipeNext: () => _goToPage(1),
                      ),
                      // Slide 2: CPU Load, GPU Load, Memory
                      LoadPage(agent: _agent),
                      // Slide 3: CPU Cores & Trends, Network Activity
                      TrendsNetworkPage(agent: _agent),
                      // Slide 4: Storage, Battery & AI Insight
                      StoragePowerPage(
                        agent: _agent,
                        onOpenInsights: _openInsightsSheet,
                      ),
                      // Slide 5: Music / Song & YouTube Music in Chrome
                      MusicPage(agent: _agent),
                      // Slide 6: Shortcut Keys with real brand icons
                      ShortcutsPage(
                        agent: _agent,
                        onAction: _handleAction,
                      ),
                      // Slide 7: Running Processes (tap to Close / Force Quit)
                      ProcessesPage(agent: _agent),
                    ],
                  ),
                  // Minimal floating page indicator dots (no bottom bar)
                  Positioned(
                    bottom: 6,
                    left: 0,
                    right: 0,
                    child: IgnorePointer(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < _pageCount; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: _selectedIndex == i ? 16 : 5,
                              height: 5,
                              decoration: BoxDecoration(
                                color: _selectedIndex == i
                                    ? AppColors.skyPrimary
                                        .withValues(alpha: 0.85)
                                    : AppColors.skyDeep.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
