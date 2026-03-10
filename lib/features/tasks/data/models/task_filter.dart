import 'package:equatable/equatable.dart';
import 'task_model.dart';

enum SortBy { dueDate, priority, createdAt }

enum DateFilter { all, today, thisWeek, overdue }

class TaskFilter extends Equatable {
  final TaskStatus? status;
  final TaskPriority? priority;
  final DateFilter dateFilter;
  final SortBy sortBy;
  final bool sortAscending;
  final String searchQuery;

  const TaskFilter({
    this.status,
    this.priority,
    this.dateFilter = DateFilter.all,
    this.sortBy = SortBy.createdAt,
    this.sortAscending = false,
    this.searchQuery = '',
  });

  static const empty = TaskFilter();

  bool get hasActiveFilters =>
      status != null ||
      priority != null ||
      dateFilter != DateFilter.all ||
      searchQuery.isNotEmpty;

  TaskFilter copyWith({
    TaskStatus? status,
    TaskPriority? priority,
    DateFilter? dateFilter,
    SortBy? sortBy,
    bool? sortAscending,
    String? searchQuery,
    bool clearStatus = false,
    bool clearPriority = false,
  }) {
    return TaskFilter(
      status: clearStatus ? null : (status ?? this.status),
      priority: clearPriority ? null : (priority ?? this.priority),
      dateFilter: dateFilter ?? this.dateFilter,
      sortBy: sortBy ?? this.sortBy,
      sortAscending: sortAscending ?? this.sortAscending,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }

  @override
  List<Object?> get props =>
      [status, priority, dateFilter, sortBy, sortAscending, searchQuery];
}
