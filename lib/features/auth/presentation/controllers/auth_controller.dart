import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/constants/app_constants.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/auth_repository_impl.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated }

class AuthController extends GetxController {
  final AuthRepository _authRepo;

  AuthController({AuthRepository? authRepo})
      : _authRepo = authRepo ?? AuthRepositoryImpl();

  // Observables - reactive state for the UI
  final Rx<AuthStatus> status = AuthStatus.initial.obs;
  final Rx<UserModel?> currentUser = Rx<UserModel?>(null);
  final RxString errorMessage = ''.obs;
  final RxBool isPasswordVisible = false.obs;

  // Form controllers - MUST be disposed in onClose()
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  // Refresh lock - prevents concurrent refresh calls (race condition fix).
  // If two callers hit refreshTokenIfNeeded() at the same time,
  // only ONE refresh request is sent; the other waits on this Completer.
  Completer<bool>? _refreshCompleter;

  @override
  void onInit() {
    super.onInit();
    _checkAuthOnColdStart();
  }

  // IMPORTANT: Always dispose TextEditingControllers to prevent memory leaks.
  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();
    super.onClose();
  }

  // ── Public API ────────────────────────────────────────────────────────────

  Future<void> login() async {
    if (!_validateForm()) return;

    status.value = AuthStatus.loading;
    errorMessage.value = '';

    final result = await _authRepo.login(
      emailController.text.trim(),
      passwordController.text,
    );

    result.fold(
      (failure) {
        status.value = AuthStatus.unauthenticated;
        errorMessage.value = failure.message;
      },
      (user) {
        currentUser.value = user;
        status.value = AuthStatus.authenticated;
        Get.offAllNamed(AppConstants.routeHome);
      },
    );
  }

  Future<void> logout() async {
    await _authRepo.logout();
    currentUser.value = null;
    status.value = AuthStatus.unauthenticated;
    Get.offAllNamed(AppConstants.routeLogin);
  }

  /// Returns true if token was successfully refreshed.
  /// Uses a Completer lock so concurrent callers share one refresh request.
  Future<bool> refreshTokenIfNeeded() async {
    // If refresh already in progress, wait for its result
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    _refreshCompleter = Completer<bool>();

    try {
      final token = currentUser.value?.token ?? '';
      final result = await _authRepo.refreshToken(token);

      final success = result.fold((_) => false, (user) {
        currentUser.value = user;
        return true;
      });

      _refreshCompleter!.complete(success);
      return success;
    } catch (e) {
      _refreshCompleter!.complete(false);
      return false;
    } finally {
      _refreshCompleter = null;
    }
  }

  void togglePasswordVisibility() =>
      isPasswordVisible.value = !isPasswordVisible.value;

  // ── Private ───────────────────────────────────────────────────────────────

  /// Cold-start check: read stored token → refresh if expired → navigate.
  Future<void> _checkAuthOnColdStart() async {
    status.value = AuthStatus.loading;

    final result = await _authRepo.getStoredUser();

    await result.fold(
      (_) async => status.value = AuthStatus.unauthenticated,
      (user) async {
        if (user == null) {
          status.value = AuthStatus.unauthenticated;
          return;
        }

        if (user.isTokenExpired) {
          // Silently attempt token refresh before showing the app
          final refreshed = await refreshTokenIfNeeded();
          if (!refreshed) {
            await _authRepo.logout();
            status.value = AuthStatus.unauthenticated;
            return;
          }
        } else {
          currentUser.value = user;
        }

        status.value = AuthStatus.authenticated;
        Get.offAllNamed(AppConstants.routeHome);
      },
    );
  }

  bool _validateForm() {
    final email = emailController.text.trim();
    final pass = passwordController.text;

    if (email.isEmpty || !GetUtils.isEmail(email)) {
      errorMessage.value = 'Enter a valid email address.';
      return false;
    }
    if (pass.length < 6) {
      errorMessage.value = 'Password must be at least 6 characters.';
      return false;
    }
    return true;
  }
}
