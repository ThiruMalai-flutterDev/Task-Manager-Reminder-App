import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get/get.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../shared/widgets/loading_indicator.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../bloc/task_bloc.dart';
import '../../bloc/task_event.dart';
import '../../bloc/task_state.dart';
import '../../data/models/task_filter.dart';
import '../../data/models/task_model.dart';
import '../widgets/task_card.dart';

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<TaskBloc>().add(const LoadTasks());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Tasks'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Filter',
            onPressed: _showFilterSheet,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: Get.find<AuthController>().logout,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Get.toNamed(AppConstants.routeAddTask),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          _SearchBar(controller: _searchCtrl),
          Expanded(child: _TaskListBody(searchCtrl: _searchCtrl)),
        ],
      ),
    );
  }

  void _showFilterSheet() {
    final bloc = context.read<TaskBloc>();
    final state = bloc.state;
    final current = state is TaskLoaded ? state.activeFilter : TaskFilter.empty;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _FilterSheet(
        currentFilter: current,
        onApply: (f) => bloc.add(FilterTasks(f)),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  const _SearchBar({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          hintText: 'Search tasks…',
          prefixIcon: const Icon(Icons.search),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
          suffixIcon: controller.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    controller.clear();
                    context.read<TaskBloc>().add(const SearchTasks(''));
                  },
                )
              : null,
        ),
        onChanged: (q) => context.read<TaskBloc>().add(SearchTasks(q)),
      ),
    );
  }
}

class _TaskListBody extends StatelessWidget {
  final TextEditingController searchCtrl;
  const _TaskListBody({required this.searchCtrl});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TaskBloc, TaskState>(
      listener: (ctx, state) {
        if (state is TaskLoaded && state.lastDeleted != null) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            SnackBar(
              content: Text('Deleted: ${state.lastDeleted!.title}'),
              duration: Duration(seconds: AppConstants.undoDeleteSeconds),
              action: SnackBarAction(
                label: 'UNDO',
                onPressed: () =>
                    ctx.read<TaskBloc>().add(const UndoDeleteTask()),
              ),
            ),
          );
        }
        if (state is TaskError) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
      builder: (ctx, state) {
        if (state is TaskLoading) {
          return const Center(child: AppLoadingIndicator());
        }
        if (state is TaskLoaded) {
          if (state.filteredTasks.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.inbox, size: 64, color: Colors.grey),
                  SizedBox(height: 12),
                  Text('No tasks found', style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async =>
                ctx.read<TaskBloc>().add(const RefreshTasks()),
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: 80),
              itemCount: state.filteredTasks.length,
              itemBuilder: (_, i) {
                final task = state.filteredTasks[i];
                return TaskCard(
                  task: task,
                  onTap: () =>
                      Get.toNamed(AppConstants.routeEditTask, arguments: task),
                  onDelete: () => ctx.read<TaskBloc>().add(DeleteTask(task.id)),
                );
              },
            ),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}

class _FilterSheet extends StatefulWidget {
  final TaskFilter currentFilter;
  final void Function(TaskFilter) onApply;
  const _FilterSheet({required this.currentFilter, required this.onApply});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late TaskFilter _filter;

  @override
  void initState() {
    super.initState();
    _filter = widget.currentFilter;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Filter & Sort',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          const Text('Status', style: TextStyle(fontWeight: FontWeight.w600)),
          Wrap(
            spacing: 8,
            children: TaskStatus.values.map((s) {
              final on = _filter.status == s;
              return FilterChip(
                label: Text(s.name),
                selected: on,
                onSelected: (_) => setState(() => _filter =
                    _filter.copyWith(status: on ? null : s, clearStatus: on)),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          const Text('Priority', style: TextStyle(fontWeight: FontWeight.w600)),
          Wrap(
            spacing: 8,
            children: TaskPriority.values.map((p) {
              final on = _filter.priority == p;
              return FilterChip(
                label: Text(p.name),
                selected: on,
                onSelected: (_) => setState(() => _filter = _filter.copyWith(
                    priority: on ? null : p, clearPriority: on)),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          const Text('Due Date', style: TextStyle(fontWeight: FontWeight.w600)),
          Wrap(
            spacing: 8,
            children: DateFilter.values.map((d) {
              return FilterChip(
                label: Text(d.name),
                selected: _filter.dateFilter == d,
                onSelected: (_) =>
                    setState(() => _filter = _filter.copyWith(dateFilter: d)),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    widget.onApply(TaskFilter.empty);
                    Navigator.pop(context);
                  },
                  child: const Text('Clear All'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    widget.onApply(_filter);
                    Navigator.pop(context);
                  },
                  child: const Text('Apply'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
