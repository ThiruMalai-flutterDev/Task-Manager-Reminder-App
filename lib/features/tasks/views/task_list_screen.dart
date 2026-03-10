
import 'package:flutter/material.dart';
import '../repository/task_repository_impl.dart';
import '../models/task_model.dart';

class TaskListScreen extends StatefulWidget {
  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {

  List<TaskModel> tasks = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadTasks();
  }

  loadTasks() async {
    final repo = TaskRepositoryImpl();
    final result = await repo.fetchTasks();

    result.fold(
      (l) => print(l),
      (r) => tasks = r,
    );

    setState(() {
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(title: Text("Tasks")),
      body: loading
          ? Center(child: CircularProgressIndicator())
          : ListView.builder(
        itemCount: tasks.length,
        itemBuilder:(c,i){
          final task=tasks[i];
          return ListTile(
            title: Text(task.title),
            trailing: Icon(
              task.completed
                  ? Icons.check_circle
                  : Icons.pending
            ),
          );
        },
      ),
    );
  }
}
