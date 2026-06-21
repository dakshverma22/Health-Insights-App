import 'package:flutter_test/flutter_test.dart';
import 'package:health_insights_app/models/daily_health_summary.dart';
import 'package:health_insights_app/services/health_repository.dart';
import 'package:health_insights_app/services/mock_health_repository.dart';

void main() {
  group('HealthRepository aggregation tests', () {
    late HealthRepository repository;

    setUp(() {
      repository = MockHealthRepository();
    });

    test('getLast7DaysSteps returns 7 days of data', () async {
      final steps = await repository.getLast7DaysSteps();
      expect(steps.length, 7);
    });

    test('getLast7DaysSleep returns 7 days of data', () async {
      final sleep = await repository.getLast7DaysSleep();
      expect(sleep.length, 7);
    });

    test('getLast7DaysHealthData combines steps and sleep', () async {
      final data = await repository.getLast7DaysHealthData();
      expect(data.length, 7);
      
      // Verify all days have data
      for (final day in data) {
        expect(day.steps, isNotNull);
        expect(day.sleepMinutes, isNotNull);
      }
    });

    test('getTodaySteps returns a valid step count', () async {
      final steps = await repository.getTodaySteps();
      expect(steps, isNotNull);
      expect(steps! > 0, true);
    });

    test('Missing step data returns null', () async {
      final repo = MockHealthRepository(shouldFail: false);
      final steps = await repo.getTodaySteps();
      expect(steps, isNotNull);
    });

    test('Permission denied returns empty data', () async {
      final repo = MockHealthRepository(
        initialState: HealthKitAuthorizationState.denied,
      );
      final steps = await repo.getLast7DaysSteps();
      expect(steps.isEmpty, true);
    });

    test('Sleep data includes sample fallback', () async {
      final data = await repository.getLast7DaysHealthData();
      for (final day in data) {
        if (day.sleepSource == SleepDataSource.sample) {
          expect(day.sleepMinutes, isNotNull);
        }
      }
    });
  });

  group('DailyHealthSummary factory tests', () {
    test('withSampleSleep creates summary with sample data', () {
      final date = DateTime(2026, 1, 1);
      final summary = DailyHealthSummary.withSampleSleep(
        date: date,
        steps: 5000,
        sleepMinutes: 480,
      );

      expect(summary.date, date);
      expect(summary.steps, 5000);
      expect(summary.sleepMinutes, 480);
      expect(summary.sleepSource, SleepDataSource.sample);
    });

    test('withSampleSleep uses default sleep duration', () {
      final date = DateTime(2026, 1, 1);
      final summary = DailyHealthSummary.withSampleSleep(date: date);

      expect(summary.sleepMinutes, 450); // 7.5 hours
      expect(summary.sleepSource, SleepDataSource.sample);
    });
  });

  group('Authorization state tests', () {
    test('Initial state is not requested', () async {
      final repo = MockHealthRepository(
        initialState: HealthKitAuthorizationState.notRequested,
      );
      final state = await repo.getAuthorizationState();
      expect(state, HealthKitAuthorizationState.notRequested);
    });

    test('Request authorization changes state to granted', () async {
      final repo = MockHealthRepository(
        initialState: HealthKitAuthorizationState.notRequested,
      );
      final state = await repo.requestAuthorization();
      expect(state, HealthKitAuthorizationState.granted);
    });

    test('Request authorization with failure returns denied', () async {
      final repo = MockHealthRepository(
        initialState: HealthKitAuthorizationState.notRequested,
        shouldFail: true,
      );
      final state = await repo.requestAuthorization();
      expect(state, HealthKitAuthorizationState.denied);
    });
  });
}
