import 'dart:io';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:hive/hive.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../shared/utils/failures.dart';
import '../models/task_model.dart';
import 'task_repository.dart';

class TaskRepositoryImpl implements TaskRepository {
  final Dio _dio;
  late final Box<TaskModel> _taskBox;

  TaskRepositoryImpl({Dio? dio}) : _dio = dio ?? DioClient.instance.dio {
    _taskBox = Hive.box<TaskModel>(AppConstants.tasksBox);
  }

  @override
  Future<Either<Failure, List<TaskModel>>> getTasks() {
    return _withRetry(() async {
      final response = await _dio.get(AppConstants.todosEndpoint);
      final raw = response.data as List<dynamic>;
      // Take first 20 to keep UI manageable
      final tasks = raw
          .take(20)
          .map((e) => TaskModel.fromJson(e as Map<String, dynamic>))
          .toList();
      await cacheTasks(tasks);
      return tasks;
    });
  }

  @override
  Future<Either<Failure, TaskModel>> addTask(TaskModel task) {
    return _withRetry(() async {
      final response = await _dio.post(
        AppConstants.todosEndpoint,
        data: task.toJson(),
      );
      // JSONPlaceholder echoes back the data; use our task directly for id
      final created = task.copyWith(
        id: response.data['id']?.toString() ?? task.id,
      );
      await _taskBox.put(created.id, created);
      return created;
    });
  }

  @override
  Future<Either<Failure, TaskModel>> updateTask(TaskModel task) {
    return _withRetry(() async {
      await _dio.patch(
        '${AppConstants.todosEndpoint}/${task.id}',
        data: task.toJson(),
      );
      await _taskBox.put(task.id, task);
      return task;
    });
  }

  @override
  Future<Either<Failure, void>> deleteTask(String taskId) {
    return _withRetry<void>(() async {
      await _dio.delete('${AppConstants.todosEndpoint}/$taskId');
      await _taskBox.delete(taskId);
    });
  }

  @override
  Future<Either<Failure, List<TaskModel>>> getCachedTasks() async {
    try {
      return right(_taskBox.values.toList());
    } catch (e, st) {
      return left(ParseFailure(e.toString(), stackTrace: st));
    }
  }

  @override
  Future<void> cacheTasks(List<TaskModel> tasks) async {
    await _taskBox.putAll({for (final t in tasks) t.id: t});
  }

  Future<Either<Failure, T>> _withRetry<T>(
    Future<T> Function() fn, {
    int maxRetries = AppConstants.maxRetryAttempts,
  }) async {
    int attempt = 0;
    while (true) {
      try {
        return right(await fn());
      } on DioException catch (e, st) {
        final failure = _mapDioError(e, st);

        if (failure is NetworkFailure && attempt < maxRetries) {
          attempt++;
          await Future.delayed(
            Duration(
                seconds: AppConstants.retryDelaySeconds * (1 << (attempt - 1))),
          );
          continue;
        }

        if (failure is NetworkFailure && T == List<TaskModel>) {
          final cached = await getCachedTasks();
          return cached.fold((_) => left(failure), (c) => right(c as T));
        }

        return left(failure);
      } catch (e, st) {
        return left(UnknownFailure(e.toString(), stackTrace: st));
      }
    }
  }

  Failure _mapDioError(DioException e, StackTrace st) {
    if (e.error is SocketException ||
        e.type == DioExceptionType.connectionError) {
      return NetworkFailure('No internet connection', stackTrace: st);
    }
    final code = e.response?.statusCode;
    if (code == 401) return UnauthorizedFailure('Unauthorized', stackTrace: st);
    if (code != null && code >= 400 && code < 500) {
      return ServerFailure('Client error $code',
          statusCode: code, stackTrace: st);
    }
    if (code != null && code >= 500) {
      return ServerFailure('Server error $code',
          statusCode: code, stackTrace: st);
    }
    return UnknownFailure(e.message ?? 'Unknown', stackTrace: st);
  }
}
