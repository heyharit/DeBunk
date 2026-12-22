import 'dart:ui' as dart_ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Shows the sleek, concise student handbook modal
void showStudentHandbook(BuildContext context) {
  HapticFeedback.mediumImpact();
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => const StudentHandbookSheet(),
  );
}

class StudentHandbookSheet extends StatelessWidget {
  const StudentHandbookSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 20,
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: BackdropFilter(
          filter: dart_ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF161618).withOpacity(0.96)
                  : Colors.white.withOpacity(0.97),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
              border: Border(
                top: BorderSide(
                  color: isDark ? Colors.white12 : Colors.black12,
                ),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),

                // Handle bar
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: theme.dividerColor.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF6A11CB), Color(0xFF2575FC)],
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.bolt_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Student Handbook ⚡',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.4,
                              ),
                            ),
                            Text(
                              'Hidden features, pro-tips & shortcuts',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.hintColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                        color: theme.hintColor,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),
                const Divider(height: 1, thickness: 0.5),

                // Content List
                Flexible(
                  child: ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    children: [
                      _buildCheatCard(
                        context: context,
                        theme: theme,
                        icon: Icons.save_alt_rounded,
                        color: Colors.teal,
                        tag: "📍 HOME TAB • SAVES & PRESETS",
                        title: "Saves & Attendance Snapshots",
                        bullets: [
                          "Tap Saves on the home page anytime to store multiple versions of your semester data.",
                          "Great for tracking attendance before and after college fests or midterms.",
                        ],
                      ),
                      const SizedBox(height: 12),

                      _buildCheatCard(
                        context: context,
                        theme: theme,
                        icon: Icons.school_rounded,
                        color: Colors.deepPurpleAccent,
                        tag: "📍 GPA TAB • MARKS & GRADES",
                        title: "GPA Alchemist & PDF Parser",
                        bullets: [
                          "Head to the GPA tab to calculate SGPA and CGPA with your university credit weights.",
                          "Import your university mark-sheet PDF directly to auto-fill course codes and credits.",
                          "Simulate 'what-if' grade targets before writing end-semester exams.",
                        ],
                      ),
                      const SizedBox(height: 12),

                      _buildCheatCard(
                        context: context,
                        theme: theme,
                        icon: Icons.palette_rounded,
                        color: Colors.pinkAccent,
                        tag: "📍 SETTINGS TAB • THEMES & STYLING",
                        title: "Aesthetic Themes & Custom Styling",
                        bullets: [
                          "Choose between Cyberpunk, Midnight AMOLED, Soft Pastel, and Retro Neon themes in Settings.",
                          "AMOLED Black saves maximum battery on OLED smartphone displays.",
                        ],
                      ),
                      const SizedBox(height: 12),

                      _buildCheatCard(
                        context: context,
                        theme: theme,
                        icon: Icons.widgets_rounded,
                        color: Colors.amber.shade800,
                        tag: "📍 ANDROID OS • HOME SCREEN WIDGET",
                        title: "DeBunk Widget on Android",
                        bullets: [
                          "Long-press your phone's home screen and add the DeBunk Widget.",
                          "Glance at your safe skips and attendance status without having to open the app.",
                        ],
                      ),
                      const SizedBox(height: 12),

                      _buildCheatCard(
                        context: context,
                        theme: theme,
                        icon: Icons.touch_app_rounded,
                        color: Colors.cyan,
                        tag: "📍 SHORTCUTS • POWER GESTURES",
                        title: "Quick Power Gestures",
                        bullets: [
                          "Tap the Eye Icon in the ERP input card to switch to the raw text editor anytime.",
                          "Slide your finger horizontally across the Target Card to adjust your goal in 1% steps.",
                          "In Schedule, tap any class to instantly test notification alarms and mute triggers.",
                        ],
                      ),
                      const SizedBox(height: 12),

                      _buildCheatCard(
                        context: context,
                        theme: theme,
                        icon: Icons.lock_outline_rounded,
                        color: Colors.blueAccent,
                        tag: "🔒 PRIVACY • ZERO SERVERS",
                        title: "100% Offline & Private",
                        bullets: [
                          "Your college credentials, grades, and attendance never touch any external server.",
                          "All calculations run locally on your device with sub-millisecond response time.",
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Bottom encouraging badge
                      Center(
                        child: Text(
                          "Crafted with 🖤 for college students who value their time.",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: theme.hintColor.withOpacity(0.7),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCheatCard({
    required BuildContext context,
    required ThemeData theme,
    required IconData icon,
    required Color color,
    required String tag,
    required String title,
    required List<String> bullets,
  }) {
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withOpacity(0.04)
            : Colors.black.withOpacity(0.02),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withOpacity(isDark ? 0.25 : 0.2),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(isDark ? 0.2 : 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tag,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        color: color,
                        letterSpacing: 0.6,
                      ),
                    ),
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final bullet in bullets) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 6.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "• ",
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      bullet,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isDark ? Colors.white70 : Colors.black87,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
