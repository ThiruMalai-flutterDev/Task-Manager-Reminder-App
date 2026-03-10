
import 'package:get/get.dart';
import '../../../core/services/secure_storage_service.dart';

class AuthController extends GetxController {

  var email = ''.obs;
  var password = ''.obs;
  var isLoading = false.obs;

  Future login() async {
    isLoading.value = true;

    await Future.delayed(Duration(seconds: 2));

    await SecureStorageService.saveToken("demoToken");

    Get.offAllNamed("/home");

    isLoading.value = false;
  }

  Future logout() async {
    await SecureStorageService.clear();
    Get.offAllNamed("/login");
  }
}
