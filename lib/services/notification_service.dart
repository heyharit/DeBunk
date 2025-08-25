// lib/services/notification_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:bunkmate/models/schedule_entry.dart';

// ─── Notification ID scheme ───────────────────────────────────────────────────
//  10000-10013  : Proactive daily attendance alerts (15 min before first class)
//  20000+       : Per-class attendance reminders  (dayOfWeek*1000 + slot*10 + week)
// ─────────────────────────────────────────────────────────────────────────────

const String _classNotifChannelId    = 'class_reminders_channel';
const String _classNotifChannelName  = 'Class Reminders';
const String _alertNotifChannelId    = 'attendance_alerts_channel';
const String _alertNotifChannelName  = 'Attendance Alerts';
const String _actionYes = 'ACTION_ATTENDED';
const String _actionNo = 'ACTION_BUNKED';
const String _actionCancel = 'ACTION_CANCELLED';

// ─── Background response handler ─────────────────────────────────────────────
// Must be a top-level function annotated with @pragma('vm:entry-point').
// Runs when user taps Yes/No without opening the app.
@pragma('vm:entry-point')
void notificationResponseDispatcher(NotificationResponse response) async {
  final actionId = response.actionId;
  final payload  = response.payload;

  if (actionId == null && payload == null) return;
  if (actionId != null && actionId != _actionYes && actionId != _actionNo && actionId != _actionCancel) return;
  if (actionId == null) return; // Body tap with no action — ignore

  try {
    WidgetsFlutterBinding.ensureInitialized(); // ✨ FIX: Initialize bindings for SharedPreferences in background

    final data     = jsonDecode(payload ?? '{}') as Map<String, dynamic>;
    final subject  = data['subject']  as String?;
    final dateStr  = data['date']     as String?;
    final duration = data['duration'] as int? ?? 1;

    if (subject == null || dateStr == null) return;

    final String status;
    if (actionId == _actionYes) {
      status = 'attended';
    } else if (actionId == _actionCancel) {
      status = 'canceled';
    } else {
      status = 'missed';
    }

    // Write to a pending queue — AttendanceProvider drains this on next resume
    final prefs       = await SharedPreferences.getInstance();
    final existingRaw = prefs.getString('pending_quick_logs') ?? '[]';
    final List existing = jsonDecode(existingRaw);
    existing.add({
      'subject':  subject,
      'date':     dateStr,
      'status':   status,
      'duration': duration,
    });
    await prefs.setString('pending_quick_logs', jsonEncode(existing));
    debugPrint('Notification action logged: $status -> $subject');

    // ✨ FIX: Provide instant visual feedback via a confirmation notification
    await NotificationService.init();
    final String emoji = actionId == _actionYes ? '✅' : '❌';
    final String actionText = actionId == _actionYes ? 'Attended' : (actionId == _actionCancel ? 'Cancelled' : 'Bunked');
    
    await NotificationService._plugin.show(
      9999, // Static ID for confirmations
      'Attendance Logged',
      '$emoji Marked $actionText for $subject.',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _classNotifChannelId,
          _classNotifChannelName,
          channelDescription: 'Reminders to mark your class attendance',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: false,
          presentSound: false,
        ),
      ),
    );

  } catch (e) {
    debugPrint('Notification response error: $e');
  }
}

// ─── NotificationService ──────────────────────────────────────────────────────
class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  // ── INIT ──────────────────────────────────────────────────────────────────
  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    tz.initializeTimeZones();
    try {
      final String tz_ = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(tz_));
    } catch (e) {
      debugPrint('Timezone init error: $e');
    }

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );

    await _plugin.initialize(
      const InitializationSettings(android: androidSettings, iOS: iosSettings),
      onDidReceiveNotificationResponse:           notificationResponseDispatcher,
      onDidReceiveBackgroundNotificationResponse: notificationResponseDispatcher,
    );

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await android?.createNotificationChannel(const AndroidNotificationChannel(
      _classNotifChannelId,
      _classNotifChannelName,
      description: 'Reminders to mark your class attendance',
      importance: Importance.high,
    ));
    await android?.createNotificationChannel(const AndroidNotificationChannel(
      _alertNotifChannelId,
      _alertNotifChannelName,
      description: 'Smart attendance alerts before your first class',
      importance: Importance.high,
    ));
  }

  // ── PERMISSION ────────────────────────────────────────────────────────────
  // Requests POST_NOTIFICATIONS (Android 13+) and SCHEDULE_EXACT_ALARM (Android 12+).
  // Both are needed for reliable, on-time notification delivery.
  static Future<bool> requestPermissionIfNeeded() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return true; // iOS — handled by DarwinInitializationSettings

    // 1. POST_NOTIFICATIONS (Android 13+ / API 33+)
    final notifGranted = await android.requestNotificationsPermission();
    if (notifGranted == false) return false;

    return true;
  }

  // Requests SCHEDULE_EXACT_ALARM and Battery Optimizations when the user explicitly turns on proactive alerts.
  static Future<bool> requestProactivePermissions() async {
    // Make sure basic notifications are granted first
    final basicGranted = await requestPermissionIfNeeded();
    if (!basicGranted) return false;

    if (Platform.isAndroid) {
      final exactAlarmStatus = await Permission.scheduleExactAlarm.status;
      if (!exactAlarmStatus.isGranted) {
        final result = await Permission.scheduleExactAlarm.request();
        debugPrint('SCHEDULE_EXACT_ALARM request result: $result');
      }
      
      final batteryStatus = await Permission.ignoreBatteryOptimizations.status;
      if (!batteryStatus.isGranted) {
        final batteryResult = await Permission.ignoreBatteryOptimizations.request();
        debugPrint('IGNORE_BATTERY_OPTIMIZATIONS request result: $batteryResult');
      }
    }
    return true;
  }

  // ── SIMPLE ONE-SHOT NOTIFICATION (legacy / confirmation use) ─────────────
  static Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    await init();
    final BigTextStyleInformation bigText = BigTextStyleInformation(
      body,
      htmlFormatBigText: true,
      contentTitle: title,
      htmlFormatContentTitle: true,
    );

    await _plugin.show(
      id,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _alertNotifChannelId,
          _alertNotifChannelName,
          channelDescription: 'Smart attendance alerts before your first class',
          importance: Importance.high,
          priority: Priority.high,
          styleInformation: bigText,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: payload,
    );
  }

  // ── PER-CLASS REMINDER NOTIFICATIONS (fire at class start) ───────────────
  // Schedules one notification per class slot for the next 2 weeks.
  // Gated behind the proactive_alerts toggle (premium feature).
  // Also keeps proactive day-alerts in sync.
  static Future<void> scheduleClassNotifications(
    List<ScheduleEntry> schedule,
  ) async {
    await init();

    // Class reminders (fire at class start) are ALWAYS scheduled —
    // they are the core feature, not gated behind any toggle.
    // The proactive daily "15 min before" alert IS gated behind the toggle.
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    await cancelAllClassNotifications();

    if (schedule.isEmpty) {
      await scheduleProactiveAlertNotifications(schedule);
      return;
    }

    final now = tz.TZDateTime.now(tz.local);
    int scheduled = 0;
    
    final double? currentAgg = prefs.getDouble('cached_current_percentage');
    final String aggString = (currentAgg != null && currentAgg > 0) ? '\n📊 Overall: ${currentAgg.toStringAsFixed(1)}%' : '';

    for (int weekOffset = 0; weekOffset < 2; weekOffset++) {
      for (final entry in schedule) {
        try {
          final parts  = entry.startTime.split(':');
          final hour   = int.parse(parts[0]);
          final minute = int.parse(parts[1]);

          final targetDay     = entry.dayOfWeek; // 1=Mon…7=Sun
          int daysUntilTarget = (targetDay - now.weekday + 7) % 7;

          if (daysUntilTarget == 0 && weekOffset == 0) {
            final todayAtTime = tz.TZDateTime(
                tz.local, now.year, now.month, now.day, hour, minute);
            if (todayAtTime.isBefore(now)) daysUntilTarget = 7;
          }

          final scheduledDate = tz.TZDateTime(
            tz.local,
            now.year, now.month,
            now.day + daysUntilTarget + (weekOffset * 7),
            hour, minute,
          );
          if (scheduledDate.isBefore(now)) continue;

          // Deterministic ID: stable regardless of list order or additions.
          // dayOfWeek(1-7) * 10000 + hour * 100 + minute gives a unique base per slot.
          // weekOffset (0 or 1) adds 0 or 1 to distinguish the two scheduled weeks.
          // Range: 20000–27561 for week0, 20001–27562 for week1 — safely above 10000 proactive IDs.
          final int notifId = 20000
              + entry.dayOfWeek * 10000
              + hour * 100
              + minute
              + weekOffset;

          final dateOnly = DateTime(scheduledDate.year, scheduledDate.month, scheduledDate.day);
          final payload = jsonEncode({
            'subject':  entry.subjectName,
            'date':     dateOnly.toIso8601String(),
            'duration': entry.durationHours,
          });

          try {
            await _plugin.zonedSchedule(
              notifId,
              'Class Starting: ${entry.subjectName}',
              'Are you attending ${entry.subjectName}? Mark your attendance.$aggString',
              scheduledDate,
              NotificationDetails(
                android: AndroidNotificationDetails(
                  _classNotifChannelId,
                  _classNotifChannelName,
                  channelDescription: 'Reminders to mark your class attendance',
                  importance: Importance.high,
                  priority: Priority.high,
                  actions: const <AndroidNotificationAction>[
                    AndroidNotificationAction(
                      _actionYes, '✅ Attend',
                      showsUserInterface: false,
                      cancelNotification: true,
                    ),
                    AndroidNotificationAction(
                      _actionNo, '❌ Bunk',
                      showsUserInterface: false,
                      cancelNotification: true,
                    ),
                    AndroidNotificationAction(
                      _actionCancel, '🚫 Cancelled',
                      showsUserInterface: false,
                      cancelNotification: true,
                    ),
                  ],
                ),
                iOS: const DarwinNotificationDetails(
                  presentAlert: true,
                  presentBadge: false,
                  presentSound: true,
                  categoryIdentifier: 'CLASS_ATTENDANCE',
                ),
              ),
              androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime,
              payload: payload,
            );
          } catch (exactError) {
            debugPrint('exactAllowWhileIdle failed, falling back to inexact: $exactError');
            await _plugin.zonedSchedule(
              notifId,
              'Class Starting: ${entry.subjectName}',
              'Are you attending ${entry.subjectName}? Mark your attendance.$aggString',
              scheduledDate,
              NotificationDetails(
                android: AndroidNotificationDetails(
                  _classNotifChannelId,
                  _classNotifChannelName,
                  channelDescription: 'Reminders to mark your class attendance',
                  importance: Importance.high,
                  priority: Priority.high,
                  actions: const <AndroidNotificationAction>[
                    AndroidNotificationAction(
                      _actionYes, '✅ Attend',
                      showsUserInterface: false,
                      cancelNotification: true,
                    ),
                    AndroidNotificationAction(
                      _actionNo, '❌ Bunk',
                      showsUserInterface: false,
                      cancelNotification: true,
                    ),
                    AndroidNotificationAction(
                      _actionCancel, '🚫 Cancelled',
                      showsUserInterface: false,
                      cancelNotification: true,
                    ),
                  ],
                ),
                iOS: const DarwinNotificationDetails(
                  presentAlert: true,
                  presentBadge: false,
                  presentSound: true,
                  categoryIdentifier: 'CLASS_ATTENDANCE',
                ),
              ),
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime,
              payload: payload,
            );
          }
          scheduled++;
          debugPrint('Class notif scheduled: ${entry.subjectName} @ $scheduledDate (id=$notifId)');
        } catch (e) {
          debugPrint('Error scheduling class notif for ${entry.subjectName}: $e');
        }
      }
    }

    debugPrint('Notifications: scheduled $scheduled class reminders.');
    // Keep proactive alerts in sync
    await scheduleProactiveAlertNotifications(schedule);
  }

  static Future<void> cancelAllClassNotifications() async {
    try {
      final pending = await _plugin.pendingNotificationRequests();
      for (final n in pending) {
        if (n.id >= 20000) await _plugin.cancel(n.id);
      }
    } catch (e) {
      debugPrint('Error cancelling class notifications: $e');
    }
  }

  // ── PROACTIVE ALERTS (15 min before first class of each day) ─────────────
  // IDs 10000–10013 (one per day slot for the next 14 days).
  static Future<void> scheduleProactiveAlertNotifications(
    List<ScheduleEntry> schedule,
  ) async {
    await init();
    await cancelProactiveAlertNotifications();

    // Only the proactive 15-min-early alert is gated behind the toggle
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final alertsEnabled = prefs.getBool('proactive_alerts') ?? false;
    if (!alertsEnabled) {
      debugPrint('Notifications: proactive_alerts OFF — skipping daily alerts.');
      return;
    }

    if (schedule.isEmpty) return;

    // Group entries by day of week → find the earliest start time per day
    final Map<int, String> earliestPerDay = {}; // dayOfWeek → 'HH:mm'
    for (final entry in schedule) {
      final existing = earliestPerDay[entry.dayOfWeek];
      if (existing == null || entry.startTime.compareTo(existing) < 0) {
        earliestPerDay[entry.dayOfWeek] = entry.startTime;
      }
    }

    final now = tz.TZDateTime.now(tz.local);

    int notifIndex = 0;
    // Schedule for the next 14 days
    for (int dayOffset = 0; dayOffset < 14; dayOffset++) {
      final targetDate = now.add(Duration(days: dayOffset));
      // DateTime weekday: 1=Mon…7=Sun, same as ScheduleEntry.dayOfWeek
      final weekday = targetDate.weekday;

      final earliestTime = earliestPerDay[weekday];
      if (earliestTime == null) continue; // No classes this day

      final parts  = earliestTime.split(':');
      final hour   = int.parse(parts[0]);
      final minute = int.parse(parts[1]);

      // 15 minutes before first class
      var alertTime = tz.TZDateTime(
        tz.local,
        targetDate.year, targetDate.month, targetDate.day,
        hour, minute,
      ).subtract(const Duration(minutes: 15));

      if (alertTime.isBefore(now)) continue; // Already passed today

      final notifId = 10000 + notifIndex;
      notifIndex++;

      // Build a helpful body using cached attendance data from SharedPreferences
      final prefs       = await SharedPreferences.getInstance();
      final maxDrop     = prefs.getInt('cached_max_droppable') ?? 0;
      final required    = prefs.getInt('cached_required_attend') ?? 0;
      final String body;
      if (maxDrop > 0) {
        body = 'You can still skip $maxDrop class${maxDrop == 1 ? '' : 'es'} and stay safe. First class starts at $earliestTime.';
      } else if (required > 0) {
        body = 'You need to attend $required more class${required == 1 ? '' : 'es'} to reach your target. First class at $earliestTime.';
      } else {
        body = 'Your first class today starts at $earliestTime. Check your attendance!';
      }

      try {
        try {
          await _plugin.zonedSchedule(
            notifId,
            '📚 Classes today — check attendance',
            body,
            alertTime,
            NotificationDetails(
              android: AndroidNotificationDetails(
                _alertNotifChannelId,
                _alertNotifChannelName,
                channelDescription: 'Smart attendance alerts before your first class',
                importance: Importance.high,
                priority: Priority.high,
                styleInformation: BigTextStyleInformation(
                  body,
                  htmlFormatBigText: false,
                  contentTitle: '📚 Classes today — check attendance',
                ),
              ),
              iOS: const DarwinNotificationDetails(
                presentAlert: true,
                presentBadge: false,
                presentSound: true,
              ),
            ),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        } catch (exactError) {
          debugPrint('Proactive alert exactAllowWhileIdle failed, falling back: $exactError');
          await _plugin.zonedSchedule(
            notifId,
            '📚 Classes today — check attendance',
            body,
            alertTime,
            NotificationDetails(
              android: AndroidNotificationDetails(
                _alertNotifChannelId,
                _alertNotifChannelName,
                channelDescription: 'Smart attendance alerts before your first class',
                importance: Importance.high,
                priority: Priority.high,
                styleInformation: BigTextStyleInformation(
                  body,
                  htmlFormatBigText: false,
                  contentTitle: '📚 Classes today — check attendance',
                ),
              ),
              iOS: const DarwinNotificationDetails(
                presentAlert: true,
                presentBadge: false,
                presentSound: true,
              ),
            ),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        }
        debugPrint('Proactive alert scheduled: $alertTime (day $weekday, first class $earliestTime)');
      } catch (e) {
        debugPrint('Error scheduling proactive alert: $e');
      }
    }
  }

  static Future<void> cancelProactiveAlertNotifications() async {
    try {
      final pending = await _plugin.pendingNotificationRequests();
      for (final n in pending) {
        if (n.id >= 10000 && n.id < 20000) await _plugin.cancel(n.id);
      }
    } catch (e) {
      debugPrint('Error cancelling proactive alerts: $e');
    }
  }
}
