import 'package:flutter_test/flutter_test.dart';
import 'package:health_insights_app/models/daily_health_summary.dart';

void main() {
  group('Aggregation logic tests', () {
    group('Step aggregation', () {
      test('Calculate average steps from 7 days', () {
        final data = [
          DailyHealthSummary(date: DateTime(2026, 1, 1), steps: 5000, sleepMinutes: null, sleepSource: SleepDataSource.healthKit),
          DailyHealthSummary(date: DateTime(2026, 1, 2), steps: 6000, sleepMinutes: null, sleepSource: SleepDataSource.healthKit),
          DailyHealthSummary(date: DateTime(2026, 1, 3), steps: 4000, sleepMinutes: null, sleepSource: SleepDataSource.healthKit),
          DailyHealthSummary(date: DateTime(2026, 1, 4), steps: 7000, sleepMinutes: null, sleepSource: SleepDataSource.healthKit),
          DailyHealthSummary(date: DateTime(2026, 1, 5), steps: 5500, sleepMinutes: null, sleepSource: SleepDataSource.healthKit),
          DailyHealthSummary(date: DateTime(2026, 1, 6), steps: 6500, sleepMinutes: null, sleepSource: SleepDataSource.healthKit),
          DailyHealthSummary(date: DateTime(2026, 1, 7), steps: 5000, sleepMinutes: null, sleepSource: SleepDataSource.healthKit),
        ];

        final total = data.fold<int>(0, (sum, day) => sum + (day.steps ?? 0));
        final average = total ~/ data.length;

        expect(average, 5571); // (5000+6000+4000+7000+5500+6500+5000) / 7
      });

      test('Average steps ignores null values', () {
        final data = [
          DailyHealthSummary(date: DateTime(2026, 1, 1), steps: 5000, sleepMinutes: null, sleepSource: SleepDataSource.healthKit),
          DailyHealthSummary(date: DateTime(2026, 1, 2), steps: null, sleepMinutes: null, sleepSource: SleepDataSource.healthKit),
          DailyHealthSummary(date: DateTime(2026, 1, 3), steps: 7000, sleepMinutes: null, sleepSource: SleepDataSource.healthKit),
        ];

        final stepsData = data.where((day) => day.steps != null).toList();
        final total = stepsData.fold<int>(0, (sum, day) => sum + (day.steps ?? 0));
        final average = stepsData.isEmpty ? 0 : total ~/ stepsData.length;

        expect(average, 6000); // (5000+7000) / 2
      });

      test('Most active day is identified correctly', () {
        final data = [
          DailyHealthSummary(date: DateTime(2026, 1, 1), steps: 5000, sleepMinutes: null, sleepSource: SleepDataSource.healthKit),
          DailyHealthSummary(date: DateTime(2026, 1, 2), steps: 10000, sleepMinutes: null, sleepSource: SleepDataSource.healthKit),
          DailyHealthSummary(date: DateTime(2026, 1, 3), steps: 6000, sleepMinutes: null, sleepSource: SleepDataSource.healthKit),
        ];

        final stepsData = data.where((day) => day.steps != null).toList();
        final mostActive = stepsData.reduce((a, b) => (a.steps ?? 0) > (b.steps ?? 0) ? a : b);

        expect(mostActive.steps, 10000);
        expect(mostActive.date, DateTime(2026, 1, 2));
      });

      test('All zero steps returns 0 average', () {
        final data = [
          DailyHealthSummary(date: DateTime(2026, 1, 1), steps: 0, sleepMinutes: null, sleepSource: SleepDataSource.healthKit),
          DailyHealthSummary(date: DateTime(2026, 1, 2), steps: 0, sleepMinutes: null, sleepSource: SleepDataSource.healthKit),
        ];

        final total = data.fold<int>(0, (sum, day) => sum + (day.steps ?? 0));
        final average = total ~/ data.length;

        expect(average, 0);
      });
    });

    group('Sleep aggregation', () {
      test('Calculate average sleep from 7 days', () {
        final data = [
          DailyHealthSummary(date: DateTime(2026, 1, 1), steps: null, sleepMinutes: 480, sleepSource: SleepDataSource.healthKit),
          DailyHealthSummary(date: DateTime(2026, 1, 2), steps: null, sleepMinutes: 420, sleepSource: SleepDataSource.healthKit),
          DailyHealthSummary(date: DateTime(2026, 1, 3), steps: null, sleepMinutes: 450, sleepSource: SleepDataSource.healthKit),
          DailyHealthSummary(date: DateTime(2026, 1, 4), steps: null, sleepMinutes: 500, sleepSource: SleepDataSource.healthKit),
          DailyHealthSummary(date: DateTime(2026, 1, 5), steps: null, sleepMinutes: 470, sleepSource: SleepDataSource.healthKit),
          DailyHealthSummary(date: DateTime(2026, 1, 6), steps: null, sleepMinutes: 460, sleepSource: SleepDataSource.healthKit),
          DailyHealthSummary(date: DateTime(2026, 1, 7), steps: null, sleepMinutes: 490, sleepSource: SleepDataSource.healthKit),
        ];

        final total = data.fold<int>(0, (sum, day) => sum + (day.sleepMinutes ?? 0));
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
          DailyHealthSummary(date: DateTime(2026, 1, 1), steps: null, sleepMinutes: 480, sleepSource: SleepDataSource.healthKit),
          DailyHealthSummary(date: DateTime(2026, 1, 2), steps: null, sleepMinutes: 450, sleepSource: SleepDataSource.sample),
          DailyHealthSummary(date: DateTime(2026, 1, 3), steps: null, sleepMinutes: 420, sleepSource: SleepDataSource.healthKit),
        ];

        final total = data.fold<int>(0, (sum, day) => sum + (day.sleepMinutes ?? 0));
        final average = total ~/ data.length;

        expect(average, 450); // (480+450+420) / 3
      });
    });

    group('No data handling', () {
      test('Empty list returns 0 average', () {
        final data = <DailyHealthSummary>[];
        final average = data.isEmpty ? 0 : data.fold<int>(0, (sum, day) => sum + (day.steps ?? 0)) ~/ data.length;

        expect(average, 0);
      });

      test('All null steps returns 0', () {
        final data = [
          DailyHealthSummary(date: DateTime(2026, 1, 1), steps: null, sleepMinutes: null, sleepSource: SleepDataSource.healthKit),
          DailyHealthSummary(date: DateTime(2026, 1, 2), steps: null, sleepMinutes: null, sleepSource: SleepDataSource.healthKit),
        ];

        final stepsData = data.where((day) => day.steps != null).toList();
        final average = stepsData.isEmpty ? 0 : stepsData.fold<int>(0, (sum, day) => sum + (day.steps ?? 0)) ~/ stepsData.length;

        expect(average, 0);
      });

      test('Most active day with no step data', () {
        final data = [
          DailyHealthSummary(date: DateTime(2026, 1, 1), steps: null, sleepMinutes: null, sleepSource: SleepDataSource.healthKit),
          DailyHealthSummary(date: DateTime(2026, 1, 2), steps: null, sleepMinutes: null, sleepSource: SleepDataSource.healthKit),
        ];

        final stepsData = data.where((day) => day.steps != null).toList();
        expect(stepsData.isEmpty, true);
      });
    });
  });
}
