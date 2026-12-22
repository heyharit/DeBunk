import 'package:flutter_test/flutter_test.dart';
import 'package:bunkmate/planner/sem_planner_engine.dart';
import 'package:bunkmate/providers/attendance_provider.dart';
import 'package:bunkmate/models/schedule_entry.dart';

void main() {
  test('SemPlannerEngine throws proper exceptions when data is missing', () {
    final stats = CalculationResult.empty();

    // 1. Both empty
    expect(
      () => SemPlannerEngine.calculate(
        currentStats: stats,
        semesterStartDate: null,
        semesterEndDate: null,
        institutionalHolidays: {},
        personalLeaves: {},
        inSemExams: {},
        schedule: [],
        targetPercentage: 75,
      ),
      throwsA(isA<Exception>().having(
        (e) => e.toString(),
        'message',
        contains('No data found in Sem Calendar or Schedule'),
      )),
    );

    // 2. Only dates empty
    final entry = ScheduleEntry()
      ..subjectName = 'Math'
      ..dayOfWeek = 1
      ..startTime = '09:00'
      ..durationHours = 1;

    expect(
      () => SemPlannerEngine.calculate(
        currentStats: stats,
        semesterStartDate: null,
        semesterEndDate: null,
        institutionalHolidays: {},
        personalLeaves: {},
        inSemExams: {},
        schedule: [entry],
        targetPercentage: 75,
      ),
      throwsA(isA<Exception>().having(
        (e) => e.toString(),
        'message',
        contains('Semester dates not found'),
      )),
    );

    // 3. Only schedule empty
    expect(
      () => SemPlannerEngine.calculate(
        currentStats: stats,
        semesterStartDate: DateTime.now(),
        semesterEndDate: DateTime.now().add(const Duration(days: 60)),
        institutionalHolidays: {},
        personalLeaves: {},
        inSemExams: {},
        schedule: [],
        targetPercentage: 75,
      ),
      throwsA(isA<Exception>().having(
        (e) => e.toString(),
        'message',
        contains('Weekly timetable is empty'),
      )),
    );
  });
}
