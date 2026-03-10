
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';

class LoginScreen extends StatelessWidget {

  final AuthController controller = Get.put(AuthController());

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(title: Text("Login")),
      body: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              decoration: InputDecoration(labelText: "Email"),
              onChanged: (v)=>controller.email.value=v,
            ),
            TextField(
              decoration: InputDecoration(labelText: "Password"),
              onChanged: (v)=>controller.password.value=v,
            ),
            SizedBox(height:20),
            Obx(()=> controller.isLoading.value
                ? CircularProgressIndicator()
                : ElevatedButton(
                onPressed: controller.login,
                child: Text("Login")))
          ],
        ),
      ),
    );
  }
}
