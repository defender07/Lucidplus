import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smart_task_manager/features/task/data/models/task_model.dart';

class LocalStorageService {
  static const String settingsBoxName = 'settings';
  static const String tasksBoxName = 'tasks';
  static const String themeKey = 'themeMode';

  Future<void> init() async {
    await Hive.initFlutter();
    Hive.registerAdapter(TaskModelAdapter());
    await Hive.openBox(settingsBoxName);
    await Hive.openBox<TaskModel>(tasksBoxName);
  }

  Future<void> saveThemeMode(bool isDarkMode) async {
    final box = Hive.box(settingsBoxName);
    await box.put(themeKey, isDarkMode);
  }

  bool getThemeMode() {
    final box = Hive.box(settingsBoxName);
    return box.get(themeKey, defaultValue: false);
  }
}

final localStorageServiceProvider = Provider((ref) => LocalStorageService());
