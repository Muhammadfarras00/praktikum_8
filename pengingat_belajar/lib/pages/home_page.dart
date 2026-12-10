import 'package:flutter/material.dart';
import '../services/notification_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _notif = NotificationService.instance;
  TimeOfDay _dailyTime = const TimeOfDay(hour: 19, minute: 0);

  // Tugas 3: status pengingat harian (null = tidak aktif)
  ({int hour, int minute})? _daily;

  @override
  void initState() {
    super.initState();
    _refreshDaily();
  }

  void _info(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  String _hhmm(int h, int m) =>
      '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';

  Future<void> _refreshDaily() async {
    final daily = await _notif.getDailyReminder();
    if (!mounted) return;
    setState(() => _daily = daily);
  }

  Future<void> _requestPermission() async {
    final granted = await _notif.requestPermission();
    _info(granted ? 'Izin notifikasi diberikan' : 'Izin notifikasi ditolak');
  }

  Future<void> _pickDailyTime() async {
    final picked =
        await showTimePicker(context: context, initialTime: _dailyTime);
    if (picked == null || !mounted) return;
    setState(() => _dailyTime = picked);
    await _notif.scheduleDaily(
      picked.hour,
      picked.minute,
      title: 'Waktunya belajar!',
      body: 'Jangan lupa kerjakan tugas Pemrograman Mobile.',
    );
    await _refreshDaily();
    _info('Pengingat harian diatur jam ${_hhmm(picked.hour, picked.minute)}');
  }

  Future<void> _disableDaily() async {
    await _notif.cancelDaily();
    await _refreshDaily();
    _info('Pengingat harian dimatikan');
  }

  // Nilai tambahan: alarm tepat waktu.
  Future<void> _toggleExact(bool value) async {
    if (!value) {
      setState(() => _notif.useExactAlarms = false);
      _info('Mode hemat baterai (waktu bisa bergeser beberapa menit)');
      return;
    }
    var allowed = await _notif.canScheduleExact();
    if (!allowed) {
      await _notif.requestExactAlarmPermission();
      allowed = await _notif.canScheduleExact();
    }
    if (!mounted) return;
    setState(() => _notif.useExactAlarms = allowed);
    _info(allowed
        ? 'Alarm tepat waktu aktif untuk jadwal berikutnya'
        : 'Izin alarm tepat waktu belum diberikan');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final daily = _daily;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengingat Belajar')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Tugas 3: status dan pengaturan pengingat harian
          Card(
            color: scheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(daily == null ? Icons.alarm_off : Icons.alarm_on),
                      const SizedBox(width: 8),
                      Text('Pengingat harian',
                          style: Theme.of(context).textTheme.titleMedium),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    daily == null
                        ? 'Status: Tidak aktif'
                        : 'Status: Aktif, setiap hari pukul ${_hhmm(daily.hour, daily.minute)}',
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      onPressed: daily == null ? null : _disableDaily,
                      icon: const Icon(Icons.alarm_off),
                      label: const Text('Matikan pengingat harian'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _requestPermission,
            icon: const Icon(Icons.verified_user),
            label: const Text('1. Minta izin notifikasi'),
          ),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: () => _notif.showNow(
              title: 'Halo!',
              body: 'Ini notifikasi pertamamu.',
            ),
            icon: const Icon(Icons.notifications),
            label: const Text('2. Tampilkan sekarang'),
          ),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: () async {
              await _notif.scheduleAfter(
                const Duration(minutes: 1),
                title: 'Pengingat 1 menit',
                body: 'Notifikasi ini dijadwalkan 1 menit yang lalu.',
              );
              _info(
                  'Notifikasi dijadwalkan 1 menit lagi. Tutup aplikasi untuk mencoba.');
            },
            icon: const Icon(Icons.timer),
            label: const Text('3. Jadwalkan 1 menit lagi'),
          ),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: _pickDailyTime,
            icon: const Icon(Icons.alarm),
            label: Text('4. Pengingat harian (${_dailyTime.format(context)})'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () async {
              await _notif.cancelAll();
              await _refreshDaily();
              _info('Semua notifikasi dibatalkan');
            },
            icon: const Icon(Icons.notifications_off),
            label: const Text('Batalkan semua'),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            value: _notif.useExactAlarms,
            onChanged: _toggleExact,
            title: const Text('Waktu tepat (alarm eksak)'),
            subtitle: const Text(
                'Notifikasi muncul tepat waktu, butuh izin alarm dan lebih boros baterai'),
          ),
        ],
      ),
    );
  }
}
