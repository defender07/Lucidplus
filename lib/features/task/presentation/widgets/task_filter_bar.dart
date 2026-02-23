import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_task_manager/features/task/presentation/providers/state/task_state.dart';
import 'package:smart_task_manager/features/task/presentation/providers/task_notifier.dart';

class TaskFilterBar extends ConsumerWidget {
  const TaskFilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final taskState = ref.watch(taskNotifierProvider);
    final currentFilter = taskState.value?.filter ?? TaskFilter.all;
    final currentSort = taskState.value?.sort ?? TaskSort.createdAt;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          FilterChip(
            label: const Text('All'),
            selected: currentFilter == TaskFilter.all,
            onSelected: (_) => ref
                .read(taskNotifierProvider.notifier)
                .setFilter(TaskFilter.all),
          ),
          const SizedBox(width: 8),
          FilterChip(
            label: const Text('Pending'),
            selected: currentFilter == TaskFilter.pending,
            onSelected: (_) => ref
                .read(taskNotifierProvider.notifier)
                .setFilter(TaskFilter.pending),
          ),
          const SizedBox(width: 8),
          FilterChip(
            label: const Text('Completed'),
            selected: currentFilter == TaskFilter.completed,
            onSelected: (_) => ref
                .read(taskNotifierProvider.notifier)
                .setFilter(TaskFilter.completed),
          ),
          const VerticalDivider(),
          PopupMenuButton<TaskSort>(
            initialValue: currentSort,
            icon: const Icon(Icons.sort),
            onSelected: (sort) =>
                ref.read(taskNotifierProvider.notifier).setSort(sort),
            itemBuilder: (context) => [
              const PopupMenuItem(
                  value: TaskSort.createdAt, child: Text('Sort by Created')),
              const PopupMenuItem(
                  value: TaskSort.dueDate, child: Text('Sort by Due Date')),
              const PopupMenuItem(
                  value: TaskSort.priority, child: Text('Sort by Priority')),
            ],
          ),
        ],
      ),
    );
  }
}
