import 'package:equatable/equatable.dart';

enum TaskPriority { low, medium, high }

enum TaskStatus { pending, inProgress, done, overdue }

class TaskModel extends Equatable {
  final String id;
  final String title;
  final String description;
  final DateTime dueDate;
  final TaskPriority priority;
  final TaskStatus status;
  final DateTime createdAt;
  final bool completed;

  const TaskModel({
    required this.id,
    required this.title,
    required this.description,
    required this.dueDate,
    required this.priority,
    required this.status,
    required this.createdAt,
    this.completed = false,
  });

  /// Maps JSONPlaceholder /todos response to TaskModel.
  factory TaskModel.fromJson(Map<String, dynamic> json) {
    final index = (json['id'] as int? ?? 0);
    return TaskModel(
      id: json['id']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      description: json['body'] as String? ?? '',
      dueDate: DateTime.now().add(Duration(days: index % 7)),
      priority: TaskPriority.values[index % 3],
      status: (json['completed'] as bool? ?? false)
          ? TaskStatus.done
          : TaskStatus.pending,
      createdAt: DateTime.now(),
      completed: json['completed'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': description,
        'dueDate': dueDate.toIso8601String(),
        'priority': priority.index,
        'status': status.index,
        'createdAt': createdAt.toIso8601String(),
        'completed': completed,
      };

  bool get isOverdue =>
      DateTime.now().isAfter(dueDate) && status != TaskStatus.done;

  TaskModel copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? dueDate,
    TaskPriority? priority,
    TaskStatus? status,
    DateTime? createdAt,
    bool? completed,
  }) {
    return TaskModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dueDate: dueDate ?? this.dueDate,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      completed: completed ?? this.completed,
    );
  }

  @override
  List<Object?> get props =>
      [id, title, description, dueDate, priority, status, createdAt, completed];
}
