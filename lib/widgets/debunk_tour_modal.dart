import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Launches the interactive Instagram-style DeBunk feature tour
void showDeBunkTour(BuildContext context, {bool isReplay = false}) {
  HapticFeedback.mediumImpact();
  showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'DeBunk Tour',
    barrierColor: Colors.black.withOpacity(0.85),
    transitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (ctx, anim1, anim2) {
      return DeBunkTourModal(isReplay: isReplay);
    },
    transitionBuilder: (ctx, anim1, anim2, child) {
      return FadeTransition(
        opacity: CurvedAnimation(parent: anim1, curve: Curves.easeOut),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.95, end: 1.0).animate(
            CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic),
          ),
          child: child,
        ),
      );
    },
  );
}

class DeBunkTourModal extends StatefulWidget {
  final bool isReplay;
  const DeBunkTourModal({super.key, this.isReplay = false});

  @override
  State<DeBunkTourModal> createState() => _DeBunkTourModalState();
}

class _DeBunkTourModalState extends State<DeBunkTourModal>
    with SingleTickerProviderStateMixin {
  late final PageController _pageController;
  int _currentIndex = 0;

  final List<TourSlideData> _slides = const [
    TourSlideData(
      location: "📍 Home Tab",
      tag: "IMPORT & QUICK CALC",
      title: "Paste ERP or Punch Numbers",
      headlineEmoji: "⚡",
      gradient: [Color(0xFF1E3C72), Color(0xFF2A5298)],
      accentColor: Color(0xFF4FC3F7),
      icon: Icons.content_paste_rounded,
      chipText: "Zero-Hassle Attendance Parser",
      bullets: [
        TourBullet(
          icon: "📋",
          title: "1-Tap ERP Paste",
          subtitle: "Copy from your college portal & tap Paste — instant magic.",
        ),
        TourBullet(
          icon: "🔢",
          title: "Quick Numbers Mode",
          subtitle: "No export? Type present & total classes directly in seconds.",
        ),
        TourBullet(
          icon: "⚡",
          title: "100% Offline & Private",
          subtitle: "All math runs on-device without login or portal credentials.",
        ),
      ],
    ),
    TourSlideData(
      location: "📍 Home Tab",
      tag: "RADAR vs TARGET %",
      title: "Know Exactly When to Bunk",
      headlineEmoji: "🔮",
      gradient: [Color(0xFF0F2027), Color(0xFF203A43), Color(0xFF2C5364)],
      accentColor: Color(0xFF00E676),
      icon: Icons.shield_rounded,
      chipText: "Smart Safe Bunks Indicator",
      bullets: [
        TourBullet(
          icon: "🛡️",
          title: "Safe Bunks",
          subtitle: "Exact classes you can skip while staying above 75% (or your target %).",
        ),
        TourBullet(
          icon: "🏃",
          title: "Must Attend",
          subtitle: "Consecutive recovery streak required if you drop below target.",
        ),
        TourBullet(
          icon: "🎯",
          title: "Custom Target %",
          subtitle: "Drag the slider to set 75%, 80%, or your college's exact requirement.",
        ),
      ],
    ),
    TourSlideData(
      location: "📍 Home Tab (Below Input)",
      tag: "FEST SPECIAL",
      title: "Fest & Event Attendance",
      headlineEmoji: "🎪",
      gradient: [Color(0xFF3E1B5E), Color(0xFF8E24AA)],
      accentColor: Color(0xFFFFD54F),
      icon: Icons.festival_rounded,
      chipText: "Direct Aggregate Inclusion",
      bullets: [
        TourBullet(
          icon: "🎪",
          title: "Techpravah & College Fests",
          subtitle: "Located right below the input card on Home — tap Add Event.",
        ),
        TourBullet(
          icon: "📊",
          title: "Auto Aggregate Inclusion",
          subtitle: "Fest hours merge into your total % without messing up subject stats.",
        ),
        TourBullet(
          icon: "✨",
          title: "Zero Headaches",
          subtitle: "No more guessing how fest attendance impacts your semester grade.",
        ),
      ],
    ),
    TourSlideData(
      location: "📍 Schedule Tab",
      tag: "CLASSROOM RESCUE",
      title: "Class Alerts & Auto Silence",
      headlineEmoji: "🔕",
      gradient: [Color(0xFF200122), Color(0xFF6f0000)],
      accentColor: Color(0xFFFF8A80),
      icon: Icons.notifications_active_rounded,
      chipText: "Weekly Timetable Engine",
      bullets: [
        TourBullet(
          icon: "⏰",
          title: "Timely Class Notifications",
          subtitle: "Pings right when lecture begins with quick Attend & Bunk action buttons.",
        ),
        TourBullet(
          icon: "🤫",
          title: "Auto Class Mode",
          subtitle: "Mutes media volume & vibrates phone during class so you never get caught.",
        ),
        TourBullet(
          icon: "🛡️",
          title: "100% Reliable Background Alarms",
          subtitle: "Never fails to alert, even if app is closed or device restarts.",
        ),
      ],
    ),
    TourSlideData(
      location: "📍 Planner Tab ➔ Sem Plan",
      tag: "FULL SEMESTER STRATEGY",
      title: "Plan Your Entire Semester",
      headlineEmoji: "🏖️",
      gradient: [Color(0xFF134E5E), Color(0xFF71B280)],
      accentColor: Color(0xFF69F0AE),
      icon: Icons.flight_takeoff_rounded,
      chipText: "Attend, Bunk, Trip & Ace Exams",
      bullets: [
        TourBullet(
          icon: "✈️",
          title: "Plan Bunks & College Trips",
          subtitle: "Mark trip dates in calendar; Sem Plan automatically reserves your target buffer.",
        ),
        TourBullet(
          icon: "🦅",
          title: "Early Birds (Freedom Date)",
          subtitle: "Exact date you cross 75% (or your target %) — after that, zero classes needed!",
        ),
        TourBullet(
          icon: "🦉",
          title: "Late Owls & Exam Protection",
          subtitle: "Know the last day to start attending; automatically skips in-sem exams & holidays.",
        ),
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _markTourSeen();
  }

  Future<void> _markTourSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_debunk_tour', true);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextSlide() {
    HapticFeedback.selectionClick();
    if (_currentIndex < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeInOutCubic,
      );
    } else {
      _finishTour();
    }
  }

  void _prevSlide() {
    HapticFeedback.selectionClick();
    if (_currentIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  void _finishTour() {
    HapticFeedback.mediumImpact();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final slide = _slides[_currentIndex];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Center(
          child: Container(
            width: size.width > 480 ? 440 : size.width * 0.92,
            height: size.height > 800 ? 720 : size.height * 0.90,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              gradient: LinearGradient(
                colors: slide.gradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: slide.accentColor.withOpacity(0.3),
                  blurRadius: 30,
                  spreadRadius: 2,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Stack(
              children: [
                // Background artistic ambient circles
                Positioned(
                  top: -60,
                  right: -60,
                  child: Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: slide.accentColor.withOpacity(0.18),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -80,
                  left: -80,
                  child: Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.08),
                    ),
                  ),
                ),

                // Main Content
                Column(
                  children: [
                    const SizedBox(height: 14),

                    // Top Story-style Progress Bars
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: List.generate(_slides.length, (index) {
                          final isSeen = index <= _currentIndex;
                          final isCurrent = index == _currentIndex;
                          return Expanded(
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 2.5),
                              height: 4,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(2),
                                color: isSeen
                                    ? (isCurrent
                                        ? Colors.white
                                        : Colors.white.withOpacity(0.65))
                                    : Colors.white.withOpacity(0.2),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Top Bar (DeBunk Badge + Catchy Hook + Skip)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.25),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  "DeBunk",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 12,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: slide.accentColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              "Don't bunk this tour 👀",
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.85),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          TextButton(
                            onPressed: _finishTour,
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white.withOpacity(0.8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              "Skip",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Swipeable Stories PageView
                    Expanded(
                      child: PageView.builder(
                        controller: _pageController,
                        onPageChanged: (idx) {
                          setState(() => _currentIndex = idx);
                        },
                        itemCount: _slides.length,
                        itemBuilder: (ctx, index) {
                          final s = _slides[index];
                          return Padding(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Hero Icon + Location Badge & Tag Pill
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: s.accentColor.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(
                                          color: s.accentColor.withOpacity(0.5),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: Icon(
                                        s.icon,
                                        color: s.accentColor,
                                        size: 28,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          // Location & Tag Badges
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 3,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.white.withOpacity(0.2),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  border: Border.all(
                                                    color: Colors.white.withOpacity(0.3),
                                                    width: 0.8,
                                                  ),
                                                ),
                                                child: Text(
                                                  s.location,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ),
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 7,
                                                  vertical: 3,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: s.accentColor.withOpacity(0.22),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  s.tag,
                                                  style: TextStyle(
                                                    color: s.accentColor,
                                                    fontSize: 9.5,
                                                    fontWeight: FontWeight.w900,
                                                    letterSpacing: 0.6,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            s.chipText,
                                            style: TextStyle(
                                              color: Colors.white.withOpacity(0.75),
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 16),

                                // Headline
                                Text(
                                  "${s.title} ${s.headlineEmoji}",
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w900,
                                    height: 1.2,
                                    letterSpacing: -0.4,
                                  ),
                                ),

                                const SizedBox(height: 14),

                                // Glassmorphic Card with Concise Bullet Cards
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.22),
                                      borderRadius: BorderRadius.circular(22),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.12),
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceEvenly,
                                      children: s.bullets.map((b) {
                                        return Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withOpacity(0.06),
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            border: Border.all(
                                              color: Colors.white.withOpacity(0.08),
                                            ),
                                          ),
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                b.icon,
                                                style: const TextStyle(
                                                  fontSize: 18,
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      b.title,
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        fontSize: 13,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      b.subtitle,
                                                      style: TextStyle(
                                                        color: Colors.white
                                                            .withOpacity(0.82),
                                                        fontSize: 11.5,
                                                        height: 1.25,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),

                    // Bottom Navigation Buttons
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      child: Row(
                        children: [
                          if (_currentIndex > 0)
                            IconButton.filledTonal(
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.white.withOpacity(0.16),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.all(14),
                              ),
                              icon: const Icon(Icons.arrow_back_rounded, size: 20),
                              onPressed: _prevSlide,
                            )
                          else
                            const SizedBox(width: 48),

                          const SizedBox(width: 12),

                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: slide.accentColor,
                                foregroundColor: Colors.black87,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                elevation: 0,
                              ),
                              onPressed: _nextSlide,
                              child: Text(
                                _currentIndex == _slides.length - 1
                                    ? "Let's DeBunk! 🚀"
                                    : "Next Feature ➔",
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TourBullet {
  final String icon;
  final String title;
  final String subtitle;

  const TourBullet({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
}

class TourSlideData {
  final String location;
  final String tag;
  final String title;
  final String headlineEmoji;
  final List<Color> gradient;
  final Color accentColor;
  final IconData icon;
  final List<TourBullet> bullets;
  final String chipText;

  const TourSlideData({
    required this.location,
    required this.tag,
    required this.title,
    required this.headlineEmoji,
    required this.gradient,
    required this.accentColor,
    required this.icon,
    required this.bullets,
    required this.chipText,
  });
}
