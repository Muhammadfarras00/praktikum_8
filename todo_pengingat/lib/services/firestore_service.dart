import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/task.dart';
import 'notification_service.dart';

class FirestoreService {
  final NotificationService _notif = NotificationService.instance;

  /// Tugas disimpan di users/{uid}/tasks sehingga tiap pengguna
  /// hanya melihat tugasnya sendiri.
  CollectionReference<Map<String, dynamic>> get tasksRef {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('tasks');
  }

  // ID notifikasi unik per tugas (detik sejak epoch, muat di 32-bit).
  int _newReminderId() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

  Future<void> _schedule(Task task) async {
    final id = task.reminderId;
    final at = task.reminderAt;
    if (id == null || at == null) return;
    try {
      await _notif.scheduleAt(
        id: id,
        when: at,
        title: 'Pengingat tugas',
        body: task.title,
        payload: task.id, // dipakai untuk membuka detail tugas
      );
    } catch (e) {
      debugPrint('Gagal menjadwalkan notifikasi: $e');
    }
  }

  Future<void> _cancel(int? reminderId) async {
    if (reminderId == null) return;
    try {
      await _notif.cancel(reminderId);
    } catch (e) {
      debugPrint('Gagal membatalkan notifikasi: $e');
    }
  }

  Future<void> addTask(String title, {DateTime? reminderAt}) async {
    final int? reminderId = reminderAt == null ? null : _newReminderId();
    final ref = await tasksRef.add({
      'title': title,
      'isDone': false,
      'timestamp': FieldValue.serverTimestamp(),
      if (reminderAt != null) ...{
        'reminderId': reminderId,
        'reminderAt': Timestamp.fromDate(reminderAt),
      },
    });
    await _schedule(Task(
      id: ref.id,
      title: title,
      isDone: false,
      reminderId: reminderId,
      reminderAt: reminderAt,
    ));
  }

  Stream<List<Task>> getTasks() {
    return tasksRef
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Task.fromDoc(doc.id, doc.data()))
            .toList());
  }

  /// Satu tugas (dipakai halaman detail dari notifikasi).
  Stream<Task?> watchTask(String id) {
    return tasksRef.doc(id).snapshots().map(
        (doc) => doc.exists ? Task.fromDoc(doc.id, doc.data()!) : null);
  }

  /// Ubah judul dan pengingat. Pengingat lama dibatalkan, lalu yang baru
  /// dijadwalkan (jika tugas belum selesai).
  Future<void> updateTask(Task task, String title, DateTime? reminderAt) async {
    await _cancel(task.reminderId);
    final int? newId = reminderAt == null ? null : _newReminderId();

    await tasksRef.doc(task.id).update({
      'title': title,
      'reminderId': newId ?? FieldValue.delete(),
      'reminderAt': reminderAt == null
          ? FieldValue.delete()
          : Timestamp.fromDate(reminderAt),
    });

    if (!task.isDone) {
      await _schedule(Task(
        id: task.id,
        title: title,
        isDone: false,
        reminderId: newId,
        reminderAt: reminderAt,
      ));
    }
  }

  /// Dicentang selesai: batalkan pengingat. Dibuka lagi: jadwalkan kembali
  /// jika waktunya belum lewat.
  Future<void> toggleDone(Task task, bool value) async {
    await tasksRef.doc(task.id).update({'isDone': value});
    if (value) {
      await _cancel(task.reminderId);
    } else {
      await _schedule(task);
    }
  }

  /// Tugas dihapus: batalkan pengingatnya juga.
  Future<void> deleteTask(Task task) async {
    await _cancel(task.reminderId);
    await tasksRef.doc(task.id).delete();
  }
}
