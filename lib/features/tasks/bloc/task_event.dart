import 'package:equatable/equatable.dart';
import '../data/models/task_filter.dart';
import '../data/models/task_model.dart';

abstract class TaskEvent extends Equatable {
  const TaskEvent();
  @override
  List<Object?> get props => [];
}

class LoadTasks extends TaskEvent {
  const LoadTasks();
}

class RefreshTasks extends TaskEvent {
  const RefreshTasks();
}

class AddTask extends TaskEvent {
  final TaskModel task;
  const AddTask(this.task);
  @override
  List<Object?> get props => [task];
}

class UpdateTask extends TaskEvent {
  final TaskModel task;
  const UpdateTask(this.task);
  @override
  List<Object?> get props => [task];
}

class DeleteTask extends TaskEvent {
  final String taskId;
  const DeleteTask(this.taskId);
  @override
  List<Object?> get props => [taskId];
}

class UndoDeleteTask extends TaskEvent {
  const UndoDeleteTask();
}

class ConfirmDeleteTask extends TaskEvent {
  final String taskId;
  const ConfirmDeleteTask(this.taskId);
  @override
  List<Object?> get props => [taskId];
}

class FilterTasks extends TaskEvent {
  final TaskFilter filter;
  const FilterTasks(this.filter);
  @override
  List<Object?> get props => [filter];
}

class SearchTasks extends TaskEvent {
  final String query;
  const SearchTasks(this.query);
  @override
  List<Object?> get props => [query];
}
