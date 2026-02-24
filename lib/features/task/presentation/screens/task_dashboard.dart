import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_task_manager/core/services/connectivity_service.dart';
import 'package:smart_task_manager/features/task/presentation/providers/task_notifier.dart';
import 'package:smart_task_manager/core/error/app_exception.dart';
import 'package:smart_task_manager/features/user/presentation/screens/profile_screen.dart';
import 'package:smart_task_manager/features/task/presentation/widgets/offline_banner.dart';
import 'package:smart_task_manager/features/task/presentation/widgets/task_search_bar.dart';
import 'package:smart_task_manager/features/task/presentation/widgets/task_filter_bar.dart';
import 'package:smart_task_manager/features/task/presentation/widgets/task_tile.dart';
import 'package:smart_task_manager/features/task/presentation/widgets/add_task_dialog.dart';
import 'package:smart_task_manager/features/auth/presentation/providers/auth_providers.dart';
import 'package:smart_task_manager/features/user/presentation/providers/user_providers.dart';

class TaskDashboard extends ConsumerStatefulWidget {
  const TaskDashboard({super.key});

  @override
  ConsumerState<TaskDashboard> createState() => _TaskDashboardState();
}

class _TaskDashboardState extends ConsumerState<TaskDashboard> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(taskNotifierProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final taskState = ref.watch(taskNotifierProvider);
    final connectivity = ref.watch(connectivityStatusProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Tasks',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: Icon(
              connectivity == ConnectivityStatus.isDisconnected
                  ? Icons.wifi_off_rounded
                  : Icons.wifi_rounded,
              size: 20,
              color: connectivity == ConnectivityStatus.isDisconnected
                  ? Colors.orange
                  : Colors.green,
            ),
            onPressed: null, // Just an indicator
          ),
          IconButton(
            icon: Icon(Theme.of(context).brightness == Brightness.dark
                ? Icons.light_mode_rounded
                : Icons.dark_mode_rounded),
            onPressed: () {
              final isDark = Theme.of(context).brightness == Brightness.dark;
              ref.read(userControllerProvider.notifier).toggleTheme(!isDark);
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.account_circle_outlined),
            padding: EdgeInsets.zero,
            onSelected: (value) {
              if (value == 'profile') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const ProfileScreen()),
                );
              } else if (value == 'logout') {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Sign Out'),
                    content: const Text('Are you sure you want to sign out?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                          ref.read(authControllerProvider.notifier).signOut();
                        },
                        child: const Text('Sign Out',
                            style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                );
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'profile',
                child: Row(
                  children: [
                    Icon(Icons.person_outline_rounded, size: 20),
                    SizedBox(width: 12),
                    Text('My Profile'),
                  ],
                ),
              ),
              // const PopupMenuItem(
              //   value: 'logout',
              //   child: Row(
              //     children: [
              //       Icon(Icons.logout_rounded, size: 20, color: Colors.red),
              //       SizedBox(width: 12),
              //       Text('Logout', style: TextStyle(color: Colors.red)),
              //     ],
              //   ),
              // ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          OfflineBanner(connectivity: connectivity),
          TaskSearchBar(controller: _searchController),
          const TaskFilterBar(),
          Expanded(
            child: taskState.when(
              data: (state) {
                final filteredTasks = state.tasks.applyFilters(
                  filter: state.filter,
                  query: state.searchQuery,
                  sort: state.sort,
                );

                if (filteredTasks.isEmpty) {
                  return _buildEmptyState();
                }

                return RefreshIndicator(
                  onRefresh: () =>
                      ref.read(taskNotifierProvider.notifier).refresh(),
                  child: ListView.builder(
                    controller: _scrollController,
                    itemCount: filteredTasks.length + 1, // +1 for footer
                    itemBuilder: (context, index) {
                      if (index == filteredTasks.length) {
                        if (state.isLoadingMore) {
                          // Loading next page
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20.0),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        } else if (!state.hasMore) {
                          // All tasks loaded
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 20.0),
                            child: Center(
                              child: Text(
                                '— All tasks loaded —',
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          );
                        }
                        // hasMore == true but not currently loading — empty spacer
                        return const SizedBox.shrink();
                      }
                      return TaskTile(task: filteredTasks[index]);
                    },
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => _buildErrorState(err),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddTaskDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primaryContainer
                      .withOpacity(0.4),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.task_alt_rounded,
                  size: 64,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'All caught up!',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'You have no tasks for the current filter. Relax or add a new one to stay productive.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () => _showAddTaskDialog(context),
                icon: const Icon(Icons.add),
                label: const Text('Create New Task'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(Object err) {
    String title = 'Something went wrong';
    String message = err.toString();
    IconData icon = Icons.error_outline;

    if (err is NetworkException) {
      title = 'Connection Error';
      icon = Icons.wifi_off_rounded;
    } else if (err is ServerException) {
      title = 'Server Busy';
      icon = Icons.cloud_off_rounded;
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 64, color: Colors.red[300]),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(message,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[600])),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () =>
                  ref.read(taskNotifierProvider.notifier).refresh(),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddTaskDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const AddTaskDialog(),
    );
  }
}
