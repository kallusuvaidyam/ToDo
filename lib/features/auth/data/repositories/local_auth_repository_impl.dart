import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';

/// Local-only auth implementation that works without Firebase configured.
/// Replace with FirebaseAuthRepositoryImpl when Firebase project is wired up.
/// This lets the app run end-to-end immediately, with a clear upgrade path.
class LocalAuthRepositoryImpl implements AuthRepository {
  final SharedPreferences _prefs;
  final _controller = StreamController<UserEntity?>.broadcast();
  UserEntity? _current;

  LocalAuthRepositoryImpl(this._prefs) {
    _restore();
  }

  static const _userKey = 'local_auth_user';

  void _restore() {
    final id = _prefs.getString('${_userKey}_id');
    if (id == null) {
      _current = null;
    } else {
      _current = UserEntity(
        id: id,
        email: _prefs.getString('${_userKey}_email'),
        displayName: _prefs.getString('${_userKey}_name'),
        photoUrl: _prefs.getString('${_userKey}_photo'),
        isGuest: _prefs.getBool('${_userKey}_guest') ?? false,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          _prefs.getInt('${_userKey}_created') ??
              DateTime.now().millisecondsSinceEpoch,
        ),
      );
    }
    // Defer the stream event so StreamProvider can subscribe first.
    Future.microtask(() => _controller.add(_current));
  }

  Future<void> _persist(UserEntity? user) async {
    if (user == null) {
      await _prefs.remove('${_userKey}_id');
      await _prefs.remove('${_userKey}_email');
      await _prefs.remove('${_userKey}_name');
      await _prefs.remove('${_userKey}_photo');
      await _prefs.remove('${_userKey}_guest');
      await _prefs.remove('${_userKey}_created');
      return;
    }
    await _prefs.setString('${_userKey}_id', user.id);
    if (user.email != null) {
      await _prefs.setString('${_userKey}_email', user.email!);
    }
    if (user.displayName != null) {
      await _prefs.setString('${_userKey}_name', user.displayName!);
    }
    if (user.photoUrl != null) {
      await _prefs.setString('${_userKey}_photo', user.photoUrl!);
    }
    await _prefs.setBool('${_userKey}_guest', user.isGuest);
    await _prefs.setInt(
      '${_userKey}_created',
      user.createdAt.millisecondsSinceEpoch,
    );
  }

  @override
  Stream<UserEntity?> get authStateChanges => _controller.stream;

  @override
  UserEntity? get currentUser => _current;

  @override
  Future<Either<Failure, UserEntity>> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      // Local stub: any valid email + password >= 8 chars works.
      // Replace with Firebase Auth for production.
      await Future<void>.delayed(const Duration(milliseconds: 600));
      final user = UserEntity(
        id: const Uuid().v4(),
        email: email,
        displayName: email.split('@').first,
        createdAt: DateTime.now(),
      );
      _current = user;
      await _persist(user);
      _controller.add(user);
      return Right(user);
    } catch (e, st) {
      AppLogger.e('signInWithEmail failed', e, st);
      return const Left(AuthFailure('Sign in failed. Please try again.'));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      await Future<void>.delayed(const Duration(milliseconds: 800));
      final user = UserEntity(
        id: const Uuid().v4(),
        email: email,
        displayName: displayName,
        createdAt: DateTime.now(),
      );
      _current = user;
      await _persist(user);
      _controller.add(user);
      return Right(user);
    } catch (e, st) {
      AppLogger.e('signUpWithEmail failed', e, st);
      return const Left(AuthFailure('Sign up failed. Please try again.'));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> signInWithGoogle() async {
    // Stub — requires google_sign_in + Firebase config for real auth.
    return const Left(
      AuthFailure(
        'Google Sign-In requires Firebase setup. See README for config steps.',
      ),
    );
  }

  @override
  Future<Either<Failure, UserEntity>> signInAsGuest() async {
    try {
      final user = UserEntity(
        id: 'guest_${DateTime.now().millisecondsSinceEpoch}',
        displayName: 'Guest',
        isGuest: true,
        isAnonymous: true,
        createdAt: DateTime.now(),
      );
      _current = user;
      await _persist(user);
      await _prefs.setBool(AppConstants.guestModeKey, true);
      _controller.add(user);
      return Right(user);
    } catch (e, st) {
      AppLogger.e('signInAsGuest failed', e, st);
      return const Left(AuthFailure('Could not start guest session'));
    }
  }

  @override
  Future<Either<Failure, void>> sendPasswordResetEmail(String email) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> updateProfile({
    String? displayName,
    String? photoUrl,
  }) async {
    if (_current == null) {
      return const Left(AuthFailure('Not signed in'));
    }
    final updated = _current!.copyWith(
      displayName: displayName ?? _current!.displayName,
      photoUrl: photoUrl ?? _current!.photoUrl,
    );
    _current = updated;
    await _persist(updated);
    _controller.add(updated);
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> signOut() async {
    _current = null;
    await _persist(null);
    await _prefs.remove(AppConstants.guestModeKey);
    _controller.add(null);
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> deleteAccount() async {
    return signOut();
  }

  void dispose() {
    _controller.close();
  }
}
