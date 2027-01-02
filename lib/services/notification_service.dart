import 'package:flutter_local_notifications/flutter_local_notifications.dart';
// ✅ tz_data (lowercase), BUKAN tzData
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

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    
    // ✅ DarwinInitializationSettings, BUKAN IOSInitializationSettings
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

  // ✅ DarwinNotificationDetails, BUKAN IOSNotificationDetails
  static const DarwinNotificationDetails iosDetails =
      DarwinNotificationDetails();

  static const NotificationDetails notificationDetails = NotificationDetails(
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
    // ✅ Hapus const, karena TZDateTime.now() bukan konstanta
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
