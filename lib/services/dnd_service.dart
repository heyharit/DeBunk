import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:bunkmate/models/schedule_entry.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:permission_handler/permission_handler.dart';

// ─── DndService ───────────────────────────────────────────────────────────────
class DndService {
  static const _channel = MethodChannel('com.themadbrogrammers.bunkmate/audio');

  /// Immediately set vibrate + low volume (call from UI for quick test)
  static Future<void> enableClassModeNow() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('enableClassMode');
    } catch (e) {
      debugPrint('enableClassModeNow failed: $e');
    }
  }

  /// Immediately restore normal mode (call from UI)
  static Future<void> disableClassModeNow() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('disableClassMode');
    } catch (e) {
      debugPrint('disableClassModeNow failed: $e');
    }
  }

  /// Schedule exact alarms for every class in the timetable for the next 14 days via native Android.
  static Future<void> syncScheduleAlarms(List<ScheduleEntry> schedule) async {
    if (!Platform.isAndroid) return;

    final prefs = await SharedPreferences.getInstance();
    final enableClassMode = prefs.getBool('enableClassMode') ?? true;
    
    if (!enableClassMode) {
      await cancelAll();
      debugPrint('DND: Class mode disabled. Cancelled alarms.');
      return;
    }

    final now = DateTime.now();
    List<List<DateTime>> rawIntervals = [];

    for (int weekOffset = 0; weekOffset < 2; weekOffset++) {
      for (final entry in schedule) {
        final parts = entry.startTime.split(':');
        if (parts.length != 2) continue;
        final hour = int.tryParse(parts[0]) ?? 9;
        final minute = int.tryParse(parts[1]) ?? 0;

        int daysUntil = entry.dayOfWeek - now.weekday;
        if (daysUntil < 0) daysUntil += 7;

        var nextStart = DateTime(now.year, now.month, now.day, hour, minute)
            .add(Duration(days: daysUntil + (weekOffset * 7)));

        final classEndThisWeek = nextStart.add(Duration(hours: entry.durationHours));
        
        // Only push to next week if the class has fully ended today
        if (daysUntil == 0 && weekOffset == 0 && classEndThisWeek.isBefore(now)) {
          nextStart = nextStart.add(const Duration(days: 7));
        }

        final nextEnd = nextStart.add(Duration(hours: entry.durationHours));

        if (nextEnd.isAfter(now)) {
          rawIntervals.add([nextStart, nextEnd]);
        }
      }
    }

    // Sort chronologically by start time
    rawIntervals.sort((a, b) => a[0].compareTo(b[0]));

    // Merge overlapping or close intervals (gap <= 5 minutes)
    List<List<DateTime>> mergedIntervals = [];
    for (final interval in rawIntervals) {
      if (mergedIntervals.isEmpty) {
        mergedIntervals.add(interval);
      } else {
        final last = mergedIntervals.last;
        // Check if current interval starts within 5 mins of the last interval's end
        // Using minutes: 6 so that exactly 5 minutes (e.g. 10:00 to 10:05) returns true
        if (interval[0].isBefore(last[1].add(const Duration(minutes: 6)))) {
          // Overlaps or is extremely close, extend the last interval's end time if necessary
          if (interval[1].isAfter(last[1])) {
            last[1] = interval[1];
          }
        } else {
          mergedIntervals.add(interval);
        }
      }
    }

    List<Map<String, int>> alarmList = [];
    int idOffset = 0;
    for (final interval in mergedIntervals) {
      alarmList.add({
        'startId': 30000 + idOffset,
        'endId': 40000 + idOffset,
        'startMillis': interval[0].millisecondsSinceEpoch,
        'endMillis': interval[1].millisecondsSinceEpoch,
      });
      idOffset++;
    }

    try {
      await _channel.invokeMethod('syncScheduleAlarms', {'alarms': alarmList});
      debugPrint('DND: Native alarms synced for next 14 days (Merged into ${mergedIntervals.length} blocks).');
    } catch (e) {
      debugPrint('Failed to sync native DND alarms: $e');
    }
  }

  static Future<void> cancelAll() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('syncScheduleAlarms', {'alarms': []});
    } catch (e) {
      debugPrint('cancelAll failed: $e');
    }
  }
}
