import 'package:flutter/material.dart';
import '../models/task.dart';
import '../services/firestore_service.dart';

/// Tugas 2: halaman yang dibuka saat notifikasi diketuk (payload = ID tugas).
class TaskDetailPage extends StatelessWidget {
  TaskDetailPage({super.key, required this.taskId});

  final String taskId;
  final FirestoreService _firestore = FirestoreService();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Tugas')),
      body: StreamBuilder<Task?>(
        stream: _firestore.watchTask(taskId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Terjadi kesalahan: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final task = snapshot.data;
          if (task == null) {
            return const Center(
              child: Text('Tugas tidak ditemukan (mungkin sudah dihapus).'),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(task.title,
                          style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 12),
                      Chip(
                        avatar: Icon(
                          task.isDone ? Icons.check_circle : Icons.pending,
                          size: 18,
                          color: task.isDone ? Colors.green : scheme.outline,
                        ),
                        label: Text(task.isDone ? 'Selesai' : 'Belum selesai'),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(Icons.schedule, size: 18),
                          const SizedBox(width: 8),
                          Text('Dibuat: ${task.createdLabel}'),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.alarm, size: 18),
                          const SizedBox(width: 8),
                          Text(task.reminderAt == null
                              ? 'Tanpa pengingat'
                              : 'Pengingat: ${task.reminderLabel}'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => _firestore.toggleDone(task, !task.isDone),
                icon: Icon(task.isDone ? Icons.undo : Icons.check),
                label: Text(
                    task.isDone ? 'Tandai belum selesai' : 'Tandai selesai'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () =>
                    Navigator.pushNamed(context, '/add', arguments: task),
                icon: const Icon(Icons.edit),
                label: const Text('Edit tugas dan pengingat'),
              ),
            ],
          );
        },
      ),
    );
  }
}
