import 'package:dartz/dartz.dart';
import '../../../../shared/utils/failures.dart';
import '../models/user_model.dart';

abstract class AuthRepository {
  Future<Either<Failure, UserModel>> login(String email, String password);
  Future<Either<Failure, UserModel>> refreshToken(String expiredToken);
  Future<Either<Failure, void>> logout();
  Future<Either<Failure, UserModel?>> getStoredUser();
}
