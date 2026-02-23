import 'package:smart_task_manager/features/auth/domain/models/user_model.dart';

abstract class AuthRepository {
  Stream<UserModel?> get authStateChanges;
  Future<UserModel?> signInWithEmail(String email, String password);
  Future<UserModel?> signUpWithEmail(String email, String password);
  Future<void> updateEmail(String newEmail);
  Future<void> signOut();
  UserModel? get currentUser;
}
