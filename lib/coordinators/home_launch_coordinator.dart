import 'package:shared_preferences/shared_preferences.dart';
import 'package:bunkmate/providers/attendance_provider.dart';
import 'package:bunkmate/widgets/debunk_tour_modal.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class HomeLaunchCoordinator {
  static Future<void> handle({
    required BuildContext context,
    required SharedPreferences prefs,
  }) async {
    final bool hasSeenTour = prefs.getBool('has_seen_debunk_tour') ?? false;

    // Show the interactive tour on first launch after install
    if (!hasSeenTour) {
      // Delay slightly for smooth transition after home page mounts
      Future.delayed(const Duration(milliseconds: 500), () {
        if (context.mounted) {
          showDeBunkTour(context);
        }
      });
      return;
    }

    final provider = context.read<AttendanceProvider>();
    if (provider.rawData.isNotEmpty) return;

    final preference = prefs.getString('loadPreference') ?? 'none';
    if (preference == 'clipboard') {
      return;
    }

    if (preference == 'resume') {
      return;
    }
  }
}
