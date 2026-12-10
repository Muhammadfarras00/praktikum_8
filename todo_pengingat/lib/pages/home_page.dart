import 'package:flutter/material.dart';
import '../models/task.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final FirestoreService _firestore = FirestoreService();
  final AuthService _auth = AuthService();
  // Stream dibuat sekali agar tidak berlangganan ulang setiap build.
  late final Stream<List<Task>> _tasksStream = _firestore.getTasks();

  Future<void> _confirmLogout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Pengingat di perangkat ini akan dibatalkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ok == true) {
      // Pengingat milik akun ini tidak boleh muncul setelah logout.
      await NotificationService.instance.cancelAll();
      await _auth.signOut();
    }
  }

  Future<void> _delete(Task task) async {
    await _firestore.deleteTask(task);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Tugas dihapus')));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final email = _auth.currentUser?.email ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('To-Do List Firestore'),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: _confirmLogout,
          ),
        ],
      ),
      body: StreamBuilder<List<Task>>(
        stream: _tasksStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Terjadi kesalahan: ${snapshot.error}',
                    textAlign: TextAlign.center),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final tasks = snapshot.data!;
          if (tasks.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.task_alt, size: 80, color: scheme.outline),
                  const SizedBox(height: 12),
                  const Text('Belum ada tugas.'),
                  const SizedBox(height: 4),
                  Text('Ketuk tombol + untuk menambah.',
                      style: TextStyle(color: scheme.outline)),
                ],
              ),
            );
          }
          final done = tasks.where((t) => t.isDone).length;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text(
                  '$email  |  $done dari ${tasks.length} tugas selesai',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: tasks.length,
                  itemBuilder: (context, index) {
                    final task = tasks[index];
                    final hasReminder = task.reminderAt != null && !task.isDone;
                    final overdue = hasReminder &&
                        task.reminderAt!.isBefore(DateTime.now());
                    return Card(
                      elevation: 1,
                      margin: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: ListTile(
                        leading: Checkbox(
                          value: task.isDone,
                          onChanged: (val) =>
                              _firestore.toggleDone(task, val ?? false),
                        ),
                        title: Text(
                          task.title,
                          style: TextStyle(
                            decoration:
                                task.isDone ? TextDecoration.lineThrough : null,
                            color: task.isDone ? scheme.outline : null,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.schedule,
                                    size: 14, color: scheme.outline),
                                const SizedBox(width: 4),
                                Text(task.createdLabel,
                                    style: TextStyle(
                                        fontSize: 12, color: scheme.outline)),
                              ],
                            ),
                            // Tugas 1: tampilkan waktu pengingat
                            if (hasReminder)
                              Row(
                                children: [
                                  Icon(Icons.alarm,
                                      size: 14,
                                      color: overdue
                                          ? scheme.error
                                          : scheme.primary),
                                  const SizedBox(width: 4),
                                  Text(task.reminderLabel,
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: overdue
                                              ? scheme.error
                                              : scheme.primary)),
                                ],
                              ),
                          ],
                        ),
                        onTap: () => Navigator.pushNamed(context, '/add',
                            arguments: task),
                        trailing: IconButton(
                          tooltip: 'Hapus',
                          icon: Icon(Icons.delete_outline, color: scheme.error),
                          onPressed: () => _delete(task),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, '/add'),
        icon: const Icon(Icons.add),
        label: const Text('Tugas'),
      ),
    );
  }
}
