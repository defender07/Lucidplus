import 'package:smart_task_manager/features/task/data/models/task_model.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'task_state.freezed.dart';

enum TaskFilter { all, completed, pending }

enum TaskSort { dueDate, priority, createdAt }

@freezed
class TaskState with _$TaskState {
  const factory TaskState({
    @Default([]) List<TaskModel> tasks,
    @Default(false) bool isLoadingMore,
    @Default(0) int skip,
    @Default(10) int limit,
    @Default(true) bool hasMore,
    @Default(TaskFilter.all) TaskFilter filter,
    @Default(TaskSort.createdAt) TaskSort sort,
    @Default('') String searchQuery,
    @Default(false) bool isOffline,
  }) = _TaskState;
}
