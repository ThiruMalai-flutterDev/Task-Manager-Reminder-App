import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import '../../../../core/constants/app_constants.dart';
import '../controllers/auth_controller.dart';

class AuthMiddleware extends GetMiddleware {
  @override
  int? get priority => 1;

  @override
  RouteSettings? redirect(String? route) {
    try {
      final auth = Get.find<AuthController>();
      final user = auth.currentUser.value;

      if (user == null || user.isTokenExpired) {
        return const RouteSettings(name: AppConstants.routeLogin);
      }
    } catch (_) {
      // AuthController not yet registered - redirect to login
      return const RouteSettings(name: AppConstants.routeLogin);
    }
    return null;
  }
}
