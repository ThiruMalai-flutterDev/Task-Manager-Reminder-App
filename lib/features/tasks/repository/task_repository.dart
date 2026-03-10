
import 'package:dartz/dartz.dart';
import '../models/task_model.dart';

abstract class TaskRepository {
  Future<Either<String,List<TaskModel>>> fetchTasks();
}
