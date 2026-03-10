// lib/core/network/auth_interceptor.dart

import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:get/get.dart' as getx;
import '../constants/app_constants.dart';
import '../storage/secure_storage_service.dart';
import '../../features/auth/presentation/controllers/auth_controller.dart';

/// Attaches Bearer token to every request.
/// Handles 401: refreshes token once, retries original request.
///
/// RACE CONDITION FIX: If 3 concurrent requests all receive 401,
/// only ONE token refresh is triggered. The other 2 await the
/// same Completer<String?> and retry with the new token.
class AuthInterceptor extends Interceptor {
  final SecureStorageService _storage;
  final Dio _dio;

  // null = no refresh in progress; non-null = refresh running, await this
  Completer<String?>? _refreshLock;

  AuthInterceptor(this._dio) : _storage = SecureStorageService.instance;

  @override
  void onRequest(
      RequestOptions options, RequestInterceptorHandler handler) async {
    final token = await _storage.getToken();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    // Log timestamp for debugging
    options.extra['requestTimestamp'] = DateTime.now().toIso8601String();
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    // No internet connection
    if (err.error is SocketException ||
        err.type == DioExceptionType.connectionError) {
      handler.next(err);
      return;
    }

    // 401 - attempt token refresh
    if (err.response?.statusCode == 401) {
      final newToken = await _handleRefresh();
      if (newToken != null) {
        // Retry original request with new token
        try {
          final opts = err.requestOptions;
          opts.headers['Authorization'] = 'Bearer $newToken';
          final response = await _dio.fetch(opts);
          handler.resolve(response);
          return;
        } catch (retryErr) {
          // Retry also failed - force logout
          _triggerLogout();
          handler.next(err);
          return;
        }
      }
      _triggerLogout();
    }

    handler.next(err);
  }

  /// Acquires refresh lock. If another refresh is already in-flight,
  /// awaits its result instead of sending a second refresh request.
  Future<String?> _handleRefresh() async {
    if (_refreshLock != null) {
      // Refresh already running - wait for it
      return _refreshLock!.future;
    }

    _refreshLock = Completer<String?>();

    try {
      final auth = getx.Get.find<AuthController>();
      final success = await auth.refreshTokenIfNeeded();

      if (success) {
        final token = await _storage.getToken();
        _refreshLock!.complete(token);
        return token;
      } else {
        _refreshLock!.complete(null);
        return null;
      }
    } catch (e) {
      _refreshLock!.complete(null);
      return null;
    } finally {
      _refreshLock = null;
    }
  }

  void _triggerLogout() {
    try {
      getx.Get.find<AuthController>().logout();
    } catch (_) {
      // Controller not found - navigate manually
      getx.Get.offAllNamed(AppConstants.routeLogin);
    }
  }
}
