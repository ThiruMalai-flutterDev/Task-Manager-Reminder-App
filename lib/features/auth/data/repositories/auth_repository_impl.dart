import 'package:dartz/dartz.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../../shared/utils/failures.dart';
import '../models/user_model.dart';
import 'auth_repository.dart';

// AuthController has NO direct API calls.
// All business logic lives here in the repository.
class AuthRepositoryImpl implements AuthRepository {
  final SecureStorageService _storage;

  AuthRepositoryImpl({SecureStorageService? storage})
      : _storage = storage ?? SecureStorageService.instance;

  @override
  Future<Either<Failure, UserModel>> login(
      String email, String password) async {
    try {
      // Simulates network delay - swap with real Dio call in production
      await Future.delayed(const Duration(seconds: 1));

      if (email.isEmpty || password.length < 6) {
        return left(
            const ServerFailure('Invalid credentials', statusCode: 401));
      }

      final user = UserModel(
        id: '1',
        email: email,
        token: AppConstants.mockBearerToken,
        tokenExpiry: DateTime.now()
            .add(const Duration(hours: AppConstants.tokenExpiryHours)),
      );

      await _persist(user);
      return right(user);
    } catch (e, st) {
      return left(UnknownFailure(e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Either<Failure, UserModel>> refreshToken(String expiredToken) async {
    try {
      await Future.delayed(const Duration(milliseconds: 500));

      final storedJson = await _storage.getUser();
      final email =
          storedJson != null ? UserModel.fromJsonString(storedJson).email : '';

      final user = UserModel(
        id: '1',
        email: email,
        token:
            '${AppConstants.mockBearerToken}_refreshed_${DateTime.now().millisecondsSinceEpoch}',
        tokenExpiry: DateTime.now()
            .add(const Duration(hours: AppConstants.tokenExpiryHours)),
      );

      await _persist(user);
      return right(user);
    } catch (e, st) {
      return left(UnauthorizedFailure('Refresh failed: $e', stackTrace: st));
    }
  }

  @override
  Future<Either<Failure, void>> logout() async {
    try {
      await _storage.clearAll();
      return right(null);
    } catch (e, st) {
      return left(UnknownFailure(e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Either<Failure, UserModel?>> getStoredUser() async {
    try {
      final json = await _storage.getUser();
      if (json == null) return right(null);
      return right(UserModel.fromJsonString(json));
    } catch (e, st) {
      return left(ParseFailure(e.toString(), stackTrace: st));
    }
  }

  Future<void> _persist(UserModel user) async {
    await _storage.saveToken(user.token);
    await _storage.saveTokenExpiry(user.tokenExpiry);
    await _storage.saveUser(user.toJsonString());
  }
}
