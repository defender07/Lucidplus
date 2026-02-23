import 'package:smart_task_manager/features/task/data/models/task_model.dart';

abstract class TaskRepository {
  Future<List<TaskModel>> getTasks(
      {required String userId, int skip = 0, int limit = 100});
  Future<TaskModel> getTaskById({required int taskId, required String userId});
  Future<TaskModel> createTask(
      {required String userId, required TaskModel task});
  Future<TaskModel> updateTask(
      {required int taskId,
      required String userId,
      required Map<String, dynamic> data});
  Future<void> deleteTask({required int taskId, required String userId});
  Future<void> syncPendingTasks(String userId);
}
