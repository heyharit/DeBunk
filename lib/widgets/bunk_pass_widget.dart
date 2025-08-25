import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';

class BunkPassWidget extends StatelessWidget {
  final int bufferHours;
  final int requiredHours;
  final double currentPercentage;
  final int targetPercentage;
  final bool isPro;

  const BunkPassWidget({
    Key? key,
    required this.bufferHours,
    required this.requiredHours,
    required this.currentPercentage,
    required this.targetPercentage,
    this.isPro = false,
  }) : super(key: key);

  String _getFlexMessage() {
    if (requiredHours > 0) {
      return "I need to attend $requiredHours hours straight to save my sem. Wish me luck!";
    } else if (bufferHours >= 15) {
      return "I have $bufferHours hours of buffer. I am legally a ghost.";
    } else if (bufferHours >= 5) {
      return "$bufferHours hours of safe skips remaining. Smooth sailing.";
    } else if (bufferHours > 0) {
      return "Only $bufferHours hours left before danger zone.";
    } else {
      return "Zero skips left. Living on the edge.";
    }
  }

  @override
  Widget build(BuildContext context) {
    // Generate a striking, "Cyberpunk/Neon" or "Dark Elegant" vibe
    final isDanger = requiredHours > 0 || bufferHours == 0;
    
    return Container(
      width: 1080 / 3, // Scaled down for flutter rendering, but high res enough
      height: 1920 / 3, // Standard 9:16 story ratio
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDanger 
              ? [const Color(0xFF2C0F0F), const Color(0xFF432020), const Color(0xFF642C2C)]
              : [const Color(0xFF0F2716), const Color(0xFF20432B), const Color(0xFF2C6442)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: Colors.white24, width: 2),
      ),
      child: Stack(
        children: [
          // Background noise or pattern effect can be added here if we had assets
          // We'll use a radial gradient glow instead
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.topRight,
                  radius: 1.5,
                  colors: [
                    isDanger ? Colors.redAccent.withOpacity(0.3) : Colors.greenAccent.withOpacity(0.3),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          
          // Elite Background Emblem
          Positioned(
            top: -20,
            right: -50,
            child: Transform.rotate(
              angle: 0.15,
              child: Opacity(
                opacity: 0.25,
                child: Image.asset(
                  isPro ? 'assets/icon/logopro.png' : 'assets/icon/hands_foreground.png',
                  width: 300,
                  height: 300,
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Spacer(),
                Text(
                  _getFlexMessage(),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    height: 1.1,
                    letterSpacing: -1,
                    shadows: [
                      Shadow(
                        color: isDanger ? Colors.redAccent : Colors.greenAccent,
                        blurRadius: 20,
                      )
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDanger ? Colors.redAccent.withOpacity(0.5) : Colors.greenAccent.withOpacity(0.5),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (isDanger ? Colors.redAccent : Colors.greenAccent).withOpacity(0.2),
                        blurRadius: 15,
                        spreadRadius: 2,
                      )
                    ]
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.analytics_outlined, color: isDanger ? Colors.redAccent : Colors.greenAccent, size: 22),
                      const SizedBox(width: 10),
                      Text(
                        'Current: ${currentPercentage.toStringAsFixed(1)}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                const Divider(color: Colors.white30, thickness: 1.5),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Image.asset(
                        isPro ? 'assets/icon/logopro.png' : 'assets/icon/hands_foreground.png',
                        width: 32,
                        height: 32,
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'DeBunk',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.5,
                          ),
                        ),
                        Text(
                          'Attendance, but smarter.',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Future<void> shareFlexCard({
    required BuildContext context,
    required int bufferHours,
    required int requiredHours,
    required double currentPercentage,
    required int targetPercentage,
    bool isPro = false,
  }) async {
    try {
      HapticFeedback.mediumImpact();
      final controller = ScreenshotController();
      
      final widget = MediaQuery(
        data: const MediaQueryData(),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: BunkPassWidget(
            bufferHours: bufferHours,
            requiredHours: requiredHours,
            currentPercentage: currentPercentage,
            targetPercentage: targetPercentage,
            isPro: isPro,
          ),
        ),
      );

      final image = await controller.captureFromWidget(
        widget,
        pixelRatio: 3.0,
        delay: const Duration(milliseconds: 100),
      );
      
      final directory = await getApplicationDocumentsDirectory();
      final imagePath = await File('${directory.path}/debunk_flex.png').create();
      await imagePath.writeAsBytes(image);

      await Share.shareXFiles(
        [XFile(imagePath.path)],
        text: 'Check out my attendance stats on DeBunk! 🎓',
      );
    } catch (e) {
      debugPrint('Error sharing flex card: $e');
    }
  }
}
