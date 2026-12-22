import 'package:flutter_test/flutter_test.dart';
import 'package:bunkmate/services/attendance_calculator.dart';
import 'package:bunkmate/providers/attendance_provider.dart';

void main() {
  test('Event attendance parser test on Techpravah 2026', () {
    const sample = '''Event\tDates\tPresent hours\tAbsent hours\tTotal hours
Techpravah 2026\t2026-10-12 - 2026-10-15\t3.00\t21.00\t24.00
Event hours are included in aggregate attendance but are not assigned to individual lectures, labs, or days.

Search:
#\tSubject Code\tSubject\tSubject Type\tFaculty Name\tDate\tStarting Time\tNumber of Hours\tMarked
1\t7CDS4-22\tSocial Media Analytics Lab\tLab\tPankaj Dadheech\t2026-10-23 (Friday)\t1:00 PM\t2\tA
2\t7CDS4-01\tData Visualization and Exploration With R\tLecture\tAnamika Soni\t2026-10-23 (Friday)\t11:15 AM\t1\tA
3\tProject\tProject/Spoken-Latex\tLab\tSumit Kumar\t2026-10-23 (Friday)\t8:15 AM\t2\tA
4\t7CDS4-40\tSeminar\tLab\tShivank Lavania\t2026-10-17 (Saturday)\t2:00 PM\t1\tA''';

    final output = performCalculation(
      ComputeInput(rawData: sample, targetPercentage: 75),
    );

    expect(output.result.dataParsedSuccessfully, isTrue);
    expect(
      output.result.subjectStats.containsKey('Techpravah 2026 (Event)'),
      isTrue,
    );

    final eventStat = output.result.subjectStats['Techpravah 2026 (Event)']!;
    expect(eventStat.conducted, 24.0);
    expect(eventStat.attended, 3.0);
    expect(eventStat.absent, 21.0);

    expect(output.result.totalConducted, 30.0);
    expect(output.result.totalAttended, 3.0);
    expect(output.result.totalAbsent, 27.0);
    expect(output.result.currentPercentage, 10.0);
  });

  test('EventAttendance model test', () {
    final event = EventAttendance(
      id: '1',
      name: 'Techpravah',
      attendedHours: 3.0,
      totalHours: 24.0,
    );

    expect(event.absentHours, 21.0);
    final json = event.toJson();
    final restored = EventAttendance.fromJson(json);

    expect(restored.name, 'Techpravah');
    expect(restored.attendedHours, 3.0);
    expect(restored.totalHours, 24.0);
    expect(restored.absentHours, 21.0);
  });

  test('Quick Calculator direct numbers format test', () {
    const directData = 'DIRECT_ENTRY:present=45,absent=15,total=60';

    final output = performCalculation(
      ComputeInput(rawData: directData, targetPercentage: 75),
    );

    expect(output.result.dataParsedSuccessfully, isTrue);
    expect(output.result.totalAttended, 45.0);
    expect(output.result.totalConducted, 60.0);
    expect(output.result.totalAbsent, 15.0);
    expect(output.result.currentPercentage, 75.0);
    expect(output.result.maxDroppableHours, 0);
    expect(output.result.requiredToAttend, 0);

    // Test with 65% target (should have buffer skips!)
    final output65 = performCalculation(
      ComputeInput(rawData: directData, targetPercentage: 65),
    );
    expect(output65.result.maxDroppableHours, 9);
    expect(output65.result.requiredToAttend, 0);

    // Test with 80% target (should need classes to attend!)
    final output80 = performCalculation(
      ComputeInput(rawData: directData, targetPercentage: 80),
    );
    expect(output80.result.maxDroppableHours, 0);
    expect(output80.result.requiredToAttend, 15);
  });
}
