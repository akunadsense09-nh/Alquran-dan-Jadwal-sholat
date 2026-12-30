import 'package:adhan/adhan.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'prayer_service.dart';
import 'prefs_service.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidSettings);
    await _plugin.initialize(settings);

    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();
  }

  static Future<void> scheduleTodayPrayers() async {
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
    const details = NotificationDetails(android: androidDetails);

    for (final p in prayers) {
      if (p.time.isAfter(now)) {
        final formatted = DateFormat('HH:mm').format(p.time);
        await _plugin.show(
          p.id,
          'Waktu Sholat ${p.name}',
          'Telah masuk waktu ${p.name} ($formatted) untuk ${loc.city}.',
          details,
        );
      }
    }
  }
}
