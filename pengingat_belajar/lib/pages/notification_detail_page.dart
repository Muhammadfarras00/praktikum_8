import 'package:flutter/material.dart';

/// Tugas 2: halaman yang dibuka saat notifikasi diketuk, ditentukan payload.
class NotificationDetailPage extends StatelessWidget {
  const NotificationDetailPage({super.key, required this.payload});

  final String payload;

  @override
  Widget build(BuildContext context) {
    final parts = payload.split('|');
    final type = parts.first;

    late final String title;
    late final String description;
    late final IconData icon;

    switch (type) {
      case 'langsung':
        title = 'Notifikasi Langsung';
        description = 'Notifikasi ini ditampilkan seketika saat tombol ditekan.';
        icon = Icons.notifications_active;
      case 'terjadwal':
        title = 'Notifikasi Terjadwal';
        description = 'Notifikasi ini dijadwalkan 1 menit sebelumnya.';
        icon = Icons.timer;
      case 'harian':
        final time = parts.length > 1 ? parts[1] : '-';
        title = 'Pengingat Harian';
        description = 'Pengingat belajar yang berulang setiap hari pukul $time.';
        icon = Icons.alarm;
      default:
        title = 'Notifikasi';
        description = 'Payload: $payload';
        icon = Icons.notifications;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Dibuka dari Notifikasi')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 80, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 16),
              Text(title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(description, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              Text('payload: $payload',
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
