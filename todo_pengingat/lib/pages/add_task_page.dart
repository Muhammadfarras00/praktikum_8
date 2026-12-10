import 'package:flutter/material.dart';
import '../models/task.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';

/// Menambah tugas (task == null) atau mengedit tugas (task != null),
/// lengkap dengan pilihan waktu pengingat.
class AddTaskPage extends StatefulWidget {
  const AddTaskPage({super.key, this.task});

  final Task? task;

  @override
  State<AddTaskPage> createState() => _AddTaskPageState();
}

class _AddTaskPageState extends State<AddTaskPage> {
  final _controller = TextEditingController();
  final _firestore = FirestoreService();
  bool _saving = false;
  DateTime? _reminderAt;

  bool get _isEdit => widget.task != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _controller.text = widget.task!.title;
      _reminderAt = widget.task!.reminderAt;
    }
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // Tugas 1: pilih tanggal (showDatePicker) lalu jam (showTimePicker).
  Future<void> _pickReminder() async {
    await NotificationService.instance.requestPermission();
    if (!mounted) return;

    final now = DateTime.now();
    final current = _reminderAt;
    final initialDate =
        (current != null && current.isAfter(now)) ? current : now;

    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        (current != null && current.isAfter(now))
            ? current
            : now.add(const Duration(minutes: 5)),
      ),
    );
    if (time == null || !mounted) return;

    final picked =
        DateTime(date.year, date.month, date.day, time.hour, time.minute);
    if (!picked.isAfter(DateTime.now())) {
      _message('Waktu pengingat harus di masa depan');
      return;
    }
    setState(() => _reminderAt = picked);
  }

  Future<void> _save() async {
    final title = _controller.text.trim();
    if (title.isEmpty) return;
    setState(() => _saving = true);
    try {
      if (_isEdit) {
        await _firestore.updateTask(widget.task!, title, _reminderAt);
      } else {
        await _firestore.addTask(title, reminderAt: _reminderAt);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _message('Gagal menyimpan: $e');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reminder = _reminderAt;

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Tugas' : 'Tambah Tugas')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Nama tugas',
                prefixIcon: Icon(Icons.edit_note),
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 20),
            Text('Pengingat', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Card(
              color: scheme.secondaryContainer,
              child: ListTile(
                leading: Icon(
                    reminder == null ? Icons.alarm_add : Icons.alarm_on),
                title: Text(reminder == null
                    ? 'Tidak ada pengingat'
                    : formatDateTime(reminder)),
                subtitle: Text(reminder == null
                    ? 'Ketuk untuk memilih tanggal dan jam'
                    : 'Ketuk untuk mengubah'),
                onTap: _pickReminder,
                trailing: reminder == null
                    ? null
                    : IconButton(
                        tooltip: 'Hapus pengingat',
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _reminderAt = null),
                      ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.save),
                label: Text(_saving ? 'Menyimpan...' : 'Simpan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
