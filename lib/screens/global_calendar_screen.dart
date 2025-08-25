import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:bunkmate/providers/attendance_provider.dart';

enum CalendarMode {
  bounds,
  holidays,
  leaves,
  exams,
}

class GlobalCalendarScreen extends StatefulWidget {
  const GlobalCalendarScreen({super.key});

  @override
  State<GlobalCalendarScreen> createState() => _GlobalCalendarScreenState();
}

class _GlobalCalendarScreenState extends State<GlobalCalendarScreen> {
  CalendarMode _mode = CalendarMode.bounds;
  DateTime _focusedDay = DateTime.now();
  
  // Local state for bounds before saving
  DateTime? _rangeStart;
  DateTime? _rangeEnd;

  @override
  void initState() {
    super.initState();
    final provider = context.read<AttendanceProvider>();
    _rangeStart = provider.semesterStartDate;
    _rangeEnd = provider.semesterEndDate;
    if (_rangeStart != null) {
      _focusedDay = _rangeStart!;
    }
  }

  void _onDaySelected(DateTime selectedDay, DateTime focusedDay, AttendanceProvider provider) {
    setState(() {
      _focusedDay = focusedDay;
    });

    final normalizedDay = DateTime(selectedDay.year, selectedDay.month, selectedDay.day);

    if (_mode == CalendarMode.bounds) {
      if (_rangeStart == null) {
        _rangeStart = normalizedDay;
        _rangeEnd = null;
      } else if (_rangeEnd == null && normalizedDay.isAfter(_rangeStart!)) {
        _rangeEnd = normalizedDay;
      } else {
        // Reset
        _rangeStart = normalizedDay;
        _rangeEnd = null;
      }
      provider.setSemesterBounds(_rangeStart, _rangeEnd);
    } else if (_mode == CalendarMode.holidays) {
      provider.toggleInstitutionalHoliday(normalizedDay);
    } else if (_mode == CalendarMode.leaves) {
      provider.togglePersonalLeave(normalizedDay);
    } else if (_mode == CalendarMode.exams) {
      provider.toggleInSemExam(normalizedDay);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<AttendanceProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sem Calendar', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 5),
            SizedBox(
              height: 50,
              child: ListView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _buildModePill(context, label: "Semester", icon: Icons.date_range, mode: CalendarMode.bounds, activeColor: Colors.blue),
                  _buildModePill(context, label: "Holidays", icon: Icons.celebration, mode: CalendarMode.holidays, activeColor: Colors.orange),
                  _buildModePill(context, label: "Vacation", icon: Icons.flight_takeoff, mode: CalendarMode.leaves, activeColor: Colors.teal),
                  _buildModePill(context, label: "Exams", icon: Icons.school_rounded, mode: CalendarMode.exams, activeColor: Colors.deepPurpleAccent),
                ],
              ),
            ),
            const SizedBox(height: 8),
            
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                _mode == CalendarMode.bounds
                    ? 'Select your semester start and end dates.'
                    : _mode == CalendarMode.holidays
                        ? 'Tap days to mark institutional holidays.'
                        : _mode == CalendarMode.exams
                            ? 'Tap days to mark in-sem exams.'
                            : 'Tap days to plan your personal leaves.',
                style: theme.textTheme.bodySmall?.copyWith(color: theme.hintColor),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 16),

            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16.0),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: theme.dividerColor.withOpacity(0.1)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: TableCalendar(
                        firstDay: DateTime.now().subtract(const Duration(days: 365)),
                        lastDay: DateTime.now().add(const Duration(days: 365 * 2)),
                        focusedDay: _focusedDay,
                        calendarFormat: CalendarFormat.month,
                        availableCalendarFormats: const {CalendarFormat.month: 'Month'},
                        headerStyle: HeaderStyle(
                          titleCentered: true,
                          formatButtonVisible: false,
                          titleTextStyle: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.bold),
                        ),
                        calendarStyle: CalendarStyle(
                          rangeHighlightColor: Colors.blue.withOpacity(0.2),
                          withinRangeTextStyle: TextStyle(color: theme.textTheme.bodyMedium?.color),
                          selectedDecoration: BoxDecoration(
                            color: _mode == CalendarMode.holidays ? Colors.orange 
                                 : _mode == CalendarMode.leaves ? Colors.teal 
                                 : _mode == CalendarMode.exams ? Colors.deepPurpleAccent 
                                 : Colors.blue,
                            shape: BoxShape.circle,
                          ),
                          todayDecoration: BoxDecoration(
                            color: theme.colorScheme.primary.withOpacity(0.3),
                            shape: BoxShape.circle,
                          ),
                        ),
                        
                        rangeStartDay: _mode == CalendarMode.bounds ? _rangeStart : null,
                        rangeEndDay: _mode == CalendarMode.bounds ? _rangeEnd : null,
                        
                        selectedDayPredicate: (day) {
                          final dateOnly = DateTime(day.year, day.month, day.day);
                          if (_mode == CalendarMode.holidays) {
                            return provider.institutionalHolidays.contains(dateOnly);
                          } else if (_mode == CalendarMode.leaves) {
                            return provider.personalLeaves.contains(dateOnly);
                          } else if (_mode == CalendarMode.exams) {
                            return provider.inSemExams.contains(dateOnly);
                          }
                          return false;
                        },
                        
                        onDaySelected: (selectedDay, focusedDay) => _onDaySelected(selectedDay, focusedDay, provider),
                        
                        calendarBuilders: CalendarBuilders(
                          defaultBuilder: (context, day, focusedDay) {
                            final dateOnly = DateTime(day.year, day.month, day.day);
                            if (_mode != CalendarMode.holidays && provider.institutionalHolidays.contains(dateOnly)) {
                              return _buildMarker(day, Colors.orange);
                            }
                            if (_mode != CalendarMode.leaves && provider.personalLeaves.contains(dateOnly)) {
                              return _buildMarker(day, Colors.teal);
                            }
                            if (_mode != CalendarMode.exams && provider.inSemExams.contains(dateOnly)) {
                              return _buildMarker(day, Colors.deepPurpleAccent);
                            }
                            return null;
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    if (provider.globalCalendarImpact != null && _mode == CalendarMode.leaves)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: _buildImpactCard(context, provider.globalCalendarImpact!),
                      ),
                    const SizedBox(height: 32),
                    _buildSummaryLists(context, provider),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMarker(DateTime day, Color color) {
    return Container(
      margin: const EdgeInsets.all(6.0),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 1.5),
      ),
      child: Text(
        '${day.day}',
        style: TextStyle(color: color, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildImpactCard(BuildContext context, Map<String, dynamic> impact) {
    final theme = Theme.of(context);
    final missedClasses = impact['missedClasses'] as int;
    final missedHours = impact['missedHours'] as int;
    final newPercentage = impact['newPercentage'] as double;
    final isSafe = impact['isSafe'] as bool;
    final color = isSafe ? Colors.green : Colors.red;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(isSafe ? Icons.check_circle : Icons.warning, color: color),
              const SizedBox(width: 8),
              Text(
                isSafe ? 'Vacation Approved' : 'Attendance Warning',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: color),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Missing $missedClasses classes ($missedHours hrs)',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          Text(
            'New Attendance: ${newPercentage.toStringAsFixed(2)}%',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryLists(BuildContext context, AttendanceProvider provider) {
    final theme = Theme.of(context);
    final String boundsText = (provider.semesterStartDate != null && provider.semesterEndDate != null)
        ? "${_formatDate(provider.semesterStartDate!)}  to  ${_formatDate(provider.semesterEndDate!)}"
        : "Not Set";

    final holidays = provider.institutionalHolidays.toList()..sort();
    final leaves = provider.personalLeaves.toList()..sort();
    final exams = provider.inSemExams.toList()..sort();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPartition(theme, Icons.date_range, 'Semester Bounds', boundsText),
          const SizedBox(height: 16),
          _buildPartitionList(theme, Icons.celebration, 'Institutional Holidays', holidays, Colors.orange),
          const SizedBox(height: 16),
          _buildPartitionList(theme, Icons.flight_takeoff, 'Personal Leaves', leaves, Colors.teal),
          const SizedBox(height: 16),
          _buildPartitionList(theme, Icons.school_rounded, 'In-Sem Exams', exams, Colors.deepPurpleAccent),
        ],
      ),
    );
  }

  Widget _buildPartition(ThemeData theme, IconData icon, String title, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(value, style: TextStyle(color: theme.hintColor)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPartitionList(ThemeData theme, IconData icon, String title, List<DateTime> dates, Color iconColor) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor),
              const SizedBox(width: 12),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 12),
          if (dates.isEmpty)
            Text("None", style: TextStyle(color: theme.hintColor))
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: dates.map((d) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _formatDate(d),
                  style: TextStyle(color: iconColor, fontSize: 12, fontWeight: FontWeight.bold),
                ),
              )).toList(),
            ),
        ],
      ),
    );
  }

  String _formatDate(DateTime d) {
    final months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
    return "${d.day} ${months[d.month - 1]} ${d.year}";
  }

  Widget _buildModePill(BuildContext context, {required String label, required IconData icon, required CalendarMode mode, required Color activeColor}) {
    final theme = Theme.of(context);
    final isSelected = _mode == mode;
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: Material(
        color: isSelected ? activeColor : theme.colorScheme.surfaceVariant.withOpacity(0.3),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() { _mode = mode; });
          },
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: isSelected ? activeColor : theme.dividerColor.withOpacity(0.1)),
            ),
            child: Row(
              children: [
                Icon(icon, size: 18, color: isSelected ? Colors.white : theme.iconTheme.color),
                const SizedBox(width: 8),
                Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: isSelected ? Colors.white : theme.textTheme.bodyMedium?.color)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
