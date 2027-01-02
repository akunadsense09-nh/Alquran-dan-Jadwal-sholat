
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  static const String _channelId = 'prayer_channel';
  static const String _channelName = 'Pengingat Sholat';
  static const String _channelDescription =
      'Notifikasi pengingat jadwal sholat harian';

  /// Detail notifikasi Android.
  static const AndroidNotificationDetails androidDetails =
      AndroidNotificationDetails(
    _channelId,
    _channelName,
    channelDescription: _channelDescription,
    importance: Importance.max,
    priority: Priority.high,
    showWhen: true,
    enableVibration: true,
    playSound: true,
  );

  /// Detail notifikasi iOS.
  static const DarwinNotificationDetails iosDetails =
      DarwinNotificationDetails(
    presentAlert: true,
    presentBadge: true,
    presentSound: true,
  );

  /// Detail notifikasi semua platform.
  static const NotificationDetails notificationDetails =
      NotificationDetails(
    android: androidDetails,
    iOS: iosDetails,
  );

  /// Inisialisasi notifikasi.
  Future<void> init() async {
    if (_initialized) return;

    // Inisialisasi database timezone.
    tz_data.initializeTimeZones();

    // Zona waktu Indonesia bagian barat.
    tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));

    const androidInit = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: iosInit,
    );

    await _plugin.initialize(initSettings);

    // Meminta izin notifikasi Android 13+.
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.requestNotificationsPermission();

    // Meminta izin notifikasi iOS.
    final iosPlugin = _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();

    await iosPlugin?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );

    _initialized = true;
  }

  /// Pastikan service sudah diinisialisasi.
  Future<void> _ensureInitialized() async {
    if (!_initialized) {
      await init();
    }
  }

  /// Jadwalkan notifikasi harian.
  Future<void> scheduleDaily(
    int id,
    String title,
    String body,
    int hour,
    int minute,
  ) async {
    await _ensureInitialized();

    if (id < 0) {
      throw ArgumentError('ID notifikasi tidak boleh negatif.');
    }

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

    // Jika waktu hari ini sudah lewat, mulai besok.
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      scheduled,
      notificationDetails,
      androidScheduleMode:
          AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  /// Tampilkan notifikasi langsung.
  Future<void> showNotification(
    int id,
    String title,
    String body,
  ) async {
    await _ensureInitialized();

    if (id < 0) {
      throw ArgumentError('ID notifikasi tidak boleh negatif.');
    }

    await _plugin.show(
      id,
      title,
      body,
      notificationDetails,
    );
  }

  /// Batalkan satu notifikasi.
  Future<void> cancelNotification(int id) async {
    await _ensureInitialized();
    await _plugin.cancel(id);
  }

  /// Batalkan seluruh notifikasi.
  Future<void> cancelAllNotifications() async {
    await _ensureInitialized();
    await _plugin.cancelAll();
  }

  /// Ambil daftar notifikasi yang masih terjadwal.
  Future<List<PendingNotificationRequest>>
      getPendingNotifications() async {
    await _ensureInitialized();
    return _plugin.pendingNotificationRequests();
  }

  /// Periksa apakah notifikasi tertentu masih terjadwal.
  Future<bool> isNotificationScheduled(int id) async {
    final pending = await getPendingNotifications();

    return pending.any((notification) => notification.id == id);
  }

  /// Batalkan semua notifikasi pengingat sholat.
  ///
  /// Gunakan ID khusus pengingat sholat agar tidak membatalkan
  /// notifikasi fitur aplikasi lainnya.
  Future<void> cancelPrayerNotifications(
    List<int> prayerNotificationIds,
  ) async {
    await _ensureInitialized();

    for (final id in prayerNotificationIds) {
      await _plugin.cancel(id);
    }
  }
}
