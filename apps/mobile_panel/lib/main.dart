import 'package:material_ui/material_ui.dart';

import 'screens/layouts_screen.dart';
import 'screens/monitoring_page.dart';
import 'screens/music_page.dart';
import 'screens/processes_page.dart';
import 'screens/shortcuts_page.dart';
import 'screens/wallpaper_page.dart';
import 'services/agent_client.dart';
import 'services/layout_store.dart';
import 'theme/app_theme.dart';
import 'widgets/insights_sheet.dart';
import 'widgets/pairing_sheet.dart';

void main() {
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
  static const int _pageCount = 5;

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
      duration: const Duration(milliseconds: 300),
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

  Future<void> _handleAction(String action, String label) async {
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
    _agent.executeAction(action, label);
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
                body: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: LayoutsScreen(
                      layoutStore: _layouts,
                      agent: _agent,
                      onFeedback: _showFeedback,
                    ),
                  ),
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
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: Column(
                    children: [
                      Expanded(
                        child: PageView(
                          controller: _pageController,
                          physics: const BouncingScrollPhysics(),
                          onPageChanged: (index) {
                            setState(() => _selectedIndex = index);
                            if (index == 4 && _agent.isConnected) {
                              _agent.requestProcesses();
                            }
                          },
                          children: [
                            WallpaperPage(
                              agent: _agent,
                              layoutStore: _layouts,
                              onOpenPairing: _openPairingSheet,
                              onOpenLayouts: _openLayoutsPage,
                              onOpenInsights: _openInsightsSheet,
                              onSwipeNext: () => _goToPage(1),
                            ),
                            MonitoringPage(
                              agent: _agent,
                              onOpenInsights: _openInsightsSheet,
                            ),
                            MusicPage(agent: _agent),
                            ShortcutsPage(
                              agent: _agent,
                              onAction: _handleAction,
                              onOpenInsights: _openInsightsSheet,
                              onOpenLayouts: _openLayoutsPage,
                            ),
                            ProcessesPage(agent: _agent),
                          ],
                        ),
                      ),
                      // Smooth sliding page dots
                      Padding(
                        padding: const EdgeInsets.only(top: 4, bottom: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var i = 0; i < _pageCount; i++)
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                width: _selectedIndex == i ? 22 : 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: _selectedIndex == i
                                      ? AppColors.skyPrimary
                                      : AppColors.skySoft,
                                  borderRadius: BorderRadius.circular(4),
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
            bottomNavigationBar: Container(
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: AppColors.surfaceBorder, width: 1),
                ),
              ),
              child: NavigationBar(
                selectedIndex: _selectedIndex,
                onDestinationSelected: _goToPage,
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.wallpaper_outlined),
                    selectedIcon: Icon(Icons.wallpaper_rounded),
                    label: 'Wallpaper',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.speed_outlined),
                    selectedIcon: Icon(Icons.speed_rounded),
                    label: 'System',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.music_note_outlined),
                    selectedIcon: Icon(Icons.music_note_rounded),
                    label: 'Music',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.grid_view_outlined),
                    selectedIcon: Icon(Icons.grid_view_rounded),
                    label: 'Shortcuts',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.list_alt_outlined),
                    selectedIcon: Icon(Icons.list_alt_rounded),
                    label: 'Processes',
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
