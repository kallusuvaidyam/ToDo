import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/utils/app_logger.dart';
import '../../data/repositories/local_auth_repository_impl.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';

final sharedPrefsProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPrefsProvider must be overridden in main()');
});

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => LocalAuthRepositoryImpl(ref.watch(sharedPrefsProvider)),
);

final authStateProvider = StreamProvider<UserEntity?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges,
);

final currentUserProvider = Provider<UserEntity?>(
  (ref) => ref.watch(authStateProvider).valueOrNull,
);

final isLoggedInProvider = Provider<bool>(
  (ref) => ref.watch(currentUserProvider) != null,
);

final authControllerProvider =
    AsyncNotifierProvider<AuthController, void>(AuthController.new);

class AuthController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  Future<String?> signIn(String email, String password) async {
    state = const AsyncValue.loading();
    final result = await _repo.signInWithEmail(email: email, password: password);
    state = const AsyncValue.data(null);
    return result.fold((f) => f.message, (_) => null);
  }

  Future<String?> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    state = const AsyncValue.loading();
    final result = await _repo.signUpWithEmail(
      email: email,
      password: password,
      displayName: displayName,
    );
    state = const AsyncValue.data(null);
    return result.fold((f) => f.message, (_) => null);
  }

  Future<String?> signInWithGoogle() async {
    state = const AsyncValue.loading();
    final result = await _repo.signInWithGoogle();
    state = const AsyncValue.data(null);
    return result.fold((f) => f.message, (_) => null);
  }

  Future<String?> signInAsGuest() async {
    state = const AsyncValue.loading();
    final result = await _repo.signInAsGuest();
    state = const AsyncValue.data(null);
    return result.fold((f) => f.message, (_) => null);
  }

  Future<String?> sendPasswordReset(String email) async {
    final result = await _repo.sendPasswordResetEmail(email);
    return result.fold((f) => f.message, (_) => null);
  }

  Future<void> signOut() async {
    state = const AsyncValue.loading();
    final result = await _repo.signOut();
    result.fold(
      (f) => AppLogger.e('signOut failed: ${f.message}'),
      (_) => null,
    );
    state = const AsyncValue.data(null);
  }

  Future<String?> updateProfile({String? displayName, String? photoUrl}) async {
    final result = await _repo.updateProfile(
      displayName: displayName,
      photoUrl: photoUrl,
    );
    return result.fold((f) => f.message, (_) => null);
  }
}
