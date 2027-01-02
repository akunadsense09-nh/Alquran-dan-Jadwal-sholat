
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  Future<void>? _initializing;

  static const String _channelId = 'prayer_channel';
  static const String _channelName = 'Pengingat Sholat';
  static const String _channelDescription =
      'Notifikasi pengingat jadwal sholat harian';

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

  static const DarwinNotificationDetails iosDetails =
      DarwinNotificationDetails(
    presentAlert: true,
    presentBadge: true,
    presentSound: true,
  );

  static const NotificationDetails notificationDetails =
      NotificationDetails(
    android: androidDetails,
    iOS: iosDetails,
  );

  /// Inisialisasi database zona waktu dan plugin notifikasi.
  Future<void> init() async {
    if (_initialized) return;

    // Hindari inisialisasi ganda ketika dipanggil bersamaan.
    if (_initializing != null) {
      await _initializing;
      return;
    }

    _initializing = _initializeInternal();

    try {
      await _initializing;
    } finally {
      _initializing = null;
    }
  }

  Future<void> _initializeInternal() async {
    tz_data.initializeTimeZones();

    // Default Indonesia Barat (WIB).
    // Ubah menggunakan setTimeZone() jika diperlukan.
    tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));

    const androidInit =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const settings = InitializationSettings(
      android: androidInit,
      iOS: iosInit,
    );

    await _plugin.initialize(settings);

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.requestNotificationsPermission();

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

  /// Mengatur zona waktu sebelum menjadwalkan notifikasi.
  ///
  /// WIB  : Asia/Jakarta
  /// WITA : Asia/Makassar
  /// WIT  : Asia/Jayapura
  Future<void> setTimeZone(String timeZoneName) async {
    await _ensureInitialized();

    try {
      final location = tz.getLocation(timeZoneName);
      tz.setLocalLocation(location);
    } catch (_) {
      throw ArgumentError(
        'Zona waktu tidak dikenal: $timeZoneName',
      );
    }
  }

  Future<void> _ensureInitialized() async {
    if (!_initialized) {
      await init();
    }
  }

  /// Menjadwalkan notifikasi berulang setiap hari.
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

    if (!scheduled.isAfter(now)) {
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

  /// Menampilkan notifikasi langsung.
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

  /// Membatalkan satu notifikasi.
  Future<void> cancelNotification(int id) async {
    await _ensureInitialized();

    if (id < 0) {
      throw ArgumentError('ID notifikasi tidak boleh negatif.');
    }

    await _plugin.cancel(id);
  }

  /// Membatalkan semua notifikasi.
  Future<void> cancelAllNotifications() async {
    await _ensureInitialized();
    await _plugin.cancelAll();
  }

  /// Mengambil daftar notifikasi yang masih terjadwal.
  Future<List<PendingNotificationRequest>>
      getPendingNotifications() async {
    await _ensureInitialized();
    return _plugin.pendingNotificationRequests();
  }

  /// Memeriksa apakah notifikasi masih terjadwal.
  Future<bool> isNotificationScheduled(int id) async {
    final pending = await getPendingNotifications();

    return pending.any(
      (notification) => notification.id == id,
    );
  }

  /// Membatalkan notifikasi pengingat sholat saja.
  Future<void> cancelPrayerNotifications(
    List<int> prayerNotificationIds,
  ) async {
    await _ensureInitialized();

    for (final id in prayerNotificationIds) {
      if (id >= 0) {
        await _plugin.cancel(id);
      }
    }
  }
}
