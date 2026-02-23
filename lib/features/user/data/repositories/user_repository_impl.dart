import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smart_task_manager/core/error/app_exception.dart';
import 'package:smart_task_manager/features/auth/domain/models/user_model.dart';
import 'package:smart_task_manager/features/user/domain/repositories/user_repository.dart';

class UserRepositoryImpl implements UserRepository {
  final FirebaseFirestore _firestore;

  UserRepositoryImpl(this._firestore);

  CollectionReference<Map<String, dynamic>> get _usersCollection =>
      _firestore.collection('users');

  @override
  Stream<UserModel?> watchUserProfile(String uid) {
    return _usersCollection.doc(uid).snapshots().map((snapshot) {
      if (snapshot.exists && snapshot.data() != null) {
        return UserModel.fromMap(snapshot.data()!);
      }
      return null;
    });
  }

  @override
  Future<void> createUserProfile(UserModel user) async {
    try {
      await _usersCollection
          .doc(user.uid)
          .set(user.toMap(), SetOptions(merge: true));
    } on FirebaseException catch (e) {
      throw ServerException(e.message ?? 'Failed to create profile', e.code);
    } catch (e) {
      throw GeneralException();
    }
  }

  @override
  Future<void> updateUserProfile(UserModel user) async {
    try {
      await _usersCollection
          .doc(user.uid)
          .set(user.toMap(), SetOptions(merge: true));
    } on FirebaseException catch (e) {
      throw ServerException(e.message ?? 'Failed to update profile', e.code);
    } catch (e) {
      throw GeneralException();
    }
  }

  @override
  Future<void> updateThemeMode(String uid, String themeMode) async {
    try {
      await _usersCollection
          .doc(uid)
          .set({'themeMode': themeMode}, SetOptions(merge: true));
    } on FirebaseException catch (e) {
      throw ServerException(e.message ?? 'Failed to update theme', e.code);
    } catch (e) {
      throw GeneralException();
    }
  }
}
