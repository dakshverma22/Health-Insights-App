import 'package:flutter_test/flutter_test.dart';
import 'package:health/health.dart';
import 'package:health_insights_app/services/step_aggregation.dart';

void main() {
  test('aggregates NumericHealthValue step records by local calendar day', () {
    final now = DateTime(2026, 6, 21, 22, 49);
    final records = [
      _stepPoint(id: 'morning', value: 6900, date: DateTime(2026, 6, 21, 8)),
      _stepPoint(id: 'evening', value: 8500, date: DateTime(2026, 6, 21, 22)),
      _stepPoint(
        id: 'previous-day',
        value: 7000,
        date: DateTime(2026, 6, 20, 22),
      ),
    ];

    final summaries = aggregateDailySteps(records, now: now);

    expect(summaries, hasLength(7));
    expect(summaries[5].date, DateTime(2026, 6, 20));
    expect(summaries[5].steps, 7000);
    expect(summaries[6].date, DateTime(2026, 6, 21));
    expect(summaries[6].steps, 15400);
  });
}

HealthDataPoint _stepPoint({
  required String id,
  required num value,
  required DateTime date,
}) {
  return HealthDataPoint(
    uuid: id,
    value: NumericHealthValue(numericValue: value),
    type: HealthDataType.STEPS,
    unit: HealthDataUnit.COUNT,
    dateFrom: date,
    dateTo: date.add(const Duration(minutes: 1)),
    sourcePlatform: HealthPlatformType.googleHealthConnect,
    sourceDeviceId: 'test-device',
    sourceId: 'toolbox',
    sourceName: 'Health Connect Toolbox',
  );
}
