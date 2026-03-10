import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import '../../../core/network/dio_client.dart';
import '../models/task_model.dart';
import 'task_repository.dart';

class TaskRepositoryImpl implements TaskRepository {
  @override
  Future<Either<String, List<TaskModel>>> fetchTasks() async {
    try {
      final response = await DioClient.instance.dio.get("/todos");

      final tasks =
          (response.data as List).map((e) => TaskModel.fromJson(e)).toList();

      return Right(tasks);
    } catch (e) {
      return Left("Network Error");
    }
  }
}
