import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/constants/app_constants.dart';
import 'core/network/dio_client.dart';
import 'core/services/background_sync_service.dart';
import 'core/services/notification_navigation_service.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/presentation/controllers/auth_controller.dart';
import 'features/auth/presentation/middleware/auth_middleware.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/tasks/bloc/task_bloc.dart';
import 'features/tasks/data/models/task_adapters.dart';
import 'features/tasks/data/models/task_model.dart';
import 'features/tasks/data/repositories/task_repository_impl.dart';
import 'features/tasks/presentation/screens/add_edit_task_screen.dart';
import 'features/tasks/presentation/screens/task_list_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('[Firebase] Init failed - push notifications disabled: $e');
  }

  // Initialize notifications FIRST
  try {
    await NotificationNavigationService.instance.init();
  } catch (e) {
    debugPrint('[Notifications] Init failed: $e');
  }

  // Hive
  await Hive.initFlutter();
  Hive.registerAdapter(TaskPriorityAdapter());
  Hive.registerAdapter(TaskStatusAdapter());
  Hive.registerAdapter(TaskModelAdapter());

  await Hive.openBox<TaskModel>(AppConstants.tasksBox);

  // Dio
  DioClient.instance.init();

  // Background service AFTER notification setup
  await initBackgroundService();

  runApp(
    BlocProvider<TaskBloc>(
      create: (_) => TaskBloc(repository: TaskRepositoryImpl()),
      child: const TaskManagerApp(),
    ),
  );
}

class TaskManagerApp extends StatefulWidget {
  const TaskManagerApp({super.key});

  @override
  State<TaskManagerApp> createState() => _TaskManagerAppState();
}

class _TaskManagerAppState extends State<TaskManagerApp> {
  @override
  void initState() {
    super.initState();
    _initNotifications();
  }

  Future<void> _initNotifications() async {
    try {
      await NotificationNavigationService.instance.init();
    } catch (e) {
      debugPrint('[Notifications] Init failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blue,
      ),
      // Register AuthController once at app start
      initialBinding: BindingsBuilder(() {
        Get.put<AuthController>(
          AuthController(authRepo: AuthRepositoryImpl()),
          permanent: true,
        );
      }),
      initialRoute: AppConstants.routeLogin,
      getPages: [
        GetPage(
          name: AppConstants.routeLogin,
          page: () => const LoginScreen(),
          // No middleware — login is a public route
        ),
        GetPage(
          name: AppConstants.routeHome,
          page: () => const TaskListScreen(),
          middlewares: [AuthMiddleware()],
        ),
        GetPage(
          name: AppConstants.routeAddTask,
          page: () => const AddEditTaskScreen(),
          middlewares: [AuthMiddleware()],
        ),
        GetPage(
          name: AppConstants.routeEditTask,
          page: () => const AddEditTaskScreen(),
          middlewares: [AuthMiddleware()],
        ),
      ],
    );
  }
}
