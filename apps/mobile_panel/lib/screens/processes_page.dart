import 'package:material_ui/material_ui.dart';

import '../models/performance_insight.dart';
import '../services/agent_client.dart';
import '../theme/app_theme.dart';

/// Slide 5: Full-landscape 2-column live running processes grid with tap-to-close.
class ProcessesPage extends StatefulWidget {
  const ProcessesPage({super.key, required this.agent});

  final AgentClient agent;

  @override
  State<ProcessesPage> createState() => _ProcessesPageState();
}

class _ProcessesPageState extends State<ProcessesPage> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _sortBy = 'memory'; // memory | cpu | name

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ProcessSummary> _filteredAndSorted(List<ProcessSummary> items) {
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? List<ProcessSummary>.from(items)
        : items
            .where(
              (p) =>
                  p.name.toLowerCase().contains(q) ||
                  p.pid.toString().contains(q),
            )
            .toList();

    switch (_sortBy) {
      case 'cpu':
        filtered.sort((a, b) => b.cpuPercent.compareTo(a.cpuPercent));
      case 'name':
        filtered.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
      default:
        filtered.sort((a, b) => b.memoryPercent.compareTo(a.memoryPercent));
    }
    return filtered;
  }

  void _changeSort(String next) {
    setState(() => _sortBy = next);
    if (widget.agent.isConnected) {
      widget.agent.requestProcesses(sortBy: next);
    }
  }

  Future<void> _showProcessActions(ProcessSummary process) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(process.name),
        content: Text(
          'PID ${process.pid} · ${process.status}\n'
          'Memory: ${process.memoryPercent.toStringAsFixed(1)}%'
          '${process.memoryMb > 0 ? ' (${process.memoryMb.round()} MB)' : ''}\n'
          'CPU: ${process.cpuPercent.toStringAsFixed(1)}%',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          OutlinedButton(
            onPressed: () {
              Navigator.of(context).pop();
              widget.agent.closeProcess(process.pid, force: false);
            },
            child: const Text('Close'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () {
              Navigator.of(context).pop();
              widget.agent.closeProcess(process.pid, force: true);
            },
            child: const Text('Force Quit'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final agent = widget.agent;
    final processes = _filteredAndSorted(agent.runningProcesses);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        children: [
          Row(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 215),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Running Processes',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      agent.isConnected
                          ? '${processes.length} active · tap to close'
                          : 'Offline · connect to manage',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value),
                    style: const TextStyle(fontSize: 12.5),
                    decoration: InputDecoration(
                      hintText: 'Search app or PID…',
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.skyDeep,
                        size: 18,
                      ),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 16),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 0,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: AppColors.surfaceBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: AppColors.surfaceBorder),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              for (final opt in const [
                ('memory', 'RAM'),
                ('cpu', 'CPU'),
                ('name', 'A-Z'),
              ]) ...[
                ChoiceChip(
                  label: Text(
                    opt.$2,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  visualDensity: VisualDensity.compact,
                  selected: _sortBy == opt.$1,
                  selectedColor: AppColors.skyTint,
                  onSelected: (_) => _changeSort(opt.$1),
                ),
                const SizedBox(width: 4),
              ],
              IconButton.filledTonal(
                onPressed: agent.isLoadingProcesses
                    ? null
                    : () => agent.requestProcesses(sortBy: _sortBy),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.skyDeep,
                ),
                icon: agent.isLoadingProcesses
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded, size: 19),
                tooltip: 'Refresh Processes',
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: processes.isEmpty
                ? Center(
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: AppTheme.cardDecoration(),
                      child: const Text(
                        'No matching processes found.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  )
                : GridView.builder(
                    itemCount: processes.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 8,
                      mainAxisExtent: 74,
                    ),
                    itemBuilder: (context, index) {
                      final proc = processes[index];
                      return _ProcessCard(
                        process: proc,
                        highlightCpu: _sortBy == 'cpu',
                        onTap: () => _showProcessActions(proc),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _ProcessCard extends StatelessWidget {
  const _ProcessCard({
    required this.process,
    required this.highlightCpu,
    required this.onTap,
  });

  final ProcessSummary process;
  final bool highlightCpu;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final metricBar = highlightCpu
        ? (process.cpuPercent / 100.0).clamp(0.03, 1.0)
        : (process.memoryPercent / 25.0).clamp(0.03, 1.0);
    final isRunning = process.status.toLowerCase() == 'running';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: AppTheme.cardDecoration(radius: 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: AppColors.skyTint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isRunning ? Icons.bolt_rounded : Icons.apps_rounded,
                      size: 16,
                      color: AppColors.skyDeep,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          process.name,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'PID ${process.pid}${process.memoryMb > 0 ? ' · ${process.memoryMb.round()} MB' : ''}',
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textSecondary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'RAM ${process.memoryPercent.toStringAsFixed(1)}%',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.skyDeep,
                        ),
                      ),
                      Text(
                        'CPU ${process.cpuPercent.toStringAsFixed(1)}%',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: metricBar,
                  minHeight: 4.5,
                  backgroundColor: AppColors.skyTint,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    highlightCpu ? AppColors.skyPrimary : AppColors.skyBright,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
