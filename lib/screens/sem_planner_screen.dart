import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:bunkmate/providers/attendance_provider.dart';
import 'package:bunkmate/planner/sem_planner_engine.dart';
import 'package:bunkmate/services/hive_service.dart';
import 'package:intl/intl.dart';
import 'package:bunkmate/screens/global_calendar_screen.dart';
import 'package:bunkmate/screens/schedule_page.dart';

class SemPlannerScreen extends StatefulWidget {
  const SemPlannerScreen({super.key});

  @override
  State<SemPlannerScreen> createState() => _SemPlannerScreenState();
}

class _SemPlannerScreenState extends State<SemPlannerScreen> {
  SemPlannerResult? _planResult;
  bool _isLoading = true;
  String? _error;
  DateTime? _selectedTargetDate;

  @override
  void initState() {
    super.initState();
    _calculatePlan();
  }

  void _calculatePlan() {
    final provider = Provider.of<AttendanceProvider>(context, listen: false);
    
    try {
      final schedule = HiveService.getSchedule();
      final result = SemPlannerEngine.calculate(
        currentStats: provider.result,
        semesterStartDate: provider.semesterStartDate,
        semesterEndDate: _selectedTargetDate ?? provider.semesterEndDate,
        institutionalHolidays: provider.institutionalHolidays,
        personalLeaves: provider.personalLeaves,
        inSemExams: provider.inSemExams,
        schedule: schedule,
        targetPercentage: provider.targetPercentage,
      );
      setState(() {
        _planResult = result;
        _error = null;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return "N/A";
    return DateFormat('MMM d, yyyy').format(date);
  }

  Widget _buildStrategyCard({
    required String title,
    required String icon,
    required Color color,
    required String mainValue,
    required String description,
    required ThemeData theme,
  }) {
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isDark ? color.withOpacity(0.1) : color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withOpacity(0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Text(icon, style: const TextStyle(fontSize: 32)),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: color)),
                const SizedBox(height: 8),
                Text(mainValue, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Text(description, style: theme.textTheme.bodyMedium?.copyWith(color: theme.hintColor)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStrategyView(SemPlannerStrategy strategy, ThemeData theme, String title, int targetPercent, bool isCustomDate) {
    if (strategy.isAlreadySafe) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.green.withOpacity(0.1),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.green.withOpacity(0.3)),
        ),
        child: const Column(
          children: [
            Icon(Icons.verified_rounded, color: Colors.green, size: 48),
            SizedBox(height: 12),
            Text(
              "You're Already Safe!",
              style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 20),
            ),
            SizedBox(height: 8),
            Text(
              "You can bunk every remaining class in this period and still hit your target.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.green),
            ),
          ],
        ),
      );
    }

    if (!strategy.isPossible) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.1),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.red.withOpacity(0.3)),
        ),
        child: const Column(
          children: [
            Icon(Icons.error_outline_rounded, color: Colors.red, size: 48),
            SizedBox(height: 12),
            Text(
              "Target Impossible",
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 20),
            ),
            SizedBox(height: 8),
            Text(
              "Even if you attend every remaining class, you cannot reach your target.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.red),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStrategyCard(
          theme: theme,
          title: "Early Birds",
          icon: "🐦",
          color: Colors.blueAccent,
          mainValue: _formatDate(strategy.freedomDate),
          description: "Attend everything until this date. Then bunk the rest of the ${isCustomDate ? 'period' : 'semester'}.\nGuarantees you hit your $targetPercent% target.",
        ),
        _buildStrategyCard(
          theme: theme,
          title: "Late Owls",
          icon: "🦉",
          color: Colors.deepPurpleAccent,
          mainValue: _formatDate(strategy.startCaringDate),
          description: "Bunk everything until this date. Then attend consecutively.\nGuarantees you hit your $targetPercent% target.",
        ),
        _buildStrategyCard(
          theme: theme,
          title: "Balanced",
          icon: "⚖️",
          color: Colors.orangeAccent,
          mainValue: "${strategy.requiredHoursPerWeek.toStringAsFixed(1)} hrs / wk",
          description: "Spread your required ${strategy.requiredFutureAttended} hours evenly across remaining working weeks in this period.\nGuarantees you hit your $targetPercent% target.",
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Complete Sem Planner", style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.blueAccent.withOpacity(0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.calendar_month_rounded,
                            size: 52,
                            color: Colors.blueAccent,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          "Setup Required",
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _error!.replaceAll("Exception: ", ""),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.hintColor,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 28),
                        ..._buildActionButtons(context, theme),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    if (Provider.of<AttendanceProvider>(context).inSemExams.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 50,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          children: [
                            _buildTargetPill(
                              context,
                              label: "🏁 Semester End",
                              isSelected: _selectedTargetDate == null,
                              onTap: () {
                                setState(() {
                                  _selectedTargetDate = null;
                                  _isLoading = true;
                                });
                                _calculatePlan();
                              },
                            ),
                            ...(() {
                              final exams = Provider.of<AttendanceProvider>(context).inSemExams.toList()..sort();
                              return exams.map((date) {
                                return _buildTargetPill(
                                  context,
                                  label: "🎯 ${DateFormat('MMM d').format(date)}",
                                  isSelected: _selectedTargetDate == date,
                                  onTap: () {
                                    setState(() {
                                      _selectedTargetDate = date;
                                      _isLoading = true;
                                    });
                                    _calculatePlan();
                                  },
                                );
                              }).toList();
                            })(),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Aggregate Plan",
                              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                            ),
                      const SizedBox(height: 8),
                      Text(
                        "Based on your overall target attendance.",
                        style: TextStyle(color: theme.hintColor),
                      ),
                      const SizedBox(height: 24),
                      _buildStrategyView(_planResult!.aggregateStrategy, theme, "Overall", Provider.of<AttendanceProvider>(context, listen: false).targetPercentage, _selectedTargetDate != null),
                      
                      if (_planResult!.subjectStrategies.isNotEmpty) ...[
                        const SizedBox(height: 40),
                        const Divider(),
                        const SizedBox(height: 24),
                        Text(
                          "Subject-Wise Plan",
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "Specific timelines for each subject.",
                          style: TextStyle(color: theme.hintColor),
                        ),
                        const SizedBox(height: 24),
                        ..._planResult!.subjectStrategies.entries.map((entry) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16.0),
                            child: Theme(
                              data: theme.copyWith(dividerColor: Colors.transparent),
                              child: ExpansionTile(
                                collapsedBackgroundColor: theme.colorScheme.surfaceVariant.withOpacity(0.3),
                                backgroundColor: theme.colorScheme.surfaceVariant.withOpacity(0.1),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                title: Text(
                                  entry.key,
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                childrenPadding: const EdgeInsets.all(16),
                                children: [
                                  _buildStrategyView(entry.value, theme, entry.key, Provider.of<AttendanceProvider>(context, listen: false).targetPercentage, _selectedTargetDate != null),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ]
                    ],
                  ),
                ),
              ), // Closes Expanded
            ],
          ),
    );
  }

  Widget _buildTargetPill(BuildContext context, {required String label, required bool isSelected, required VoidCallback onTap}) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: Material(
        color: isSelected ? Colors.deepPurpleAccent : theme.colorScheme.surfaceVariant.withOpacity(0.3),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected ? Colors.deepPurpleAccent : theme.dividerColor.withOpacity(0.1),
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : theme.textTheme.bodyMedium?.color,
              ),
            ),
          ),
        ),
      ),
    );
   }
  List<Widget> _buildActionButtons(BuildContext context, ThemeData theme) {
    final provider = Provider.of<AttendanceProvider>(context, listen: false);
    final schedule = HiveService.getSchedule();
    final bool isDatesEmpty = provider.semesterEndDate == null;
    final bool isScheduleEmpty = schedule.isEmpty;

    // Show button for whichever is empty, or if semester has ended
    final bool showCalendarButton = isDatesEmpty || (_error != null && _error!.contains("ended"));
    final bool showScheduleButton = isScheduleEmpty;

    final List<Widget> buttons = [];

    if (showCalendarButton) {
      buttons.add(
        SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.blueAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: const Icon(Icons.edit_calendar_rounded, size: 20),
            label: const Text(
              "Set Semester Dates",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            onPressed: () async {
              HapticFeedback.lightImpact();
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const GlobalCalendarScreen()),
              );
              if (mounted) {
                setState(() {
                  _isLoading = true;
                  _error = null;
                });
                _calculatePlan();
              }
            },
          ),
        ),
      );
    }

    if (showCalendarButton && showScheduleButton) {
      buttons.add(const SizedBox(height: 12));
    }

    if (showScheduleButton) {
      buttons.add(
        SizedBox(
          width: double.infinity,
          height: 50,
          child: isDatesEmpty
              ? OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.blueAccent, width: 1.5),
                    foregroundColor: Colors.blueAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.schedule_rounded, size: 20),
                  label: const Text(
                    "Set Weekly Timetable",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  onPressed: () async {
                    HapticFeedback.lightImpact();
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SchedulePage()),
                    );
                    if (mounted) {
                      setState(() {
                        _isLoading = true;
                        _error = null;
                      });
                      _calculatePlan();
                    }
                  },
                )
              : FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.schedule_rounded, size: 20),
                  label: const Text(
                    "Set Weekly Timetable",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  onPressed: () async {
                    HapticFeedback.lightImpact();
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SchedulePage()),
                    );
                    if (mounted) {
                      setState(() {
                        _isLoading = true;
                        _error = null;
                      });
                      _calculatePlan();
                    }
                  },
                ),
        ),
      );
    }

    return buttons;
  }
}