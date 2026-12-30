import 'service_forecast.dart';
import 'vehicle_documents.dart';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const String _channelId = 'rakrot_channel_id';
  static const String _channelName = 'แจ้งเตือนรถ';
  static const String _channelDesc = 'แจ้งเตือนการซ่อมและดูแลรถ';

  Future<void> init() async {
    await _configureLocalTimeZone();

    // 2. Setup Notifications Settings
    // **** แก้ไขตรงนี้: ใช้ชื่อไอคอนที่คุณวางไว้ในโฟลเดอร์ drawable ****
    const AndroidInitializationSettings androidInit =
        AndroidInitializationSettings(
            '@drawable/notification_icon'); // <-- แก้ไขแล้ว

    const DarwinInitializationSettings iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidInit,
      iOS: iosInit,
    );

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (kDebugMode) {
          print('User tapped on notification: ${response.payload}');
        }
      },
    );
  }

  Future<void> _configureLocalTimeZone() async {
    tz.initializeTimeZones();
    try {
      final String timeZoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneName));
    } catch (e) {
      if (kDebugMode) {
        print('Could not get local timezone: $e');
      }
      tz.setLocalLocation(tz.getLocation('UTC'));
    }
  }

  Future<bool> requestAllPermissions() async {
    if (Platform.isIOS) {
      final iosImpl = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      return await iosImpl?.requestPermissions(
              alert: true, badge: true, sound: true) ??
          false;
    }

    if (Platform.isAndroid) {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

      final bool? notifGranted =
          await androidImpl?.requestNotificationsPermission();

      bool exactGranted = false;
      exactGranted = await androidImpl?.requestExactAlarmsPermission() ?? false;

      final prefs = await SharedPreferences.getInstance();
      if (!exactGranted) {
        await prefs.setBool('exact_alarm_denied', true);
      } else {
        await prefs.remove('exact_alarm_denied');
      }

      return (notifGranted ?? false) && exactGranted;
    }

    return false;
  }

  Future<bool> requestDocumentPermission() async {
    if (Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission() ?? false;
    }
    if (Platform.isIOS) return requestAllPermissions();
    return false;
  }

  Future<void> syncMileage(List<Map<String, dynamic>> rows,
      ServiceForecast? Function(Map) estimate) async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final pending = {
        for (final item in await _plugin.pendingNotificationRequests())
          if (item.payload?.startsWith('mileage:') == true) item.id: item
      };
      final active = <String>{};
      for (final row in rows) {
        final id = row['id'];
        if (id is! int || id < 0 || id > 2147483647 || row['type'] != 'mileage') {
          continue;
        }
        final f = estimate(row);
        if (f == null || (f.alertTime == null && f.remaining != 0)) continue;
        final key = 'mileage:$id';
        active.add(key);
        final when = f.alertTime;
        final stamp = when?.millisecondsSinceEpoch ?? 0;
        final payload = '$key:$stamp';
        final title = 'เช็กระยะ • ${row['title']}';
        final body =
            '${row['carPlate']} • ${f.remaining == 0 ? "ถึงระยะแล้ว" : "คาดว่าจะครบระยะวันที่ ${f.due!.day}/${f.due!.month}/${f.due!.year}"} กรุณาตรวจเลขไมล์';
        final old = pending.remove(id);
        if (when != null && when.isAfter(DateTime.now())) {
          if (old?.payload != payload ||
              old?.title != title ||
              old?.body != body) {
            await _plugin.zonedSchedule(id, title, body,
                tz.TZDateTime.from(when, tz.local), _notificationDetails(),
                androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
                uiLocalNotificationDateInterpretation:
                    UILocalNotificationDateInterpretation.absoluteTime,
                payload: payload);
          }
        } else if (prefs.getInt(key) != stamp) {
          if (old != null) await cancel(id);
          await showNotification(
              id: id, title: title, body: body, payload: payload);
        }
        if (prefs.getInt(key) != stamp) await prefs.setInt(key, stamp);
      }
      for (final id in pending.keys) {
        await cancel(id);
      }
      for (final key in prefs
          .getKeys()
          .where((k) => k.startsWith('mileage:') && !active.contains(k))) {
        await prefs.remove(key);
      }
      if (kDebugMode) debugPrint('[Rakrot] Mileage alerts: ${active.length}');
    } catch (_) {
      if (kDebugMode) debugPrint('[Rakrot] Mileage alert sync failed');
    }
  }

  Future<void> scheduleDocumentAlert(DocumentAlert alert) async {
    await _plugin.zonedSchedule(alert.id, alert.title, alert.body,
        tz.TZDateTime.from(alert.when, tz.local), _notificationDetails(),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: 'document:${alert.when.millisecondsSinceEpoch}');
  }

  Future<bool> syncDocuments(List<Map<String, dynamic>> rows) async {
    if (!Platform.isAndroid && !Platform.isIOS) return true;
    try {
      final now = DateTime.now();
      final alerts = {
        for (final row in rows)
          for (final alert in DocumentPlan.alerts(row, now)) alert.id: alert
      };
      final pending = await _plugin.pendingNotificationRequests();
      for (final item in pending) {
        if (item.payload?.startsWith('document:') != true) continue;
        final expected = alerts[item.id];
        if (expected != null &&
            item.payload ==
                'document:${expected.when.millisecondsSinceEpoch}' &&
            item.title == expected.title &&
            item.body == expected.body) {
          alerts.remove(item.id);
        } else {
          await _plugin.cancel(item.id);
        }
      }
      for (final alert in alerts.values) {
        await scheduleDocumentAlert(alert);
      }
      if (kDebugMode) {
        debugPrint('[Rakrot] Document alerts scheduled: ${alerts.length}');
      }
      return true;
    } catch (e) {
      if (kDebugMode) debugPrint('Document scheduling failed: $e');
      return false;
    }
  }

  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    await _plugin.show(
      id,
      title,
      body,
      _notificationDetails(),
      payload: payload,
    );
  }

  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime date,
    String? payload,
  }) async {
    if (date.isBefore(DateTime.now())) {
      if (kDebugMode) {
        print('Cannot schedule notification in the past');
      }
      return;
    }

    final scheduledDate = tz.TZDateTime.from(date, tz.local);

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      scheduledDate,
      _notificationDetails(),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.dateAndTime,
      payload: payload,
    );
  }

  NotificationDetails _notificationDetails() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: Importance.max,
        priority: Priority.high,
        // **** แก้ไขตรงนี้: ใช้ชื่อไอคอนที่คุณวางไว้ในโฟลเดอร์ drawable ****
        icon: '@drawable/notification_icon', // <-- แก้ไขแล้ว
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  Future<void> cancel(int id) => _plugin.cancel(id);
  Future<void> cancelAll() => _plugin.cancelAll();
}
