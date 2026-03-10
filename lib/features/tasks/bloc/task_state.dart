import 'package:equatable/equatable.dart';
import '../data/models/task_filter.dart';
import '../data/models/task_model.dart';

abstract class TaskState extends Equatable {
  const TaskState();
  @override
  List<Object?> get props => [];
}

class TaskInitial extends TaskState {
  const TaskInitial();
}

class TaskLoading extends TaskState {
  const TaskLoading();
}

class TaskLoaded extends TaskState {
  /// All tasks from the API / cache.
  final List<TaskModel> allTasks;

  /// Computed inside BLoC — the widget NEVER filters directly.
  final List<TaskModel> filteredTasks;

  final TaskFilter activeFilter;

  /// Non-null during the 5-second undo window after a soft-delete.
  final TaskModel? lastDeleted;

  const TaskLoaded({
    required this.allTasks,
    required this.filteredTasks,
    required this.activeFilter,
    this.lastDeleted,
  });

  TaskLoaded copyWith({
    List<TaskModel>? allTasks,
    List<TaskModel>? filteredTasks,
    TaskFilter? activeFilter,
    TaskModel? lastDeleted,
    bool clearLastDeleted = false,
  }) {
    return TaskLoaded(
      allTasks: allTasks ?? this.allTasks,
      filteredTasks: filteredTasks ?? this.filteredTasks,
      activeFilter: activeFilter ?? this.activeFilter,
      lastDeleted: clearLastDeleted ? null : (lastDeleted ?? this.lastDeleted),
    );
  }

  @override
  List<Object?> get props =>
      [allTasks, filteredTasks, activeFilter, lastDeleted];
}

class TaskError extends TaskState {
  final String message;
  const TaskError(this.message);
  @override
  List<Object?> get props => [message];
}
