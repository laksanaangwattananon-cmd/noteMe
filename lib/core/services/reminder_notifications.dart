import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../data/models/note.dart';
import '../../data/models/reminder_alarm.dart';

/// ตั้งแจ้งเตือนของโน้ตลงในระบบของโทรศัพท์ ให้เด้งแม้ปิดแอปอยู่
///
/// ทุกครั้งที่โน้ตเปลี่ยนจะคำนวณใหม่ทั้งหมดด้วย [ReminderAlarmPlanner]
/// แล้วแทนที่ของเดิม (จำนวนน้อย ทำแบบนี้ง่ายและไม่หลุด)
class ReminderNotifications {
  ReminderNotifications._();

  static final instance = ReminderNotifications._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  bool _exactAllowed = false;
  Future<void> _queue = Future.value();

  /// note id ที่ผู้ใช้กดแจ้งเตือนเข้ามา (ให้แอปเปิดโน้ตนั้น)
  final _tapped = StreamController<String>.broadcast();
  Stream<String> get tapped => _tapped.stream;

  /// note id ที่ทำให้แอปถูกเปิดขึ้นมา (กดแจ้งเตือนตอนแอปปิดอยู่) ใช้ได้ครั้งเดียว
  String? takeLaunchNoteId() {
    final id = _launchNoteId;
    _launchNoteId = null;
    return id;
  }

  String? _launchNoteId;

  static bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  /// channel เดิม (เตือนครั้งเดียวไม่ดังค้าง) — Android แก้เสียงของ channel ที่สร้างแล้วไม่ได้ จึงต้องสร้างใหม่
  static const _oldChannelId = 'reminders';
  static const _channelId = 'reminder_alarm';
  static const _stopActionId = 'stop';

  /// Notification.FLAG_INSISTENT: เล่นเสียงวนซ้ำจนกว่าจะกดหยุด/ปัดทิ้ง
  static const _flagInsistent = 4;

  /// ดังค้างได้นานสุดเท่านี้ ถ้าไม่มีใครกด (กันดังทั้งวัน)
  static const _ringFor = Duration(minutes: 5);

  /// แบบนาฬิกาปลุก: ใช้เสียงปลุกของเครื่อง ดังวนจนกดหยุด และขึ้นเต็มจอตอนล็อกเครื่อง
  static final _details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      'ปลุกเตือนความจำ',
      channelDescription:
          'ดังแบบนาฬิกาปลุกตามเวลาที่ตั้งไว้ในโน้ต จนกว่าจะกดหยุด',
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      visibility: NotificationVisibility.public,
      ticker: 'เตือนความจำ',
      sound: const UriAndroidNotificationSound(
        'content://settings/system/alarm_alert',
      ),
      // ใช้ระดับเสียงปลุก ไม่ใช่เสียงแจ้งเตือน (ดังแม้ปิดเสียงแจ้งเตือนไว้)
      audioAttributesUsage: AudioAttributesUsage.alarm,
      enableVibration: true,
      vibrationPattern: Int64List.fromList([0, 800, 600, 800, 600, 800]),
      additionalFlags: Int32List.fromList([_flagInsistent]),
      fullScreenIntent: true,
      ongoing: true,
      autoCancel: true,
      timeoutAfter: _ringFor.inMilliseconds,
      actions: const [
        AndroidNotificationAction(
          _stopActionId,
          'หยุดเตือน',
          cancelNotification: true,
        ),
      ],
    ),
    // iOS ไม่อนุญาตให้แอปทั่วไปดังค้าง (เสียงแจ้งเตือนยาวได้ไม่เกิน 30 วินาที)
    iOS: const DarwinNotificationDetails(
      presentAlert: true,
      presentBanner: true,
      presentSound: true,
      interruptionLevel: InterruptionLevel.timeSensitive,
    ),
    macOS: const DarwinNotificationDetails(
      presentAlert: true,
      presentSound: true,
    ),
  );

  /// เรียกครั้งเดียวตอนเปิดแอป
  Future<void> init() async {
    if (!isSupported || _ready) return;
    tz_data.initializeTimeZones();
    const darwin = DarwinInitializationSettings(
      // ขอสิทธิ์ทีหลังผ่าน requestPermissions() ไม่ให้เด้งถามตอนเปิดแอปครั้งแรกทันที
      requestAlertPermission: false,
      requestSoundPermission: false,
      requestBadgePermission: false,
    );
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: darwin,
          macOS: darwin,
        ),
        onDidReceiveNotificationResponse: (r) {
          // กด "หยุดเตือน" = แค่หยุดเสียง ไม่ต้องเปิดโน้ต
          if (r.actionId == _stopActionId) return;
          final id = r.payload;
          if (id != null && id.isNotEmpty) _tapped.add(id);
        },
        onDidReceiveBackgroundNotificationResponse: _onBackgroundResponse,
      );
      _ready = true;
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.deleteNotificationChannel(channelId: _oldChannelId);
      _exactAllowed =
          await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.canScheduleExactNotifications() ??
          false;
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        _launchNoteId = launch!.notificationResponse?.payload;
      }
    } catch (e) {
      // plugin ยังไม่ถูก register (เช่น hot restart หลังเพิ่มแพ็กเกจ) → แอปยังใช้งานได้ แค่ไม่มีแจ้งเตือน
      debugPrint('ReminderNotifications.init failed: $e');
    }
  }

  /// ขอสิทธิ์แจ้งเตือน (+ ตั้งปลุกตรงเวลาบน Android) คืน false ถ้าผู้ใช้ไม่อนุญาต
  Future<bool> requestPermissions() async {
    if (!_ready) return false;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      final granted = await android.requestNotificationsPermission() ?? false;
      _exactAllowed = await android.canScheduleExactNotifications() ?? false;
      if (!_exactAllowed) {
        await android.requestExactAlarmsPermission();
        _exactAllowed = await android.canScheduleExactNotifications() ?? false;
      }
      // Android 14+: ขอสิทธิ์ขึ้นเต็มจอตอนล็อกเครื่อง (ถ้าได้แล้วจะไม่ถามซ้ำ)
      await android.requestFullScreenIntentPermission();
      return granted;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      return await ios.requestPermissions(alert: true, sound: true) ?? false;
    }
    final mac = _plugin
        .resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin
        >();
    return await mac?.requestPermissions(alert: true, sound: true) ?? false;
  }

  /// ตั้งแจ้งเตือนใหม่ทั้งหมดให้ตรงกับ [notes] (เรียกซ้อนกันได้ จะทำทีละรอบ)
  Future<void> sync(List<Note> notes, {DateTime? now}) {
    if (!_ready) return Future.value();
    final alarms = ReminderAlarmPlanner.plan(notes, now ?? DateTime.now());
    return _queue = _queue.then((_) => _apply(alarms)).catchError((Object e) {
      debugPrint('ReminderNotifications.sync failed: $e');
    });
  }

  Future<void> _apply(List<ReminderAlarm> alarms) async {
    // ลบเฉพาะที่ยังไม่ถึงเวลา แจ้งเตือนที่เด้งอยู่บนจอแล้วไม่ต้องลบ
    await _plugin.cancelAllPendingNotifications();
    final mode = _exactAllowed
        ? AndroidScheduleMode.alarmClock
        : AndroidScheduleMode.inexactAllowWhileIdle;
    for (var i = 0; i < alarms.length; i++) {
      final a = alarms[i];
      await _plugin.zonedSchedule(
        id: i,
        title: a.title,
        body: a.body,
        // แปลงจากเวลาจริง (instant) จึงไม่ขึ้นกับโซนเวลาที่ตั้งใน timezone
        scheduledDate: tz.TZDateTime.from(a.at, tz.UTC),
        notificationDetails: _details,
        androidScheduleMode: mode,
        payload: a.noteId,
      );
    }
  }
}

/// กดปุ่ม "หยุดเตือน" ตอนแอปไม่ได้เปิดอยู่ — ระบบปิดแจ้งเตือน (หยุดเสียง) ให้แล้ว ไม่ต้องทำอะไรเพิ่ม
@pragma('vm:entry-point')
void _onBackgroundResponse(NotificationResponse response) {}
