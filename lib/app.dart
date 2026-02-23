import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_task_manager/core/theme/app_theme.dart';
import 'package:smart_task_manager/core/storage/local_storage_service.dart';
import 'package:smart_task_manager/features/auth/presentation/providers/auth_providers.dart';
import 'package:smart_task_manager/features/auth/domain/models/user_model.dart';
import 'package:smart_task_manager/features/user/presentation/providers/user_providers.dart';
import 'package:smart_task_manager/features/task/presentation/screens/task_dashboard.dart';
import 'package:smart_task_manager/features/auth/presentation/screens/login_screen.dart';

class SmartTaskManagerApp extends ConsumerWidget {
  const SmartTaskManagerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localTheme = ref.watch(localStorageServiceProvider).getThemeMode();
    final authState = ref.watch(authStateProvider);
    final userProfile = ref.watch(userProfileProvider).value;

    final isDarkMode = userProfile?.themeMode != null
        ? userProfile!.themeMode == 'dark'
        : localTheme;

    return MaterialApp(
      title: 'Smart Task Manager',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: authState.when(
        data: (UserModel? user) {
          if (user != null) return const TaskDashboard();
          return const LoginPage();
        },
        loading: () => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        error: (e, st) => Scaffold(
          body: Center(child: Text('Error: $e')),
        ),
      ),
    );
  }
}
