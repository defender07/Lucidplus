import 'package:dio/dio.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:smart_task_manager/core/error/app_exception.dart';
import 'package:smart_task_manager/core/network/api_endpoints.dart';
import 'package:smart_task_manager/features/task/data/models/task_model.dart';
import 'package:smart_task_manager/features/task/domain/repositories/task_repository.dart';

class TaskRepositoryImpl implements TaskRepository {
  final Dio _dio;
  final Box<TaskModel> _taskBox;

  TaskRepositoryImpl(this._dio, this._taskBox);

  @override
  Future<TaskModel> createTask(
      {required String userId, required TaskModel task}) async {
    final localId = task.id ?? -1 * DateTime.now().millisecondsSinceEpoch;
    final localTask = task.copyWith(id: localId, isSynced: false);

    try {
      print('💾 [CREATE TASK] Saving locally with key: $localId');
      await _taskBox.put(localId.toString(), localTask);
      print('💾 [CREATE TASK] Local save OK');
    } catch (e) {
      print('❌ [CREATE TASK] Hive put failed: $e');
      print('❌ [CREATE TASK] Box isOpen: ${_taskBox.isOpen}');
      throw CacheException('Failed to save task locally: $e');
    }

    try {
      // Build the request body with only the fields the API expects
      final requestBody = <String, dynamic>{
        'title': task.title,
        'description': task.description,
        'is_completed': task.isCompleted,
        'priority': task.priority,
        'category': task.category,
        if (task.dueDate != null) 'due_date': task.dueDate!.toIso8601String(),
      };

      print('📤 [CREATE TASK] POST /tasks/?user_id=$userId');
      print('📤 [CREATE TASK] Body: $requestBody');

      final response = await _dio.post(
        '/tasks/?user_id=$userId',
        data: requestBody,
      );

      print('✅ [CREATE TASK] Response: ${response.data}');

      final newTask =
          TaskModel.fromJson(response.data['data'] as Map<String, dynamic>);

      // Delete temporary local task and save one from server
      await _taskBox.delete(localId.toString());
      await _taskBox.put(newTask.id.toString(), newTask);
      return newTask;
    } on DioException catch (e) {
      print('❌ [CREATE TASK] DioException: ${e.message}');
      print('❌ [CREATE TASK] Status: ${e.response?.statusCode}');
      print('❌ [CREATE TASK] Response body: ${e.response?.data}');
      return localTask;
    } catch (e) {
      print('❌ [CREATE TASK] Unexpected error: $e');
      return localTask;
    }
  }

  @override
  Future<void> deleteTask({required int taskId, required String userId}) async {
    try {
      final endpoint = ApiEndpoints.taskById(taskId, userId);
      print('🗑️ [DELETE TASK] DELETE $endpoint');

      final response = await _dio.delete(endpoint);
      print('✅ [DELETE TASK] Response: ${response.data}');

      await _taskBox.delete(taskId.toString());
    } on DioException catch (e) {
      print('⚠️ [OFFLINE] Server delete failed, removing local: $e');
      await _taskBox.delete(taskId.toString());
    } catch (e) {
      await _taskBox.delete(taskId.toString());
    }
  }

  @override
  Future<TaskModel> getTaskById(
      {required int taskId, required String userId}) async {
    try {
      final response = await _dio.get(ApiEndpoints.taskById(taskId, userId));
      final task =
          TaskModel.fromJson(response.data['data'] as Map<String, dynamic>);
      await _taskBox.put(task.id.toString(), task);
      return task;
    } on DioException catch (e) {
      final cachedTask = _taskBox.get(taskId.toString());
      if (cachedTask != null) return cachedTask;
      throw _mapDioError(e);
    } catch (e) {
      final cachedTask = _taskBox.get(taskId.toString());
      if (cachedTask != null) return cachedTask;
      throw GeneralException();
    }
  }

  @override
  Future<List<TaskModel>> getTasks(
      {required String userId, int skip = 0, int limit = 10}) async {
    try {
      final response = await _dio.get(
        ApiEndpoints.listTasks(uid: userId, skip: skip, limit: limit),
      );
      final data = response.data['data'] as List<dynamic>;
      final tasks = data
          .map((e) => TaskModel.fromJson(e as Map<String, dynamic>))
          .toList();

      // On a full refresh (skip == 0), clear only synced tasks from cache.
      // On paginated fetches, just merge the new tasks into the cache.
      if (skip == 0) {
        final unsyncedTasks =
            _taskBox.values.where((t) => t.isSynced == false).toList();
        await _taskBox.clear();

        for (var task in tasks) {
          await _taskBox.put(task.id.toString(), task);
        }
        for (var task in unsyncedTasks) {
          await _taskBox.put(task.id.toString(), task);
        }

        return [...unsyncedTasks, ...tasks];
      } else {
        // Subsequent pages: just merge into cache without clearing
        for (var task in tasks) {
          await _taskBox.put(task.id.toString(), task);
        }
        return tasks;
      }
    } on DioException catch (e) {
      print('⚠️ [API] Fetch failed, returning cached page: $e');
      // Return a slice of cached tasks that corresponds to skip/limit
      final allCached = _taskBox.values.toList();
      final end = (skip + limit).clamp(0, allCached.length);
      if (skip >= allCached.length) return [];
      return allCached.sublist(skip, end);
    } catch (e) {
      final allCached = _taskBox.values.toList();
      final end = (skip + limit).clamp(0, allCached.length);
      if (skip >= allCached.length) return [];
      return allCached.sublist(skip, end);
    }
  }

  @override
  Future<TaskModel> updateTask({
    required int taskId,
    required String userId,
    required Map<String, dynamic> data,
  }) async {
    final currentTask = _taskBox.get(taskId.toString());
    if (currentTask != null) {
      final updatedLocal = currentTask.copyWith(isSynced: false).copyWith(
            title: data['title'] as String?,
            description: data['description'] as String?,
            isCompleted: data['is_completed'] as bool?,
            priority: data['priority'] as String?,
            category: data['category'] as String?,
          );
      await _taskBox.put(taskId.toString(), updatedLocal);
    }

    try {
      final endpoint = ApiEndpoints.taskById(taskId, userId);
      print('📤 [UPDATE TASK] PUT $endpoint');
      print('📤 [UPDATE TASK] Body: $data');

      final response = await _dio.put(
        endpoint,
        data: data,
      );

      print('✅ [UPDATE TASK] Response: ${response.data}');

      final updatedTask =
          TaskModel.fromJson(response.data['data'] as Map<String, dynamic>);
      await _taskBox.put(updatedTask.id.toString(), updatedTask);
      return updatedTask;
    } on DioException catch (e) {
      print('⚠️ [OFFLINE] Update saved locally: $e');
      return _taskBox.get(taskId.toString())!;
    } catch (e) {
      return _taskBox.get(taskId.toString())!;
    }
  }

  @override
  Future<void> syncPendingTasks(String userId) async {
    final unsynced = _taskBox.values.where((t) => t.isSynced == false).toList();
    if (unsynced.isEmpty) return;

    for (var task in unsynced) {
      try {
        if (task.id! < 0) {
          await createTask(userId: userId, task: task);
        } else {
          await updateTask(
            taskId: task.id!,
            userId: userId,
            data: task.toJson(),
          );
        }
      } catch (e) {
        print('❌ [SYNC] Failed to sync task ${task.id}: $e');
      }
    }
  }

  AppException _mapDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return NetworkException(
            'Connection timed out. Please check your internet.');
      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode;
        return ServerException(
            'Server error ($statusCode)', statusCode?.toString());
      case DioExceptionType.cancel:
        return GeneralException('Request was cancelled');
      default:
        return NetworkException('Network error occurred');
    }
  }
}
