import 'package:material_ui/material_ui.dart';

import 'screens/controls_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/layouts_screen.dart';
import 'services/agent_client.dart';
import 'services/layout_store.dart';
import 'theme/app_theme.dart';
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
  late final AgentClient _agent;
  late final LayoutStore _layouts;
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
    _agent.onFeedback = _showFeedback;
    _agent.onLayoutsLoaded = _layouts.mergeRemoteLayouts;
  }

  @override
  void dispose() {
    _agent.onFeedback = null;
    _agent.onLayoutsLoaded = null;
    if (_ownsAgent) _agent.dispose();
    if (_ownsLayouts) _layouts.dispose();
    super.dispose();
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
                  child: IndexedStack(
                    index: _selectedIndex,
                    children: [
                      DashboardScreen(
                        agent: _agent,
                        layoutStore: _layouts,
                        onOpenPairing: _openPairingSheet,
                        onAction: _handleAction,
                      ),
                      ControlsScreen(
                        agent: _agent,
                        onAction: _handleAction,
                      ),
                      LayoutsScreen(
                        layoutStore: _layouts,
                        agent: _agent,
                        onFeedback: _showFeedback,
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
                onDestinationSelected: (index) {
                  setState(() => _selectedIndex = index);
                },
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.dashboard_outlined),
                    selectedIcon: Icon(Icons.dashboard_rounded),
                    label: 'Dashboard',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.tune_outlined),
                    selectedIcon: Icon(Icons.tune_rounded),
                    label: 'Controls',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.view_quilt_outlined),
                    selectedIcon: Icon(Icons.view_quilt_rounded),
                    label: 'Layouts',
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
