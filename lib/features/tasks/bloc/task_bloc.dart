// lib/features/tasks/bloc/task_bloc.dart

import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rxdart/rxdart.dart';
import '../../../core/constants/app_constants.dart';
import '../data/models/task_filter.dart';
import '../data/models/task_model.dart';
import '../data/repositories/task_repository.dart';
import 'task_event.dart';
import 'task_state.dart';

/// Debounce transformer using rxdart - 300ms debounce for search events.
EventTransformer<E> _debounceTransformer<E>(Duration duration) {
  return (events, mapper) => events.debounceTime(duration).switchMap(mapper);
}

class TaskBloc extends Bloc<TaskEvent, TaskState> {
  final TaskRepository _repository;

  /// Active undo countdown timer. Cancelled if UndoDeleteTask arrives.
  Timer? _undoTimer;

  /// The taskId currently pending final deletion (within undo window).
  String? _pendingDeleteId;

  TaskBloc({required TaskRepository repository})
      : _repository = repository,
        super(const TaskInitial()) {
    on<LoadTasks>(_onLoadTasks);
    on<RefreshTasks>(_onLoadTasks);
    on<AddTask>(_onAddTask);
    on<UpdateTask>(_onUpdateTask);
    on<DeleteTask>(_onDeleteTask);
    on<UndoDeleteTask>(_onUndoDeleteTask);
    on<ConfirmDeleteTask>(_onConfirmDeleteTask);
    on<FilterTasks>(_onFilterTasks);
    on<SearchTasks>(
      _onSearchTasks,
      transformer: _debounceTransformer(
        const Duration(milliseconds: AppConstants.searchDebounceMs),
      ),
    );
  }

  @override
  Future<void> close() {
    _undoTimer?.cancel();
    return super.close();
  }

  // ── Event Handlers ────────────────────────────────────────────────────────

  Future<void> _onLoadTasks(TaskEvent event, Emitter<TaskState> emit) async {
    emit(const TaskLoading());

    final result = await _repository.getTasks();
    result.fold(
      (failure) => emit(TaskError(failure.message)),
      (tasks) => emit(TaskLoaded(
        allTasks: tasks,
        filteredTasks: _applyFilter(tasks, TaskFilter.empty),
        activeFilter: TaskFilter.empty,
      )),
    );
  }

  Future<void> _onAddTask(AddTask event, Emitter<TaskState> emit) async {
    final current = _asLoaded;
    if (current == null) return;

    final result = await _repository.addTask(event.task);
    result.fold(
      (failure) => emit(TaskError(failure.message)),
      (created) {
        final updated = [...current.allTasks, created];
        emit(current.copyWith(
          allTasks: updated,
          filteredTasks: _applyFilter(updated, current.activeFilter),
        ));
      },
    );
  }

  Future<void> _onUpdateTask(UpdateTask event, Emitter<TaskState> emit) async {
    final current = _asLoaded;
    if (current == null) return;

    final result = await _repository.updateTask(event.task);
    result.fold(
      (failure) => emit(TaskError(failure.message)),
      (updated) {
        final tasks = current.allTasks
            .map((t) => t.id == updated.id ? updated : t)
            .toList();
        emit(current.copyWith(
          allTasks: tasks,
          filteredTasks: _applyFilter(tasks, current.activeFilter),
        ));
      },
    );
  }

  /// Soft-delete: removes from UI immediately, starts 5-second undo window.
  ///
  /// Q: How to handle a second delete while the first timer is running?
  /// A: Commit the first delete immediately before starting the new timer.
  ///    This ensures only ONE task is in the pending-undo state at a time.
  Future<void> _onDeleteTask(DeleteTask event, Emitter<TaskState> emit) async {
    final current = _asLoaded;
    if (current == null) return;

    // If a previous delete is still in the undo window, commit it first.
    if (_pendingDeleteId != null && (_undoTimer?.isActive ?? false)) {
      _undoTimer!.cancel();
      await _repository.deleteTask(_pendingDeleteId!);
    }

    // Find the task to soft-delete
    final idx = current.allTasks.indexWhere((t) => t.id == event.taskId);
    if (idx == -1) return;

    final taskToDelete = current.allTasks[idx];
    final remaining = List<TaskModel>.from(current.allTasks)..removeAt(idx);

    _pendingDeleteId = event.taskId;

    emit(current.copyWith(
      allTasks: remaining,
      filteredTasks: _applyFilter(remaining, current.activeFilter),
      lastDeleted: taskToDelete,
    ));

    // Start 5-second countdown; fires ConfirmDeleteTask on expiry.
    _undoTimer = Timer(
      Duration(seconds: AppConstants.undoDeleteSeconds),
      () => add(ConfirmDeleteTask(event.taskId)),
    );
  }

  void _onUndoDeleteTask(UndoDeleteTask event, Emitter<TaskState> emit) {
    _undoTimer?.cancel();
    _undoTimer = null;
    _pendingDeleteId = null;

    final current = _asLoaded;
    if (current == null || current.lastDeleted == null) return;

    final restored = [...current.allTasks, current.lastDeleted!];
    emit(current.copyWith(
      allTasks: restored,
      filteredTasks: _applyFilter(restored, current.activeFilter),
      clearLastDeleted: true,
    ));
  }

  Future<void> _onConfirmDeleteTask(
      ConfirmDeleteTask event, Emitter<TaskState> emit) async {
    _pendingDeleteId = null;
    final current = _asLoaded;
    if (current == null) return;

    // Now actually hit the DELETE API and clear from cache.
    await _repository.deleteTask(event.taskId);
    emit(current.copyWith(clearLastDeleted: true));
  }

  void _onFilterTasks(FilterTasks event, Emitter<TaskState> emit) {
    final current = _asLoaded;
    if (current == null) return;

    emit(current.copyWith(
      filteredTasks: _applyFilter(current.allTasks, event.filter),
      activeFilter: event.filter,
    ));
  }

  void _onSearchTasks(SearchTasks event, Emitter<TaskState> emit) {
    final current = _asLoaded;
    if (current == null) return;

    final newFilter = current.activeFilter.copyWith(searchQuery: event.query);
    emit(current.copyWith(
      filteredTasks: _applyFilter(current.allTasks, newFilter),
      activeFilter: newFilter,
    ));
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  TaskLoaded? get _asLoaded => state is TaskLoaded ? state as TaskLoaded : null;

  /// ALL filter/sort logic lives here — never in a widget.
  List<TaskModel> _applyFilter(List<TaskModel> tasks, TaskFilter filter) {
    var result = tasks.toList();

    if (filter.status != null) {
      result = result.where((t) => t.status == filter.status).toList();
    }

    if (filter.priority != null) {
      result = result.where((t) => t.priority == filter.priority).toList();
    }

    final now = DateTime.now();
    switch (filter.dateFilter) {
      case DateFilter.today:
        result = result
            .where((t) =>
                t.dueDate.year == now.year &&
                t.dueDate.month == now.month &&
                t.dueDate.day == now.day)
            .toList();
        break;
      case DateFilter.thisWeek:
        final weekEnd = now.add(const Duration(days: 7));
        result = result
            .where((t) =>
                t.dueDate.isAfter(now) && t.dueDate.isBefore(weekEnd))
            .toList();
        break;
      case DateFilter.overdue:
        result = result.where((t) => t.isOverdue).toList();
        break;
      case DateFilter.all:
        break;
    }

    if (filter.searchQuery.isNotEmpty) {
      final q = filter.searchQuery.toLowerCase();
      result =
          result.where((t) => t.title.toLowerCase().contains(q)).toList();
    }

    result.sort((a, b) {
      int cmp;
      switch (filter.sortBy) {
        case SortBy.dueDate:
          cmp = a.dueDate.compareTo(b.dueDate);
          break;
        case SortBy.priority:
          cmp = b.priority.index.compareTo(a.priority.index);
          break;
        case SortBy.createdAt:
          cmp = a.createdAt.compareTo(b.createdAt);
          break;
      }
      return filter.sortAscending ? cmp : -cmp;
    });

    return result;
  }
}
