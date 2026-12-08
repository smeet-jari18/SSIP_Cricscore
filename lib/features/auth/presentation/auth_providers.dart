import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cricscore_flutter/features/auth/models/user_profile.dart';
import 'package:cricscore_flutter/features/auth/repositories/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});

final authStateProvider = StreamProvider<User?>((ref) {
  final authRepo = ref.watch(authRepositoryProvider);
  return authRepo.authStateChanges;
});

final userProfileProvider = StreamProvider<UserProfile?>((ref) async* {
  final authUser = ref.watch(authStateProvider).value;
  if (authUser == null) {
    yield null;
    return;
  }
  final authRepo = ref.watch(authRepositoryProvider);
  final profile = await authRepo.fetchUserProfile(authUser.uid);
  yield profile;
});

enum AuthActionState { initial, loading, success, failure }

class AuthControllerState {
  final AuthActionState status;
  final String? errorMessage;
  final String? errorCode;
  final String? rawType;
  final String? rawErrorMessage;

  const AuthControllerState({
    this.status = AuthActionState.initial,
    this.errorMessage,
    this.errorCode,
    this.rawType,
    this.rawErrorMessage,
  });

  bool get isLoading => status == AuthActionState.loading;
}

class AuthController extends Notifier<AuthControllerState> {
  @override
  AuthControllerState build() => const AuthControllerState();

  Future<bool> signInWithEmail(String email, String password) async {
    state = const AuthControllerState(status: AuthActionState.loading);
    try {
      await ref.read(authRepositoryProvider).signInWithEmail(
            email: email,
            password: password,
          );
      ref.invalidate(authStateProvider);
      ref.invalidate(userProfileProvider);
      state = const AuthControllerState(status: AuthActionState.success);
      return true;
    } on AuthFailure catch (e) {
      state = AuthControllerState(
        status: AuthActionState.failure,
        errorMessage: e.message,
        errorCode: e.code,
        rawType: e.rawType,
        rawErrorMessage: e.rawError?.toString() ?? e.message,
      );
      return false;
    }
  }

  Future<bool> signUpWithEmail({
    required String email,
    required String password,
    required String name,
  }) async {
    state = const AuthControllerState(status: AuthActionState.loading);
    try {
      await ref.read(authRepositoryProvider).signUpWithEmail(
            email: email,
            password: password,
            name: name,
          );
      ref.invalidate(authStateProvider);
      ref.invalidate(userProfileProvider);
      state = const AuthControllerState(status: AuthActionState.success);
      return true;
    } on AuthFailure catch (e) {
      state = AuthControllerState(
        status: AuthActionState.failure,
        errorMessage: e.message,
        errorCode: e.code,
        rawType: e.rawType,
        rawErrorMessage: e.rawError?.toString() ?? e.message,
      );
      return false;
    }
  }

  Future<bool> sendEmailVerification() async {
    state = const AuthControllerState(status: AuthActionState.loading);
    try {
      await ref.read(authRepositoryProvider).sendEmailVerification();
      state = const AuthControllerState(status: AuthActionState.success);
      return true;
    } on AuthFailure catch (e) {
      state = AuthControllerState(
        status: AuthActionState.failure,
        errorMessage: e.message,
        errorCode: e.code,
        rawType: e.rawType,
        rawErrorMessage: e.rawError?.toString() ?? e.message,
      );
      return false;
    }
  }

  Future<bool> reloadUser() async {
    state = const AuthControllerState(status: AuthActionState.loading);
    try {
      await ref.read(authRepositoryProvider).reloadCurrentUser();
      ref.invalidate(authStateProvider);
      state = const AuthControllerState(status: AuthActionState.success);
      return ref.read(authRepositoryProvider).isEmailVerified;
    } on AuthFailure catch (e) {
      state = AuthControllerState(
        status: AuthActionState.failure,
        errorMessage: e.message,
        errorCode: e.code,
        rawType: e.rawType,
        rawErrorMessage: e.rawError?.toString() ?? e.message,
      );
      return false;
    }
  }

  Future<bool> linkWithGoogle() async {
    state = const AuthControllerState(status: AuthActionState.loading);
    try {
      await ref.read(authRepositoryProvider).linkWithGoogle();
      ref.invalidate(authStateProvider);
      ref.invalidate(userProfileProvider);
      state = const AuthControllerState(status: AuthActionState.success);
      return true;
    } on AuthFailure catch (e) {
      state = AuthControllerState(
        status: AuthActionState.failure,
        errorMessage: e.message,
        errorCode: e.code,
        rawType: e.rawType,
        rawErrorMessage: e.rawError?.toString() ?? e.message,
      );
      return false;
    }
  }

  Future<bool> signInWithGoogle() async {
    state = const AuthControllerState(status: AuthActionState.loading);
    try {
      await ref.read(authRepositoryProvider).signInWithGoogle();
      ref.invalidate(authStateProvider);
      ref.invalidate(userProfileProvider);
      state = const AuthControllerState(status: AuthActionState.success);
      return true;
    } on AuthFailure catch (e) {
      if (e.code == '12501' || e.code == 'sign_in_canceled' || e.message.toLowerCase().contains('cancel')) {
        state = const AuthControllerState(status: AuthActionState.initial);
        return false;
      }
      state = AuthControllerState(
        status: AuthActionState.failure,
        errorMessage: e.message,
        errorCode: e.code,
        rawType: e.rawType,
        rawErrorMessage: e.rawError?.toString() ?? e.message,
      );
      return false;
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    state = const AuthControllerState(status: AuthActionState.loading);
    try {
      await ref.read(authRepositoryProvider).sendPasswordResetEmail(email);
      state = const AuthControllerState(status: AuthActionState.success);
      return true;
    } on AuthFailure catch (e) {
      state = AuthControllerState(
        status: AuthActionState.failure,
        errorMessage: e.message,
        errorCode: e.code,
        rawType: e.rawType,
        rawErrorMessage: e.rawError?.toString() ?? e.message,
      );
      return false;
    }
  }

  Future<void> signOut() async {
    state = const AuthControllerState(status: AuthActionState.loading);
    await ref.read(authRepositoryProvider).signOut();
    state = const AuthControllerState(status: AuthActionState.initial);
  }

  Future<bool> deleteAccount({String? password}) async {
    state = const AuthControllerState(status: AuthActionState.loading);
    try {
      await ref.read(authRepositoryProvider).deleteAccount(password: password);
      ref.invalidate(authStateProvider);
      ref.invalidate(userProfileProvider);
      state = const AuthControllerState(status: AuthActionState.initial);
      return true;
    } on AuthFailure catch (e) {
      ref.invalidate(authStateProvider);
      ref.invalidate(userProfileProvider);
      state = AuthControllerState(
        status: AuthActionState.failure,
        errorMessage: e.message,
        errorCode: e.code,
        rawType: e.rawType,
        rawErrorMessage: e.rawError?.toString() ?? e.message,
      );
      return false;
    } catch (_) {
      ref.invalidate(authStateProvider);
      ref.invalidate(userProfileProvider);
      state = const AuthControllerState(status: AuthActionState.initial);
      return true;
    }
  }

  void clearError() {
    state = const AuthControllerState(status: AuthActionState.initial);
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AuthControllerState>(() {
  return AuthController();
});
