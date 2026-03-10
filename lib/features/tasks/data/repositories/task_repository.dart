import 'package:dartz/dartz.dart';
import '../../../../shared/utils/failures.dart';
import '../models/task_model.dart';

abstract class TaskRepository {
  Future<Either<Failure, List<TaskModel>>> getTasks();
  Future<Either<Failure, TaskModel>> addTask(TaskModel task);
  Future<Either<Failure, TaskModel>> updateTask(TaskModel task);
  Future<Either<Failure, void>> deleteTask(String taskId);
  Future<Either<Failure, List<TaskModel>>> getCachedTasks();
  Future<void> cacheTasks(List<TaskModel> tasks);
}
