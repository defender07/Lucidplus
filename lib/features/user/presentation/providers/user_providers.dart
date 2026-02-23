import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:smart_task_manager/features/auth/domain/models/user_model.dart';
import 'package:smart_task_manager/features/auth/presentation/providers/auth_providers.dart';
import 'package:smart_task_manager/features/user/data/repositories/user_repository_impl.dart';
import 'package:smart_task_manager/features/user/domain/repositories/user_repository.dart';

part 'user_providers.g.dart';

final firebaseFirestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final userRepositoryProvider = Provider<UserRepository>((ref) {
  final firestore = ref.watch(firebaseFirestoreProvider);
  return UserRepositoryImpl(firestore);
});

@riverpod
Stream<UserModel?> userProfile(Ref ref) {
  final authState = ref.watch(authStateProvider).value;
  if (authState == null) return Stream.value(null);

  final repository = ref.watch(userRepositoryProvider);
  return repository.watchUserProfile(authState.uid);
}

@riverpod
class UserController extends _$UserController {
  @override
  FutureOr<void> build() async {}

  Future<void> updateEmail(String email) async {
    final profile = ref.read(userProfileProvider).value;
    if (profile == null) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      // 1. Update Email in Authentication
      await ref.read(authRepositoryProvider).updateEmail(email);

      // 2. Update Email in Firestore profile
      final updatedProfile = profile.copyWith(email: email);
      await ref.read(userRepositoryProvider).updateUserProfile(updatedProfile);
    });
  }

  Future<void> updateDisplayName(String name) async {
    final profile = ref.read(userProfileProvider).value;
    if (profile == null) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final updatedProfile = profile.copyWith(displayName: name);
      await ref.read(userRepositoryProvider).updateUserProfile(updatedProfile);
    });
  }

  Future<void> toggleTheme(bool isDark) async {
    final authState = ref.read(authStateProvider).value;
    if (authState == null) return;

    final themeMode = isDark ? 'dark' : 'light';
    await ref
        .read(userRepositoryProvider)
        .updateThemeMode(authState.uid, themeMode);
  }
}
