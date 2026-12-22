import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:workmanager/workmanager.dart';

import 'package:bunkmate/providers/settings_provider.dart';
import 'package:bunkmate/providers/theme_provider.dart';
import 'package:bunkmate/providers/ad_provider.dart';
import 'package:bunkmate/services/remote_config_service.dart';
import 'package:bunkmate/helpers/toast_helper.dart';
import 'package:bunkmate/helpers/update_result.dart';
import 'package:bunkmate/helpers/update_cache.dart';
import 'package:bunkmate/services/notification_service.dart';
import 'package:bunkmate/services/hive_service.dart';
import 'package:bunkmate/services/dnd_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsCoordinator {
  bool _isUnlockingDarkMode = false;

  // ----------------------------
  // UPDATE CHECK
  // ----------------------------
  // Future<void> checkForUpdates({
  //   required BuildContext context,
  //   required VoidCallback onStart,
  //   required VoidCallback onFinish,
  //   required void Function(String latestVersion, String url, bool forceUpdate)
  //   onUpdateAvailable,
  // }) async {
  //   onStart();

  //   try {
  //     final currentInfo = await PackageInfo.fromPlatform();
  //     final currentCode = int.tryParse(currentInfo.buildNumber) ?? 0;

  //     await RemoteConfigService.instance.fetchAndActivate();

  //     final latestCode = RemoteConfigService.instance.getInt(
  //       'latest_version_code',
  //     );
  //     final latestName = RemoteConfigService.instance.getString(
  //       'latest_version_name',
  //     );
  //     final updateUrl = RemoteConfigService.instance.getString('update_url');

  //     final forceUpdate = RemoteConfigService.instance.getBool('force_update');

  //     if (latestCode > currentCode && latestCode > 0) {
  //       onUpdateAvailable(latestName, updateUrl, forceUpdate);
  //     } else {
  //       showTopToast('✅ You have the latest version (${currentInfo.version})');
  //     }
  //   } catch (_) {
  //     showErrorToast('Could not check for updates.');
  //   } finally {
  //     onFinish();
  //   }
  // }
  static const updateCacheTTL = Duration(hours: 6);

  /// Returns true if [remote] is semantically newer than [current] (e.g. '1.3.8' > '1.3.7').
  /// Handles prefixes like 'v'/'V', build numbers ('+38'), and pre-release tags ('-beta').
  static bool isVersionGreater(String remote, String current) {
    String clean(String v) {
      var s = v.trim();
      if (s.startsWith('v') || s.startsWith('V')) {
        s = s.substring(1).trim();
      }
      return s.split('+').first.split('-').first.trim();
    }

    final cleanRemote = clean(remote);
    final cleanCurrent = clean(current);

    if (cleanRemote.isEmpty || cleanCurrent.isEmpty) return false;

    final remoteParts = cleanRemote
        .split('.')
        .map((e) => int.tryParse(e) ?? 0)
        .toList();
    final currentParts = cleanCurrent
        .split('.')
        .map((e) => int.tryParse(e) ?? 0)
        .toList();

    final maxLen = remoteParts.length > currentParts.length
        ? remoteParts.length
        : currentParts.length;

    for (int i = 0; i < maxLen; i++) {
      final r = i < remoteParts.length ? remoteParts[i] : 0;
      final c = i < currentParts.length ? currentParts[i] : 0;
      if (r > c) return true;
      if (r < c) return false;
    }
    return false;
  }

  Future<UpdateResult> checkAppUpdate({bool allowCache = true}) async {
    final prefs = await SharedPreferences.getInstance();

    // ----------------------------
    // 1️⃣ Read cache
    // ----------------------------
    final cachedResult = prefs.getString(UpdateCacheKeys.result);
    final checkedAtMs = prefs.getInt(UpdateCacheKeys.checkedAt);
    final cachedBuild = prefs.getString('cached_build_number');
    final cachedVersion = prefs.getString('cached_version_name');

    // ----------------------------
    // 2️⃣ Get current app version
    // ----------------------------
    final info = await PackageInfo.fromPlatform();
    final currentBuild = info.buildNumber;
    final currentCode = int.tryParse(currentBuild) ?? 0;
    final currentVersion = info.version;

    // ----------------------------
    // 3️⃣ Invalidate cache on update
    // ----------------------------
    if (cachedBuild != currentBuild || cachedVersion != currentVersion) {
      await prefs.remove(UpdateCacheKeys.result);
      await prefs.remove(UpdateCacheKeys.checkedAt);
      await prefs.remove(UpdateCacheKeys.latestCode);
      await prefs.remove('cached_latest_name');
      await prefs.setString('cached_build_number', currentBuild);
      await prefs.setString('cached_version_name', currentVersion);
    }

    // ----------------------------
    // 4️⃣ Use cache if valid
    // ----------------------------
    if (allowCache &&
        cachedResult != null &&
        checkedAtMs != null &&
        cachedBuild == currentBuild &&
        cachedVersion == currentVersion) {
      final checkedAt = DateTime.fromMillisecondsSinceEpoch(checkedAtMs);

      if (DateTime.now().difference(checkedAt) < updateCacheTTL) {
        return UpdateResult.from(cachedResult);
      }
    }

    // ----------------------------
    // 5️⃣ Live remote fetch
    // ----------------------------
    if (!allowCache) {
      await RemoteConfigService.instance.fetchAndActivate();
    }

    final remote = RemoteConfigService.instance;

    final minSupported = remote.minSupportedVersion;
    final latestCode = remote.getInt('latest_version_code');
    final latestName = remote.getString('latest_version_name');
    final forceFlag = remote.getBool('force_update');

    final bool isCodeNewer = latestCode > currentCode && latestCode > 0;
    final bool isNameNewer = isVersionGreater(latestName, currentVersion);
    final bool hasNewerVersion = isCodeNewer || isNameNewer;

    late UpdateResult result;

    if (minSupported > 0 && currentCode < minSupported) {
      result = UpdateResult.force;
    } else if (forceFlag && hasNewerVersion) {
      result = UpdateResult.force;
    } else if (hasNewerVersion) {
      result = UpdateResult.optional;
    } else {
      result = UpdateResult.none;
    }

    // ----------------------------
    // 6️⃣ Cache result
    // ----------------------------
    if (result != UpdateResult.force) {
      await prefs.setString(UpdateCacheKeys.result, result.value);
    }

    await prefs.setInt(
      UpdateCacheKeys.checkedAt,
      DateTime.now().millisecondsSinceEpoch,
    );
    await prefs.setInt(UpdateCacheKeys.latestCode, latestCode);
    await prefs.setString('cached_latest_name', latestName);

    return result;
  }

  void toggleDarkModeWithTease({
    required BuildContext context,
    required ThemeProvider themeProvider,
    required AdProvider adProvider,
    required bool mounted,
    required VoidCallback showUnlockDialog,
  }) {
    // 🛑 HARD STOP: block spam
    if (_isUnlockingDarkMode) return;
    _isUnlockingDarkMode = true;

    final bool currentlyDark = themeProvider.isDarkMode;
    final bool tryingToTurnOn = !currentlyDark;

    HapticFeedback.lightImpact();

    try {
      // ✅ Turning OFF is always allowed
      if (!tryingToTurnOn) {
        themeProvider.applyTheme(ThemeMode.light, persist: true);
        return;
      }

      // ✅ Already unlocked
      if (adProvider.isDarkThemeUnlocked) {
        themeProvider.applyTheme(ThemeMode.dark, persist: true);
        return;
      }

      // 👀 PREVIEW (temporary, non-persistent)
      final originalTheme = themeProvider.themeMode;
      themeProvider.applyTheme(ThemeMode.dark);

      Future.delayed(const Duration(milliseconds: 1010), () {
        if (!mounted) return;

        // 🔍 Re-check lock state (important)
        final stillLocked = !context.read<AdProvider>().isDarkThemeUnlocked;
        if (!stillLocked) return;

        // 🔄 Revert
        themeProvider.applyTheme(originalTheme);

        // 🎬 Show unlock dialog after revert settles
        Future.delayed(const Duration(milliseconds: 400), () {
          if (!mounted) return;
          FocusScope.of(context).unfocus();
          showUnlockDialog();
        });
      });
    } finally {
      // 🔓 Release lock slightly after flow finishes
      Future.delayed(const Duration(milliseconds: 1400), () {
        _isUnlockingDarkMode = false;
      });
    }
  }

  // ----------------------------
  // PROACTIVE ALERTS
  // ----------------------------
  // Proactive alerts now fire 15 minutes before the first class of each day
  // using flutter_local_notifications zonedSchedule — no Workmanager needed.

  Future<void> toggleShowResultOverlay(
      bool value, SettingsProvider provider) async {
    await provider.setShowResultOverlay(value);
    HapticFeedback.selectionClick();
  }

  Future<void> toggleClassMode(
      bool value, SettingsProvider provider) async {
    await provider.setEnableClassMode(value);
    HapticFeedback.selectionClick();
    
    // Sync the schedule to either schedule or cancel all alarms.
    final schedule = HiveService.getSchedule();
    DndService.syncScheduleAlarms(schedule);
  }

  void toggleProactiveAlerts(bool value, SettingsProvider provider) async {
    HapticFeedback.lightImpact();

    final prefs = await SharedPreferences.getInstance();

    if (value) {
      final granted = await NotificationService.requestProactivePermissions();

      if (!granted) {
        showErrorToast('Notification permission denied');
        await prefs.setBool('proactive_alerts', false);
        provider.setProactiveAlerts(false);
        return;
      }

      await prefs.setBool('proactive_alerts', true);
      provider.setProactiveAlerts(true);

      // ✨ FIX: Register Workmanager background task to heal alarms automatically
      Workmanager().registerPeriodicTask(
        'dailyCheck',
        'dailyAttendanceCheck8AM',
        frequency: const Duration(hours: 24),
        initialDelay: const Duration(minutes: 5), // run shortly after enabling to sync
        existingWorkPolicy: ExistingWorkPolicy.replace,
        constraints: Constraints(
          networkType: NetworkType.not_required,
        ),
      );

      // Schedule all class reminders and proactive alerts (next 14 days)
      final schedule = HiveService.getSchedule();
      await NotificationService.scheduleClassNotifications(schedule);

      showTopToast('Proactive Alerts Enabled.');
      await NotificationService.showNotification(
        id: 999,
        title: 'Alerts Enabled ✅',
        body: 'You will now get a heads-up 15 minutes before your first class on days you have classes!',
      );
    } else {
      await NotificationService.cancelProactiveAlertNotifications();
      Workmanager().cancelByUniqueName('dailyCheck');
      await prefs.setBool('proactive_alerts', false);
      provider.setProactiveAlerts(false);
      showTopToast('Alerts Disabled.');
    }
  }
}
