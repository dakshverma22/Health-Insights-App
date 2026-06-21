import 'package:health/health.dart';
import '../models/daily_health_summary.dart';
import 'health_repository.dart';

/// Real implementation of HealthRepository using the Health package
class HealthKitRepository implements HealthRepository {
  late final Health _health;
  HealthKitAuthorizationState _authState = HealthKitAuthorizationState.notRequested;

  HealthKitRepository() {
    _health = Health();
  }

  @override
  Future<HealthKitAuthorizationState> getAuthorizationState() async {
    return _authState;
  }

  @override
  Future<HealthKitAuthorizationState> requestAuthorization() async {
    try {
      // Request authorization for steps and sleep
      final types = [
        HealthDataType.STEPS,
        HealthDataType.SLEEP_IN_BED,
        HealthDataType.SLEEP_ASLEEP,
      ];

      final permissions = [
        HealthDataAccess.READ,
        HealthDataAccess.READ,
        HealthDataAccess.READ,
      ];

      final authorized = await _health.requestAuthorization(
        types,
        permissions: permissions,
      );

      if (authorized) {
        _authState = HealthKitAuthorizationState.granted;
      } else {
        _authState = HealthKitAuthorizationState.denied;
      }

      return _authState;
    } catch (e) {
      _authState = HealthKitAuthorizationState.error;
      return _authState;
    }
  }

  @override
  Future<int?> getTodaySteps() async {
    try {
      final now = DateTime.now();
      final midnight = DateTime(now.year, now.month, now.day);

      final stepsData = await _health.getHealthDataFromTypes(
        types: [HealthDataType.STEPS],
        startTime: midnight,
        endTime: now,
      );

      if (stepsData.isEmpty) {
        return null;
      }

      int totalSteps = 0;
      for (final data in stepsData) {
        if (data.value is int) {
          totalSteps += data.value as int;
        } else if (data.value is double) {
          totalSteps += (data.value as double).toInt();
        }
      }

      return totalSteps;
    } catch (e) {
      return null;
    }
  }

  @override
  Future<List<DailyHealthSummary>> getLast7DaysSteps() async {
    try {
      final now = DateTime.now();
      final sevenDaysAgo = now.subtract(Duration(days: 6)); // 7 days including today

      final stepsData = await _health.getHealthDataFromTypes(
        types: [HealthDataType.STEPS],
        startTime: DateTime(sevenDaysAgo.year, sevenDaysAgo.month, sevenDaysAgo.day),
        endTime: now,
      );

      // Group by date
      final Map<DateTime, int> stepsByDate = {};

      for (int i = 0; i < 7; i++) {
        final date = DateTime(now.year, now.month, now.day - (6 - i));
        stepsByDate[date] = 0;
      }

      for (final data in stepsData) {
        final dataDate = data.dateFrom;
        final date = DateTime(dataDate.year, dataDate.month, dataDate.day);

        int value = 0;
        if (data.value is int) {
          value = data.value as int;
        } else if (data.value is double) {
          value = (data.value as double).toInt();
        }

        stepsByDate[date] = (stepsByDate[date] ?? 0) + value;
      }

      final summaries = stepsByDate.entries
          .map((entry) => DailyHealthSummary(
                date: entry.key,
                steps: entry.value > 0 ? entry.value : null,
                sleepMinutes: null,
                sleepSource: SleepDataSource.healthKit,
              ))
          .toList();

      summaries.sort((a, b) => a.date.compareTo(b.date));
      return summaries;
    } catch (e) {
      return [];
    }
  }

  @override
  Future<List<DailyHealthSummary>> getLast7DaysSleep() async {
    try {
      final now = DateTime.now();
      final sevenDaysAgo = now.subtract(Duration(days: 6)); // 7 days including today

      final sleepData = await _health.getHealthDataFromTypes(
        types: [HealthDataType.SLEEP_ASLEEP],
        startTime: DateTime(sevenDaysAgo.year, sevenDaysAgo.month, sevenDaysAgo.day),
        endTime: now,
      );

      // Group by date
      final Map<DateTime, int> sleepByDate = {};

      for (int i = 0; i < 7; i++) {
        final date = DateTime(now.year, now.month, now.day - (6 - i));
        sleepByDate[date] = 0;
      }

      for (final data in sleepData) {
        final dataDate = data.dateFrom;
        final date = DateTime(dataDate.year, dataDate.month, dataDate.day);

        // Calculate duration in minutes
        final duration = data.dateTo.difference(dataDate);
        final minutes = duration.inMinutes;

        sleepByDate[date] = (sleepByDate[date] ?? 0) + minutes;
      }

      final summaries = sleepByDate.entries
          .map((entry) => DailyHealthSummary(
                date: entry.key,
                steps: null,
                sleepMinutes: entry.value > 0 ? entry.value : null,
                sleepSource: SleepDataSource.healthKit,
              ))
          .toList();

      summaries.sort((a, b) => a.date.compareTo(b.date));
      return summaries;
    } catch (e) {
      return [];
    }
  }

  @override
  Future<List<DailyHealthSummary>> getLast7DaysHealthData() async {
    final stepsSummaries = await getLast7DaysSteps();
    final sleepSummaries = await getLast7DaysSleep();

    // Merge the data
    final Map<DateTime, DailyHealthSummary> merged = {};

    for (final summary in stepsSummaries) {
      merged[summary.date] = summary;
    }

    for (final summary in sleepSummaries) {
      final existing = merged[summary.date];
      if (existing != null) {
        merged[summary.date] = DailyHealthSummary(
          date: existing.date,
          steps: existing.steps,
          sleepMinutes: summary.sleepMinutes,
          sleepSource: summary.sleepSource,
        );
      } else {
        merged[summary.date] = summary;
      }
    }

    // Apply sample sleep data for missing days
    for (int i = 0; i < 7; i++) {
      final now = DateTime.now();
      final date = DateTime(now.year, now.month, now.day - (6 - i));
      if (merged[date] == null) {
        merged[date] = DailyHealthSummary(
          date: date,
          steps: null,
          sleepMinutes: null,
          sleepSource: SleepDataSource.sample,
        );
      } else {
        final existing = merged[date]!;
        if (existing.sleepMinutes == null) {
          merged[date] = DailyHealthSummary(
            date: existing.date,
            steps: existing.steps,
            sleepMinutes: 450, // 7.5 hours sample
            sleepSource: SleepDataSource.sample,
          );
        }
      }
    }

    final summaries = merged.values.toList();
    summaries.sort((a, b) => a.date.compareTo(b.date));
    return summaries;
  }
}
