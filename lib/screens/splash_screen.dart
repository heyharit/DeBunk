import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:bunkmate/screens/main_screen.dart';
import 'package:bunkmate/services/remote_config_service.dart';
import 'package:bunkmate/settings/settings_coordinator.dart';
import 'package:bunkmate/helpers/update_result.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:bunkmate/widgets/whats_new_list.dart';
import 'package:bunkmate/services/notification_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _controller;

  // Expected duration of Lottie animation
  final int _lottieDurationMs = 1500;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _lottieDurationMs),
    );

    // Timer(Duration(milliseconds: _minSplashTimeMs), () {
    //   if (!mounted)
    //     return; //Your timer runs even if the widget is disposed early.
    //   _minimumTimePassed = true;
    //   _navigateToHome();
    // });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _boot();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _boot() async {
    final coordinator = SettingsCoordinator();

    // 🔥 HARD FETCH — NO CACHE
    await RemoteConfigService.instance.fetchAndActivate();
    final result = await coordinator.checkAppUpdate(allowCache: false);

    if (!mounted) return;

    if (result == UpdateResult.force) {
      await _showUpdateDialog(isForce: true);
      return; // 🛑 HARD STOP for force update
    }

    if (result == UpdateResult.optional) {
      // 🌟 Show update popup for optional update; user can choose 'Later' or 'Get it Now'
      await _showUpdateDialog(isForce: false);
      if (!mounted) return;
    }

    await _proceedToApp();
  }

  Future<void> _proceedToApp() async {
    if (!mounted) return;

    // ✅ Always request notification permission at first launch
    // This is the ONLY place we ask — on Android 13+ without this,
    // zero notifications will ever appear regardless of scheduling.
    await NotificationService.init();
    await NotificationService.requestPermissionIfNeeded();

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const MainScreen(),
        transitionDuration: const Duration(milliseconds: 600),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
    unawaited(RemoteConfigService.instance.fetchAndActivate());
  }

  Future<void> _showUpdateDialog({required bool isForce}) async {
    final remote = RemoteConfigService.instance;

    final updateUrl = remote.getString('update_url');
    final latestVersion = remote.getString('latest_version_name');

    final whatsNewItems = remote.getWhatsNewItems();
    final whatsNewTitle = remote.whatsNewTitle.isNotEmpty
        ? remote.whatsNewTitle
        : 'What’s New ✨';

    await showDialog(
      context: context,
      barrierDismissible: !isForce,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final isDark = theme.brightness == Brightness.dark;

        return PopScope(
          canPop: !isForce,
          child: Dialog(
            insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(26),
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(ctx).height * 0.84,
                maxWidth: 420,
              ),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isForce
                        ? (isDark
                            ? [
                                Colors.red.shade900.withValues(alpha: 0.45),
                                Colors.orange.shade800.withValues(alpha: 0.18),
                              ]
                            : [
                                Colors.red.shade100.withValues(alpha: 0.75),
                                Colors.orange.shade50.withValues(alpha: 0.35),
                              ])
                        : (isDark
                            ? [
                                Colors.green.shade900.withValues(alpha: 0.35),
                                Colors.teal.shade800.withValues(alpha: 0.15),
                              ]
                            : [
                                Colors.green.shade100.withValues(alpha: 0.6),
                                Colors.teal.shade50.withValues(alpha: 0.3),
                              ]),
                  ),
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 📜 Scrollable content (Header + Changelog)
                    Flexible(
                      child: Scrollbar(
                        thumbVisibility: whatsNewItems.length > 2,
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(22, 26, 22, 12),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // 🔥 ICON
                              Container(
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: (isForce ? Colors.red : Colors.green)
                                      .withValues(alpha: 0.18),
                                  boxShadow: [
                                    BoxShadow(
                                      color: (isForce ? Colors.red : Colors.green)
                                          .withValues(alpha: 0.35),
                                      blurRadius: 22,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  Icons.system_update_alt_rounded,
                                  size: 40,
                                  color: isForce ? Colors.redAccent : Colors.green,
                                ),
                              ),

                              const SizedBox(height: 18),

                              // 🔥 TITLE
                              Text(
                                isForce ? 'Update Required' : 'Update Available ✨',
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  color: isForce
                                      ? Colors.redAccent
                                      : (isDark
                                          ? Colors.greenAccent.shade400
                                          : Colors.green.shade800),
                                  letterSpacing: 0.3,
                                ),
                                textAlign: TextAlign.center,
                              ),

                              const SizedBox(height: 6),

                              Text(
                                isForce
                                    ? 'This version of DeBunk is no longer supported.'
                                    : 'A new version of DeBunk is ready with exciting updates & improvements!',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.hintColor,
                                ),
                                textAlign: TextAlign.center,
                              ),

                              const SizedBox(height: 14),

                              // VERSION BADGE
                              if (latestVersion.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: (isForce ? Colors.red : Colors.green)
                                        .withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  child: Text(
                                    'Latest version $latestVersion',
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: isForce
                                          ? Colors.red.shade300
                                          : (isDark
                                              ? Colors.greenAccent.shade200
                                              : Colors.green.shade700),
                                    ),
                                  ),
                                ),

                              // WHAT'S NEW
                              if (whatsNewItems.isNotEmpty) ...[
                                const SizedBox(height: 20),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    whatsNewTitle,
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                WhatsNewList(items: whatsNewItems),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),

                    // 🔘 Pinned Action Buttons (Always visible and accessible)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 10, 22, 22),
                      child: isForce
                          ? SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                icon: const Icon(Icons.flash_on_rounded),
                                label: const Text(
                                  'Update Now ⚡',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red.shade600,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  elevation: 6,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                onPressed: () async {
                                  if (updateUrl.isNotEmpty) {
                                    final uri = Uri.tryParse(updateUrl);
                                    if (uri != null) {
                                      await launchUrl(
                                        uri,
                                        mode: LaunchMode.externalApplication,
                                      );
                                    }
                                  }
                                },
                              ),
                            )
                          : Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => Navigator.of(ctx).pop(),
                                    style: OutlinedButton.styleFrom(
                                      padding:
                                          const EdgeInsets.symmetric(vertical: 14),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                    child: const Text(
                                      'Later',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    icon: const Icon(
                                      Icons.download_rounded,
                                      size: 18,
                                    ),
                                    label: const Text(
                                      'Get it Now 🤟🏻',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green.shade600,
                                      foregroundColor: Colors.white,
                                      padding:
                                          const EdgeInsets.symmetric(vertical: 14),
                                      elevation: 4,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                    onPressed: () async {
                                      if (updateUrl.isNotEmpty) {
                                        final uri = Uri.tryParse(updateUrl);
                                        if (uri != null) {
                                          await launchUrl(
                                            uri,
                                            mode: LaunchMode.externalApplication,
                                          );
                                        }
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // void _navigateToHome() {
  //   // Navigate only if BOTH animation is done (or controller ready) AND minimum time passed
  //   if (_minimumTimePassed && mounted) {
  //     Navigator.of(context).pushReplacement(
  //       PageRouteBuilder(
  //         pageBuilder: (context, animation, secondaryAnimation) =>
  //             const MainScreen(),
  //         transitionDuration: const Duration(
  //           milliseconds: 600,
  //         ), // Adjust fade duration
  //         transitionsBuilder: (context, animation, secondaryAnimation, child) {
  //           return FadeTransition(opacity: animation, child: child);
  //         },
  //       ),
  //     );
  //   }
  // }

  // void _navigateToHome() {
  //   if (!_minimumTimePassed || !mounted) return;

  //   // 🚫 If force update dialog is showing, do NOT navigate
  //   if (ModalRoute.of(context)?.isCurrent == false) {
  //     return;
  //   }

  //   Navigator.of(context).pushReplacement(
  //     PageRouteBuilder(
  //       pageBuilder: (context, animation, secondaryAnimation) =>
  //           const MainScreen(),
  //       transitionDuration: const Duration(milliseconds: 600),
  //       transitionsBuilder: (context, animation, secondaryAnimation, child) {
  //         return FadeTransition(opacity: animation, child: child);
  //       },
  //     ),
  //   );
  // }

  @override
  Widget build(BuildContext context) {
    // Get current theme brightness for potential color adjustments
    final Color backgroundColor = Theme.of(context).scaffoldBackgroundColor;

    return Scaffold(
      // Use Scaffold for background color matching theme
      backgroundColor: backgroundColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // --- Your Lottie Animation ---
            Lottie.asset(
              'assets/animations/splash_animation.json', // Your animation file
              controller: _controller,
              height: 200, // Adjust size
              width: 200, // Adjust size
              repeat: true,
              onLoaded: (composition) {
                // Configure the AnimationController with the Lottie file's duration
                // Ensure controller duration matches Lottie duration
                _controller
                  ..duration = composition.duration
                  ..repeat();
              },
              // Optional: Handle errors if animation fails to load
              errorBuilder: (context, error, stackTrace) {
                // _animationFinished = true;
                // _navigateToHome();
                return const SizedBox(height: 200); // Placeholder size
              },
            ),
            // const SizedBox(height: 20),
            // // --- Optional: App Name ---
            // Text(
            //   'Attendance Alchemist',
            //   style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            //     fontWeight: FontWeight.bold,
            //     color: Theme.of(context).colorScheme.primary,
            //   ),
            // ),
            // const SizedBox(height: 80), // Space at the bottom
          ],
        ),
      ),
    );
  }
}
