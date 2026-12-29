import 'package:material_ui/material_ui.dart';

import '../models/performance_insight.dart';
import '../services/agent_client.dart';
import '../theme/app_theme.dart';

/// Slide 5: Live searchable, sortable list of running Mac processes.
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

  @override
  Widget build(BuildContext context) {
    final agent = widget.agent;
    final processes = _filteredAndSorted(agent.runningProcesses);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Running Processes',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    agent.isConnected
                        ? '${processes.length} active on ${agent.macName}'
                        : 'Demo list — pair to view live Mac processes',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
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
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded),
              tooltip: 'Refresh Processes',
            ),
          ],
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _searchController,
          onChanged: (value) => setState(() => _query = value),
          decoration: InputDecoration(
            hintText: 'Search app name or PID…',
            prefixIcon: const Icon(Icons.search_rounded, color: AppColors.skyDeep),
            suffixIcon: _query.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _query = '');
                    },
                  )
                : null,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: AppColors.surfaceBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: AppColors.surfaceBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: AppColors.skyPrimary, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Text(
              'Sort:',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(width: 8),
            for (final opt in const [
              ('memory', 'RAM %'),
              ('cpu', 'CPU %'),
              ('name', 'Name'),
            ]) ...[
              ChoiceChip(
                label: Text(
                  opt.$2,
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
                selected: _sortBy == opt.$1,
                selectedColor: AppColors.skyTint,
                onSelected: (_) => _changeSort(opt.$1),
              ),
              const SizedBox(width: 6),
            ],
          ],
        ),
        const SizedBox(height: 12),
        if (processes.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: AppTheme.cardDecoration(),
            child: const Text(
              'No matching processes found.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
          )
        else
          for (final proc in processes) ...[
            _ProcessCard(process: proc, highlightCpu: _sortBy == 'cpu'),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class _ProcessCard extends StatelessWidget {
  const _ProcessCard({
    required this.process,
    required this.highlightCpu,
  });

  final ProcessSummary process;
  final bool highlightCpu;

  @override
  Widget build(BuildContext context) {
    final metricBar = highlightCpu
        ? (process.cpuPercent / 100.0).clamp(0.03, 1.0)
        : (process.memoryPercent / 25.0).clamp(0.03, 1.0);
    final isRunning = process.status.toLowerCase() == 'running';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration(radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.skyTint,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  isRunning ? Icons.bolt_rounded : Icons.apps_rounded,
                  size: 18,
                  color: AppColors.skyDeep,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      process.name,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'PID ${process.pid} · ${process.status}${process.memoryMb > 0 ? ' · ${process.memoryMb.round()} MB' : ''}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'RAM ${process.memoryPercent.toStringAsFixed(1)}%',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.skyDeep,
                    ),
                  ),
                  Text(
                    'CPU ${process.cpuPercent.toStringAsFixed(1)}%',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: metricBar,
              minHeight: 5,
              backgroundColor: AppColors.skyTint,
              valueColor: AlwaysStoppedAnimation<Color>(
                highlightCpu ? AppColors.skyPrimary : AppColors.skyBright,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
