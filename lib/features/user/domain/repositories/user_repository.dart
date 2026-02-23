import 'package:smart_task_manager/features/auth/domain/models/user_model.dart';

abstract class UserRepository {
  Stream<UserModel?> watchUserProfile(String uid);
  Future<void> createUserProfile(UserModel user);
  Future<void> updateUserProfile(UserModel user);
  Future<void> updateThemeMode(String uid, String themeMode);
}
