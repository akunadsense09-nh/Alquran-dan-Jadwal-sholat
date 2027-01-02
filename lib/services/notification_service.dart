
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  /// Inisialisasi notifikasi
  Future<void> init() async {
    // Inisialisasi timezone
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));

    const androidInit =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: iosInit,
    );

    await _plugin.initialize(initSettings);

    // Meminta izin notifikasi Android 13+
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  /// Detail notifikasi Android
  static const AndroidNotificationDetails androidDetails =
      AndroidNotificationDetails(
    'prayer_channel',
    'Pengingat Sholat',
    channelDescription: 'Notifikasi jadwal sholat harian',
    importance: Importance.max,
    priority: Priority.high,
    showWhen: false,
  );

  /// Detail notifikasi iOS
  static const DarwinNotificationDetails iosDetails =
      DarwinNotificationDetails();

  static const NotificationDetails notificationDetails =
      NotificationDetails(
    android: androidDetails,
    iOS: iosDetails,
  );

  /// Jadwalkan notifikasi harian
  Future<void> scheduleDaily(
    int id,
    String title,
    String body,
    int hour,
    int minute,
  ) async {
    // Validasi waktu
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      throw ArgumentError('Jam atau menit notifikasi tidak valid.');
    }

    final now = tz.TZDateTime.now(tz.local);

    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    // Jika waktu sudah lewat, jadwalkan besok
    if (scheduled.isBefore(now) || scheduled.isAtSameMomentAs(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      scheduled,
      notificationDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  /// Batalkan satu notifikasi
  Future<void> cancelNotification(int id) async {
    await _plugin.cancel(id);
  }

  /// Batalkan seluruh notifikasi
  Future<void> cancelAllNotifications() async {
    await _plugin.cancelAll();
  }

  /// Tampilkan notifikasi langsung
  Future<void> showNotification(
    int id,
    String title,
    String body,
  ) async {
    await _plugin.show(
      id,
      title,
      body,
      notificationDetails,
    );
  }

  /// Periksa notifikasi yang masih terjadwal
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await _plugin.pendingNotificationRequests();
  }
}
