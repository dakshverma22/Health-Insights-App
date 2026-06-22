import 'package:flutter_test/flutter_test.dart';
import 'package:health_insights_app/models/daily_health_summary.dart';

// Shorthand to reduce repetition in test data construction.
DailyHealthSummary _day({
  required DateTime date,
  int? steps,
  int? sleepMinutes,
  SleepDataSource source = SleepDataSource.healthConnect,
}) => DailyHealthSummary(
  date: date,
  steps: steps,
  sleepMinutes: sleepMinutes,
  sleepSource: source,
);

void main() {
  group('Aggregation logic tests', () {
    group('Step aggregation', () {
      test('Calculate average steps from 7 days', () {
        final data = [
          _day(date: DateTime(2026, 1, 1), steps: 5000),
          _day(date: DateTime(2026, 1, 2), steps: 6000),
          _day(date: DateTime(2026, 1, 3), steps: 4000),
          _day(date: DateTime(2026, 1, 4), steps: 7000),
          _day(date: DateTime(2026, 1, 5), steps: 5500),
          _day(date: DateTime(2026, 1, 6), steps: 6500),
          _day(date: DateTime(2026, 1, 7), steps: 5000),
        ];

        final total = data.fold<int>(0, (sum, day) => sum + (day.steps ?? 0));
        final average = total ~/ data.length;

        expect(average, 5571); // (5000+6000+4000+7000+5500+6500+5000) / 7
      });

      test('Average steps ignores null values', () {
        final data = [
          _day(date: DateTime(2026, 1, 1), steps: 5000),
          _day(date: DateTime(2026, 1, 2)),
          _day(date: DateTime(2026, 1, 3), steps: 7000),
        ];

        final stepsData = data.where((day) => day.steps != null).toList();
        final total = stepsData.fold<int>(
          0,
          (sum, day) => sum + (day.steps ?? 0),
        );
        final average = stepsData.isEmpty ? 0 : total ~/ stepsData.length;

        expect(average, 6000); // (5000+7000) / 2
      });

      test('Most active day is identified correctly', () {
        final data = [
          _day(date: DateTime(2026, 1, 1), steps: 5000),
          _day(date: DateTime(2026, 1, 2), steps: 10000),
          _day(date: DateTime(2026, 1, 3), steps: 6000),
        ];

        final stepsData = data.where((day) => day.steps != null).toList();
        final mostActive = stepsData.reduce(
          (a, b) => (a.steps ?? 0) > (b.steps ?? 0) ? a : b,
        );

        expect(mostActive.steps, 10000);
        expect(mostActive.date, DateTime(2026, 1, 2));
      });

      test('All zero steps returns 0 average', () {
        final data = [
          _day(date: DateTime(2026, 1, 1), steps: 0),
          _day(date: DateTime(2026, 1, 2), steps: 0),
        ];

        final total = data.fold<int>(0, (sum, day) => sum + (day.steps ?? 0));
        final average = total ~/ data.length;

        expect(average, 0);
      });
    });

    group('Sleep aggregation', () {
      test('Calculate average sleep from 7 days', () {
        final data = [
          _day(date: DateTime(2026, 1, 1), sleepMinutes: 480),
          _day(date: DateTime(2026, 1, 2), sleepMinutes: 420),
          _day(date: DateTime(2026, 1, 3), sleepMinutes: 450),
          _day(date: DateTime(2026, 1, 4), sleepMinutes: 500),
          _day(date: DateTime(2026, 1, 5), sleepMinutes: 470),
          _day(date: DateTime(2026, 1, 6), sleepMinutes: 460),
          _day(date: DateTime(2026, 1, 7), sleepMinutes: 490),
        ];

        final total = data.fold<int>(
          0,
          (sum, day) => sum + (day.sleepMinutes ?? 0),
        );
        final average = total ~/ data.length;

        expect(average, 467); // (480+420+450+500+470+460+490) / 7
      });

      test('Sample sleep data is applied correctly', () {
        final summary = DailyHealthSummary.withSampleSleep(
          date: DateTime(2026, 1, 1),
          steps: 5000,
        );

        expect(summary.sleepSource, SleepDataSource.sample);
        expect(summary.sleepMinutes, 450);
      });

      test('Average sleep includes sample data', () {
        final data = [
          _day(date: DateTime(2026, 1, 1), sleepMinutes: 480),
          _day(
            date: DateTime(2026, 1, 2),
            sleepMinutes: 450,
            source: SleepDataSource.sample,
          ),
          _day(date: DateTime(2026, 1, 3), sleepMinutes: 420),
        ];

        final total = data.fold<int>(
          0,
          (sum, day) => sum + (day.sleepMinutes ?? 0),
        );
        final average = total ~/ data.length;

        expect(average, 450); // (480+450+420) / 3
      });
    });

    group('No data handling', () {
      test('Empty list returns 0 average', () {
        final data = <DailyHealthSummary>[];
        final average = data.isEmpty
            ? 0
            : data.fold<int>(0, (sum, day) => sum + (day.steps ?? 0)) ~/
                  data.length;

        expect(average, 0);
      });

      test('All null steps returns 0', () {
        final data = [
          _day(date: DateTime(2026, 1, 1)),
          _day(date: DateTime(2026, 1, 2)),
        ];

        final stepsData = data.where((day) => day.steps != null).toList();
        final average = stepsData.isEmpty
            ? 0
            : stepsData.fold<int>(0, (sum, day) => sum + (day.steps ?? 0)) ~/
                  stepsData.length;

        expect(average, 0);
      });

      test('Most active day with no step data', () {
        final data = [
          _day(date: DateTime(2026, 1, 1)),
          _day(date: DateTime(2026, 1, 2)),
        ];

        final stepsData = data.where((day) => day.steps != null).toList();
        expect(stepsData.isEmpty, true);
      });
    });
  });
}
