import 'package:cloud_firestore/cloud_firestore.dart';

/// Contoh: 9 Des 2026, 14:05
String formatDateTime(DateTime d) {
  const bulan = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];
  final jam = d.hour.toString().padLeft(2, '0');
  final menit = d.minute.toString().padLeft(2, '0');
  return '${d.day} ${bulan[d.month - 1]} ${d.year}, $jam:$menit';
}

class Task {
  final String id;
  final String title;
  final bool isDone;
  final DateTime? timestamp;

  // Praktikum 8: pengingat. reminderId = ID notifikasi di perangkat.
  final int? reminderId;
  final DateTime? reminderAt;

  Task({
    required this.id,
    required this.title,
    required this.isDone,
    this.timestamp,
    this.reminderId,
    this.reminderAt,
  });

  factory Task.fromDoc(String id, Map<String, dynamic> data) {
    return Task(
      id: id,
      title: data['title'] ?? '',
      isDone: data['isDone'] ?? false,
      // timestamp bisa null sesaat setelah data ditambahkan
      timestamp: (data['timestamp'] as Timestamp?)?.toDate(),
      reminderId: (data['reminderId'] as num?)?.toInt(),
      reminderAt: (data['reminderAt'] as Timestamp?)?.toDate(),
    );
  }

  String get createdLabel =>
      timestamp == null ? 'Menyimpan...' : formatDateTime(timestamp!);

  String get reminderLabel =>
      reminderAt == null ? '' : formatDateTime(reminderAt!);
}
