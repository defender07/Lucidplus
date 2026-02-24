import 'dart:async';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:smart_task_manager/core/services/connectivity_service.dart';
import 'package:smart_task_manager/features/auth/presentation/providers/auth_providers.dart';
import 'package:smart_task_manager/features/task/data/models/task_model.dart';
import 'package:smart_task_manager/features/task/presentation/providers/state/task_state.dart';
import 'package:smart_task_manager/features/task/presentation/providers/task_providers.dart';

part 'task_notifier.g.dart';

@riverpod
class TaskNotifier extends _$TaskNotifier {
  @override
  FutureOr<TaskState> build() async {
    // Listen for connectivity changes to trigger sync
    ref.listen<AsyncValue<ConnectivityStatus>>(connectivityStatusProvider,
        (previous, next) {
      final isNowConnected = next.value == ConnectivityStatus.isConnected;
      final wasDisconnected =
          previous?.value == ConnectivityStatus.isDisconnected;

      if (isNowConnected && wasDisconnected) {
        _syncAndRefresh();
      }
    });

    return _fetchTasks(skip: 0);
  }

  Future<void> _syncAndRefresh() async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final repository = ref.read(taskRepositoryProvider);
    await repository.syncPendingTasks(user.uid);
    await refresh();
  }

  Future<TaskState> _fetchTasks({required int skip}) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return const TaskState();

    final repository = ref.read(taskRepositoryProvider);
    final limit = state.value?.limit ?? 10;

    final tasks = await repository.getTasks(
      userId: user.uid,
      skip: skip,
      limit: limit,
    );

    final currentTasks = state.value?.tasks ?? [];

    return TaskState(
      tasks: skip == 0 ? tasks : [...currentTasks, ...tasks],
      skip: skip,
      hasMore: tasks.length == limit,
      isLoadingMore: false,
      filter: state.value?.filter ?? TaskFilter.all,
      sort: state.value?.sort ?? TaskSort.createdAt,
      searchQuery: state.value?.searchQuery ?? '',
    );
  }

  Future<void> loadMore() async {
    final currentState = state.value;
    if (currentState == null ||
        currentState.isLoadingMore ||
        !currentState.hasMore) return;

    // Capture skip & limit BEFORE any state mutation to avoid race condition
    final nextSkip = currentState.skip + currentState.limit;

    // Signal loading more without wiping out the existing list
    state = AsyncData(currentState.copyWith(isLoadingMore: true));

    try {
      final nextState = await _fetchTasks(skip: nextSkip);
      state = AsyncData(nextState);
    } catch (e) {
      // Restore previous state and stop loading indicator
      state = AsyncData(currentState.copyWith(isLoadingMore: false));
    }
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetchTasks(skip: 0));
  }

  void setFilter(TaskFilter filter) {
    if (state.value?.filter == filter) return;
    state = AsyncData(state.value!.copyWith(filter: filter));
  }

  void setSort(TaskSort sort) {
    if (state.value?.sort == sort) return;
    state = AsyncData(state.value!.copyWith(sort: sort));
  }

  void setSearchQuery(String query) {
    if (state.value?.searchQuery == query) return;
    state = AsyncData(state.value!.copyWith(searchQuery: query));
  }

  // Optimistic CRUD
  Future<void> addTask(TaskModel task) async {
    // Try stream value first; fall back to synchronous currentUser
    final user = ref.read(authStateProvider).value ??
        ref.read(authRepositoryProvider).currentUser;

    print('🔑 [ADD TASK] user = $user');
    if (user == null) {
      print('❌ [ADD TASK] Aborted — no authenticated user found');
      return;
    }

    print('🚀 [ADD TASK] Starting for user: ${user.uid}');
    final currentState = state.valueOrNull ?? const TaskState();
    final tempId = -1 * DateTime.now().millisecondsSinceEpoch;
    final tempTask = task.copyWith(
      id: tempId,
      isSynced: false,
      createdAt: DateTime.now(),
    );

    // Optimistic Update — show task immediately
    state = AsyncData(currentState.copyWith(
      tasks: [tempTask, ...currentState.tasks],
    ));

    try {
      final repository = ref.read(taskRepositoryProvider);
      print('📡 [ADD TASK] Calling repository.createTask...');
      // Pass original task (not tempTask) so no negative ID leaks to the API
      final newTask = await repository.createTask(userId: user.uid, task: task);
      print(
          '✅ [ADD TASK] Task created: id=${newTask.id}, synced=${newTask.isSynced}');

      if (state.hasValue) {
        state = AsyncData(state.value!.copyWith(
          tasks: state.value!.tasks
              .map((t) => t.id == tempId ? newTask : t)
              .toList(),
        ));
      }
    } catch (e) {
      print('❌ [ADD TASK] Error: $e');
      state = AsyncData(currentState);
      rethrow;
    }
  }

  Future<void> updateTask(TaskModel task) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final currentState = state.valueOrNull;
    if (currentState == null) return;

    // Optimistic Update
    state = AsyncData(currentState.copyWith(
      tasks: currentState.tasks.map((t) => t.id == task.id ? task : t).toList(),
    ));

    try {
      final repository = ref.read(taskRepositoryProvider);
      await repository.updateTask(
        taskId: task.id!,
        userId: user.uid,
        data: task.toJson(),
      );
    } catch (e) {
      state = AsyncData(currentState);
      rethrow;
    }
  }

  Future<void> deleteTask(int taskId) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final currentState = state.valueOrNull;
    if (currentState == null) return;

    // Optimistic Update
    state = AsyncData(currentState.copyWith(
      tasks: currentState.tasks.where((t) => t.id != taskId).toList(),
    ));

    try {
      final repository = ref.read(taskRepositoryProvider);
      await repository.deleteTask(taskId: taskId, userId: user.uid);
    } catch (e) {
      state = AsyncData(currentState);
      rethrow;
    }
  }
}

extension TaskListLogic on List<TaskModel> {
  List<TaskModel> applyFilters({
    required TaskFilter filter,
    required String query,
    required TaskSort sort,
  }) {
    var filtered = List<TaskModel>.from(this);

    // Filter
    if (filter == TaskFilter.completed) {
      filtered = filtered.where((t) => t.isCompleted == true).toList();
    } else if (filter == TaskFilter.pending) {
      filtered = filtered.where((t) => t.isCompleted == false).toList();
    }

    // Search
    if (query.isNotEmpty) {
      final lowercaseQuery = query.toLowerCase();
      filtered = filtered
          .where((t) =>
              t.title.toLowerCase().contains(lowercaseQuery) ||
              t.description.toLowerCase().contains(lowercaseQuery))
          .toList();
    }

    // Sort
    switch (sort) {
      case TaskSort.dueDate:
        filtered.sort((a, b) {
          if (a.dueDate == null) return 1;
          if (b.dueDate == null) return -1;
          return a.dueDate!.compareTo(b.dueDate!);
        });
        break;
      case TaskSort.priority:
        final priorityMap = {'High': 0, 'Medium': 1, 'Low': 2};
        filtered.sort((a, b) => (priorityMap[a.priority] ?? 3)
            .compareTo(priorityMap[b.priority] ?? 3));
        break;
      case TaskSort.createdAt:
        filtered.sort((a, b) {
          if (a.createdAt == null) return 1;
          if (b.createdAt == null) return -1;
          return b.createdAt!.compareTo(a.createdAt!);
        });
        break;
    }

    return filtered;
  }
}
