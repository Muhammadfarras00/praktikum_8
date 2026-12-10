import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart'; // dibuat otomatis oleh: flutterfire configure
import 'models/task.dart';
import 'pages/add_task_page.dart';
import 'pages/home_page.dart';
import 'pages/login_page.dart';
import 'pages/task_detail_page.dart';
import 'services/notification_service.dart';

// Tugas 2: kunci navigator agar bisa pindah halaman dari notifikasi.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// Payload notifikasi = ID tugas. Hanya dibuka jika pengguna sedang login.
void _openTask(String taskId) {
  if (FirebaseAuth.instance.currentUser == null) return;
  navigatorKey.currentState?.pushNamed('/task', arguments: taskId);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final notif = NotificationService.instance;
  await notif.init();
  notif.onPayload = _openTask;

  runApp(const MyApp());

  // Aplikasi dibuka dari kondisi tertutup lewat ketukan notifikasi.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final payload = notif.takeLaunchPayload();
    if (payload != null) _openTask(payload);
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'To-Do List Firestore',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        appBarTheme: const AppBarTheme(centerTitle: true),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const AuthGate(),
        '/add': (context) {
          // Argumen opsional: Task yang akan diedit.
          final task = ModalRoute.of(context)?.settings.arguments as Task?;
          return AddTaskPage(task: task);
        },
        '/task': (context) {
          final taskId = ModalRoute.of(context)!.settings.arguments as String;
          return TaskDetailPage(taskId: taskId);
        },
      },
    );
  }
}

/// Memilih halaman awal berdasarkan status login.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasData) {
          return const HomePage();
        }
        return const LoginPage();
      },
    );
  }
}
