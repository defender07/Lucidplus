import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_task_manager/core/network/dio_provider.dart';
import 'package:smart_task_manager/features/task/data/models/task_model.dart';
import 'package:smart_task_manager/features/task/data/repositories/task_repository_impl.dart';
import 'package:smart_task_manager/features/task/domain/repositories/task_repository.dart';

import 'package:hive_flutter/hive_flutter.dart';
import 'package:smart_task_manager/core/storage/local_storage_service.dart';

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  final dio = ref.watch(dioProvider);
  final taskBox = Hive.box<TaskModel>(LocalStorageService.tasksBoxName);
  return TaskRepositoryImpl(dio, taskBox);
});

// Provider for fetching tasks with pagination
final taskListProvider = AutoDisposeFutureProviderFamily<List<TaskModel>,
    ({String userId, int skip, int limit})>((ref, arg) async {
  final repository = ref.watch(taskRepositoryProvider);
  return repository.getTasks(
      userId: arg.userId, skip: arg.skip, limit: arg.limit);
});

// A notifier to manage the creation, update and deletion of tasks
final taskActionProvider =
    AutoDisposeAsyncNotifierProvider<TaskActionNotifier, void>(
        TaskActionNotifier.new);

class TaskActionNotifier extends AutoDisposeAsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> createTask(String userId, TaskModel task) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref
        .read(taskRepositoryProvider)
        .createTask(userId: userId, task: task));
  }

  Future<void> updateTask(
      int taskId, String userId, Map<String, dynamic> data) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref
        .read(taskRepositoryProvider)
        .updateTask(taskId: taskId, userId: userId, data: data));
  }

  Future<void> deleteTask(int taskId, String userId) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref
        .read(taskRepositoryProvider)
        .deleteTask(taskId: taskId, userId: userId));
  }
}
