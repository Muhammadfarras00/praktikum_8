import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Semua urusan notifikasi dikumpulkan di satu kelas singleton.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  // ID notifikasi. ID sama = menimpa notifikasi lama; ID dipakai untuk cancel.
  static const int idNow = 0;
  static const int idAfter = 1;
  static const int idDaily = 2;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  // Tugas 2: dipanggil saat notifikasi diketuk (aplikasi sedang berjalan).
  void Function(String payload)? onPayload;

  // Tugas 2: payload notifikasi yang membuka aplikasi dari kondisi tertutup.
  String? _launchPayload;
  String? takeLaunchPayload() {
    final p = _launchPayload;
    _launchPayload = null;
    return p;
  }

  // Nilai tambahan: true = alarm tepat waktu (butuh izin alarm eksak).
  bool useExactAlarms = false;

  // Pengaturan tampilan notifikasi (channel "Pengingat")
  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'pengingat_channel', // ID channel
      'Pengingat', // nama channel (terlihat di pengaturan HP)
      channelDescription: 'Notifikasi pengingat belajar',
      importance: Importance.max,
      priority: Priority.high,
    ),
  );

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  AndroidScheduleMode get _mode => useExactAlarms
      ? AndroidScheduleMode.exactAllowWhileIdle
      : AndroidScheduleMode.inexactAllowWhileIdle;

  Future<void> init() async {
    // Zona waktu untuk notifikasi terjadwal
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );

    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        debugPrint('Notifikasi diketuk, payload: ${response.payload}');
        final payload = response.payload;
        if (payload != null) onPayload?.call(payload);
      },
    );

    // Aplikasi dibuka dari kondisi tertutup lewat ketukan notifikasi?
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      _launchPayload = launch!.notificationResponse?.payload;
    }
  }

  // Minta izin notifikasi (Android 13+)
  Future<bool> requestPermission() async {
    return await _android?.requestNotificationsPermission() ?? false;
  }

  // Nilai tambahan: izin alarm eksak (Android 12+)
  Future<bool> canScheduleExact() async {
    return await _android?.canScheduleExactNotifications() ?? false;
  }

  Future<bool> requestExactAlarmPermission() async {
    return await _android?.requestExactAlarmsPermission() ?? false;
  }

  // Penjadwalan dengan cadangan: jika alarm eksak ditolak sistem, pakai inexact.
  Future<void> _schedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime when,
    String? payload,
    DateTimeComponents? repeat,
  }) async {
    Future<void> run(AndroidScheduleMode mode) => _plugin.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: when,
          notificationDetails: _details,
          androidScheduleMode: mode,
          matchDateTimeComponents: repeat,
          payload: payload,
        );

    try {
      await run(_mode);
    } on PlatformException {
      if (_mode == AndroidScheduleMode.exactAllowWhileIdle) {
        useExactAlarms = false;
        await run(AndroidScheduleMode.inexactAllowWhileIdle);
      } else {
        rethrow;
      }
    }
  }

  // 1) Tampil langsung
  Future<void> showNow({required String title, required String body}) {
    return _plugin.show(
      id: idNow,
      title: title,
      body: body,
      notificationDetails: _details,
      payload: 'langsung',
    );
  }

  // 2) Tampil setelah jeda waktu tertentu
  Future<void> scheduleAfter(Duration delay,
      {required String title, required String body}) {
    return _schedule(
      id: idAfter,
      title: title,
      body: body,
      when: tz.TZDateTime.now(tz.local).add(delay),
      payload: 'terjadwal',
    );
  }

  // 3) Setiap hari pada jam tertentu. Payload memuat jamnya ("harian|19:00")
  //    supaya status pengingat bisa dibaca kembali (Tugas 3).
  Future<void> scheduleDaily(int hour, int minute,
      {required String title, required String body}) {
    final now = tz.TZDateTime.now(tz.local);
    var next =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (next.isBefore(now)) {
      next = next.add(const Duration(days: 1)); // jam sudah lewat -> besok
    }
    final hh = hour.toString().padLeft(2, '0');
    final mm = minute.toString().padLeft(2, '0');
    return _schedule(
      id: idDaily,
      title: title,
      body: body,
      when: next,
      repeat: DateTimeComponents.time, // ulang tiap hari
      payload: 'harian|$hh:$mm',
    );
  }

  // Tugas 3: baca status pengingat harian dari daftar notifikasi tertunda.
  // Mengembalikan null jika tidak aktif.
  Future<({int hour, int minute})?> getDailyReminder() async {
    final pending = await _plugin.pendingNotificationRequests();
    for (final r in pending) {
      if (r.id != idDaily) continue;
      final parts = (r.payload ?? '').split('|');
      if (parts.length == 2) {
        final hm = parts[1].split(':');
        if (hm.length == 2) {
          final h = int.tryParse(hm[0]);
          final m = int.tryParse(hm[1]);
          if (h != null && m != null) return (hour: h, minute: m);
        }
      }
    }
    return null;
  }

  // Tugas 3: matikan hanya pengingat harian.
  Future<void> cancelDaily() => _plugin.cancel(id: idDaily);

  Future<void> cancelAll() => _plugin.cancelAll();
}
