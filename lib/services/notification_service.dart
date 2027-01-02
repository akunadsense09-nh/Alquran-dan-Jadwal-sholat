import 'package:adhan/adhan.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest_all.dart' as tzData;
import 'package:timezone/timezone.dart' as tz;
import 'prayer_service.dart';
import 'prefs_service.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    // 1. Inisialisasi Timezone (WAJIB untuk zonedSchedule)
    tzData.initializeTimeZones();
    // Set lokasi default (sesuaikan dengan lokasi pengguna jika dinamis)
    tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));

    // 2. Pengaturan Inisialisasi Notifikasi (Android & iOS)
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = IOSInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        // Handle saat notifikasi di-tap (opsional)
        // Contoh: Navigasi ke halaman berdasarkan response.payload
      },
    );

    // 3. Request Permission (Android 13+ & iOS)
    final androidImpl = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidImpl?.requestNotificationsPermission();

    final iosImpl = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    await iosImpl?.requestPermissions(alert: true, badge: true, sound: true);

    // 4. Buat Notification Channel secara eksplisit (Best Practice Android)
    const channel = AndroidNotificationChannel(
      'prayer_channel',
      'Pengingat Waktu Sholat',
      description: 'Notifikasi pengingat waktu sholat harian Nur Qalbu',
      importance: Importance.high,
    );
    await androidImpl?.createNotificationChannel(channel);
  }

  static Future<void> scheduleTodayPrayers() async {
    // Batalkan semua jadwal sebelumnya untuk menghindari duplikasi
    await _plugin.cancelAll();

    final loc = await PrefsService.getLocation();
    final hanafi = await PrefsService.isHanafiMadhab();

    final times = PrayerService.getPrayerTimes(
      latitude: loc.lat,
      longitude: loc.lng,
      madhab: hanafi ? Madhab.hanafi : Madhab.shafi,
    );

    final now = DateTime.now();
    final prayers = <({int id, String name, DateTime time})>[
      (id: 101, name: 'Subuh', time: times.fajr),
      (id: 102, name: 'Dzuhur', time: times.dhuhr),
      (id: 103, name: 'Ashar', time: times.asr),
      (id: 104, name: 'Maghrib', time: times.maghrib),
      (id: 105, name: 'Isya', time: times.isha),
    ];

    const androidDetails = AndroidNotificationDetails(
      'prayer_channel',
      'Pengingat Waktu Sholat',
      channelDescription: 'Notifikasi pengingat waktu sholat harian Nur Qalbu',
      importance: Importance.high,
      priority: Priority.high,
    );

    const iosDetails = IOSNotificationDetails();
    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    bool hasScheduled = false;

    for (final p in prayers) {
      if (p.time.isAfter(now)) {
        final formatted = DateFormat('HH:mm').format(p.time);
        final payload = '{"prayer": "${p.name}"}';

        // PERBAIKAN KRITIS: Gunakan zonedSchedule, BUKAN show()
        await _plugin.zonedSchedule(
          p.id,
          'Waktu Sholat ${p.name}',
          'Telah masuk waktu ${p.name} ($formatted) untuk ${loc.city}.',
          tz.TZDateTime.from(p.time, tz.local),
          details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: payload,
        );
        hasScheduled = true;
      }
    }

    // FALLBACK: Jika semua waktu sholat hari ini sudah lewat, jadwalkan Subuh besok
    if (!hasScheduled) {
      final tomorrow = now.add(const Duration(days: 1));
      final tomorrowTimes = PrayerService.getPrayerTimes(
        latitude: loc.lat,
        longitude: loc.lng,
        date:
            tomorrow, // Catatan: Pastikan PrayerService Anda menerima parameter `date`
        madhab: hanafi ? Madhab.hanafi : Madhab.shafi,
      );

      final tomorrowFajr = tomorrowTimes.fajr;
      final formatted = DateFormat('HH:mm').format(tomorrowFajr);

      await _plugin.zonedSchedule(
        101,
        'Waktu Sholat Subuh',
        'Telah masuk waktu Subuh ($formatted) untuk ${loc.city}.',
        tz.TZDateTime.from(tomorrowFajr, tz.local),
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: '{"prayer": "Subuh"}',
      );
    }
  }
}
