import 'package:bunkmate/models/schedule_entry.dart';
import 'package:bunkmate/providers/attendance_provider.dart';

class SemPlannerStrategy {
  final bool isPossible;
  final bool isAlreadySafe;
  final int futureConducted;
  final int requiredFutureAttended;

  final DateTime? freedomDate; // Early Birds
  final DateTime? startCaringDate; // Late Owls
  final double requiredHoursPerWeek; // Balanced

  SemPlannerStrategy({
    required this.isPossible,
    required this.isAlreadySafe,
    required this.futureConducted,
    required this.requiredFutureAttended,
    this.freedomDate,
    this.startCaringDate,
    required this.requiredHoursPerWeek,
  });
}

class SemPlannerResult {
  final SemPlannerStrategy aggregateStrategy;
  final Map<String, SemPlannerStrategy> subjectStrategies;

  SemPlannerResult({
    required this.aggregateStrategy,
    required this.subjectStrategies,
  });
}

class SemPlannerEngine {
  static SemPlannerResult calculate({
    required CalculationResult currentStats,
    required DateTime? semesterStartDate,
    required DateTime? semesterEndDate,
    required Set<DateTime> institutionalHolidays,
    required Set<DateTime> personalLeaves,
    required Set<DateTime> inSemExams,
    required List<ScheduleEntry> schedule,
    required int targetPercentage,
  }) {
    if (semesterEndDate == null && schedule.isEmpty) {
      throw Exception("No data found in Sem Calendar or Schedule. Please set your semester dates and weekly timetable first.");
    }
    if (semesterEndDate == null) {
      throw Exception("Semester dates not found. Please set your semester start and end dates first.");
    }
    if (schedule.isEmpty) {
      throw Exception("Weekly timetable is empty. Please set your class schedule first.");
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final end = DateTime(semesterEndDate.year, semesterEndDate.month, semesterEndDate.day);

    if (end.isBefore(today)) {
      throw Exception("Semester has already ended.");
    }

    // Prepare future timeline
    List<DateTime> futureDates = [];
    for (var d = today; d.isBefore(end.add(const Duration(days: 1))); d = d.add(const Duration(days: 1))) {
      if (institutionalHolidays.contains(d) || personalLeaves.contains(d) || inSemExams.contains(d)) {
        continue;
      }
      futureDates.add(d);
    }

    // Helper to calculate strategy for a specific subject or aggregate
    SemPlannerStrategy calcStrategy(double currentAttended, double currentConducted, String? subjectName) {
      int futureConducted = 0;
      List<int> dailyHours = []; // hours conducted per valid future date

      for (var d in futureDates) {
        int hoursToday = 0;
        final classesToday = schedule.where((e) => e.dayOfWeek == d.weekday);
        for (var c in classesToday) {
          if (subjectName == null || c.subjectName == subjectName) {
            hoursToday += c.durationHours;
          }
        }
        futureConducted += hoursToday;
        dailyHours.add(hoursToday);
      }

      final totalSemConducted = currentConducted + futureConducted;
      final targetAttended = (totalSemConducted * targetPercentage / 100).ceil();
      final requiredFutureAttended = targetAttended - currentAttended.toInt();

      if (requiredFutureAttended <= 0) {
        return SemPlannerStrategy(
          isPossible: true,
          isAlreadySafe: true,
          futureConducted: futureConducted,
          requiredFutureAttended: 0,
          requiredHoursPerWeek: 0,
        );
      }

      if (requiredFutureAttended > futureConducted) {
        return SemPlannerStrategy(
          isPossible: false,
          isAlreadySafe: false,
          futureConducted: futureConducted,
          requiredFutureAttended: requiredFutureAttended,
          requiredHoursPerWeek: 0,
        );
      }

      // Early Birds: Iterate forward
      DateTime? freedomDate;
      int accumulatedEarly = 0;
      for (int i = 0; i < futureDates.length; i++) {
        accumulatedEarly += dailyHours[i];
        if (accumulatedEarly >= requiredFutureAttended) {
          freedomDate = futureDates[i];
          break;
        }
      }

      // Late Owls: Iterate backward
      DateTime? startCaringDate;
      int accumulatedLate = 0;
      for (int i = futureDates.length - 1; i >= 0; i--) {
        accumulatedLate += dailyHours[i];
        if (accumulatedLate >= requiredFutureAttended) {
          startCaringDate = futureDates[i].subtract(const Duration(days: 1));
          break;
        }
      }

      // Balanced
      // Calculate working weeks (total future working days / 5) - approximation
      final workingWeeksRemaining = futureDates.length / 5.0; 
      final double hoursPerWeek = workingWeeksRemaining > 0 ? (requiredFutureAttended / workingWeeksRemaining) : requiredFutureAttended.toDouble();

      return SemPlannerStrategy(
        isPossible: true,
        isAlreadySafe: false,
        futureConducted: futureConducted,
        requiredFutureAttended: requiredFutureAttended,
        freedomDate: freedomDate,
        startCaringDate: startCaringDate,
        requiredHoursPerWeek: hoursPerWeek,
      );
    }

    final aggregate = calcStrategy(currentStats.totalAttended, currentStats.totalConducted, null);

    final Map<String, SemPlannerStrategy> subjectStrats = {};
    if (currentStats.subjectStats.isNotEmpty && currentStats.subjectStats.length > 1) {
      currentStats.subjectStats.forEach((name, stats) {
        // Only calculate for subjects that are actually in the schedule, or we can just calculate for all parsed subjects
        subjectStrats[name] = calcStrategy(stats.attended, stats.conducted, name);
      });
    }

    return SemPlannerResult(
      aggregateStrategy: aggregate,
      subjectStrategies: subjectStrats,
    );
  }
}
