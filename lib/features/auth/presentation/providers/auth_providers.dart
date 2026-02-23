import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_task_manager/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:smart_task_manager/features/auth/domain/models/user_model.dart';
import 'package:smart_task_manager/features/auth/domain/repositories/auth_repository.dart';
import 'package:smart_task_manager/features/user/presentation/providers/user_providers.dart';

final firebaseAuthProvider = Provider<firebase_auth.FirebaseAuth>((ref) {
  return firebase_auth.FirebaseAuth.instance;
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(ref.watch(firebaseAuthProvider));
});

final authStateProvider = StreamProvider<UserModel?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});
final authControllerProvider =
    AutoDisposeAsyncNotifierProvider<AuthController, void>(AuthController.new);

class AuthController extends AutoDisposeAsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> signIn(String email, String password) async {
    print('🔑 [AUTH] Attempting login: $email');
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final user = await ref
          .read(authRepositoryProvider)
          .signInWithEmail(email, password);
      print('✅ [AUTH] Login successful: ${user?.uid}');
    });
    if (state.hasError) {
      print('❌ [AUTH] Login failed: ${state.error}');
    }
  }

  Future<void> signUp(String email, String password) async {
    print('📝 [AUTH] Attempting signup: $email');
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final user = await ref
          .read(authRepositoryProvider)
          .signUpWithEmail(email, password);
      if (user != null) {
        print(
            '✅ [AUTH] Signup successful, creating Firestore profile: ${user.uid}');
        await ref.read(userRepositoryProvider).createUserProfile(user);

        // UX: Sign out immediately so user is navigated back to Login
        // and can see the "Account Created" message.
        await signOut();
      }
    });
    if (state.hasError) {
      print('❌ [AUTH] Signup failed: ${state.error}');
    }
  }

  Future<void> signOut() async {
    print('🚪 [AUTH] Signing out...');
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authRepositoryProvider).signOut();
      print('✅ [AUTH] Signed out successfully');
    });
  }
}
