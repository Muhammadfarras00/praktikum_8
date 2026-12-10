import 'package:flutter/material.dart';
import 'pages/home_page.dart';
import 'pages/notification_detail_page.dart';
import 'services/notification_service.dart';

// Tugas 2: kunci navigator agar bisa pindah halaman dari luar widget.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void _openDetail(String payload) {
  navigatorKey.currentState?.push(
    MaterialPageRoute(
      builder: (_) => NotificationDetailPage(payload: payload),
    ),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final notif = NotificationService.instance;
  await notif.init();
  notif.onPayload = _openDetail;
  runApp(const MyApp());

  // Aplikasi dibuka dari kondisi tertutup lewat ketukan notifikasi:
  // buka halaman setelah frame pertama selesai digambar.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final payload = notif.takeLaunchPayload();
    if (payload != null) _openDetail(payload);
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pengingat Belajar',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      home: const HomePage(),
    );
  }
}
