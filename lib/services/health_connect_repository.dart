import 'package:flutter/foundation.dart';
import 'package:health/health.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/daily_health_summary.dart';
import 'health_repository.dart';
import 'step_aggregation.dart';

/// Reads step and sleep data from Android Health Connect.
class HealthConnectRepository implements HealthRepository {
  final Health _health = Health();
  Future<void>? _configureFuture;
  HealthAuthorizationState _authState = HealthAuthorizationState.notRequested;

  void _log(String message) {
    debugPrint('[HealthFetch] $message');
  }

  String _describeSteps(List<DailyHealthSummary> summaries) {
    return summaries
        .map(
          (day) =>
              '${day.date.toIso8601String().split('T').first}:${day.steps ?? 0}',
        )
        .join(', ');
  }

  String _describeSleep(List<DailyHealthSummary> summaries) {
    return summaries
        .map(
          (day) =>
              '${day.date.toIso8601String().split('T').first}:${day.sleepMinutes ?? 0}',
        )
        .join(', ');
  }

  static const _types = [HealthDataType.STEPS, HealthDataType.SLEEP_ASLEEP];

  static const _permissions = [HealthDataAccess.READ, HealthDataAccess.READ];

  Future<void> _ensureConfigured() async {
    _configureFuture ??= _health.configure();
    await _configureFuture!;
  }

  Future<void> _ensureActivityRecognitionPermission() async {
    await Permission.activityRecognition.request();
  }

  /// Opens Play Store / system UI to install Health Connect (mainly API 33 and below).
  Future<void> installHealthConnect() async {
    await _ensureConfigured();
    await _health.installHealthConnect();
  }

  @override
  Future<HealthAuthorizationState> getAuthorizationState() async {
    await _ensureConfigured();

    _log('Checking Health Connect authorization state.');

    if (!await _health.isHealthConnectAvailable()) {
      _log('Health Connect is not available.');
      _authState = HealthAuthorizationState.unavailable;
      return _authState;
    }

    if (_authState == HealthAuthorizationState.granted ||
        _authState == HealthAuthorizationState.denied) {
      return _authState;
    }

    final hasPermissions = await _health.hasPermissions(
      _types,
      permissions: _permissions,
    );

    _log('hasPermissions returned $hasPermissions.');

    if (hasPermissions == true) {
      _authState = HealthAuthorizationState.granted;
    }

    return _authState;
  }

  @override
  Future<HealthAuthorizationState> requestAuthorization() async {
    await _ensureConfigured();

    _log('Requesting Health Connect authorization.');

    if (!await _health.isHealthConnectAvailable()) {
      _log('Health Connect unavailable during requestAuthorization.');
      _authState = HealthAuthorizationState.unavailable;
      return _authState;
    }

    try {
      _authState = HealthAuthorizationState.requested;

      await _ensureActivityRecognitionPermission();

      final authorized = await _health.requestAuthorization(
        _types,
        permissions: _permissions,
      );

      _log('requestAuthorization returned $authorized.');

      _authState = authorized
          ? HealthAuthorizationState.granted
          : HealthAuthorizationState.denied;

      return _authState;
    } catch (e) {
      _authState = HealthAuthorizationState.error;
      return _authState;
    }
  }

  @override
  Future<int?> getTodaySteps() async {
    try {
      final now = DateTime.now();
      final midnight = DateTime(now.year, now.month, now.day);

      _log('Fetching today steps from $midnight to $now.');

      final steps = await _health.getTotalStepsInInterval(midnight, now);
      _log('Today steps result: $steps.');
      return steps;
    } catch (e) {
      _log('Today steps fetch failed: $e');
      return null;
    }
  }

  @override
  Future<List<DailyHealthSummary>> getLast7DaysSteps() async {
    try {
      final now = DateTime.now();
      final sevenDaysAgo = now.subtract(const Duration(days: 6));
      final start = DateTime(
        sevenDaysAgo.year,
        sevenDaysAgo.month,
        sevenDaysAgo.day,
      );

      _log('Fetching step data from $start to $now.');

      final stepsData = await _health.getHealthDataFromTypes(
        types: [HealthDataType.STEPS],
        startTime: start,
        endTime: now,
      );

      _log('Fetched ${stepsData.length} step records.');
      if (stepsData.isNotEmpty) {
        _log(
          'First step record: ${stepsData.first.dateFrom} -> ${stepsData.first.value}.',
        );
        _log(
          'Last step record: ${stepsData.last.dateFrom} -> ${stepsData.last.value}.',
        );
      }

      final summaries = aggregateDailySteps(stepsData, now: now);
      _log('Step summaries: ${_describeSteps(summaries)}');
      return summaries;
    } catch (e) {
      _log('Step summary fetch failed: $e');
      return [];
    }
  }

  @override
  Future<List<DailyHealthSummary>> getLast7DaysSleep() async {
    try {
      final now = DateTime.now();
      final sevenDaysAgo = now.subtract(const Duration(days: 6));
      final start = DateTime(
        sevenDaysAgo.year,
        sevenDaysAgo.month,
        sevenDaysAgo.day,
      );

      _log('Fetching sleep data from $start to $now.');

      final sleepData = await _health.getHealthDataFromTypes(
        types: [HealthDataType.SLEEP_ASLEEP, HealthDataType.SLEEP_SESSION],
        startTime: start,
        endTime: now,
      );

      _log('Fetched ${sleepData.length} sleep records.');

      final sleepByDate = <DateTime, int>{};

      for (var i = 0; i < 7; i++) {
        final date = DateTime(now.year, now.month, now.day - (6 - i));
        sleepByDate[date] = 0;
      }

      for (final data in sleepData) {
        final dataDate = data.dateFrom;
        final date = DateTime(dataDate.year, dataDate.month, dataDate.day);
        final minutes = data.dateTo.difference(dataDate).inMinutes;
        sleepByDate[date] = (sleepByDate[date] ?? 0) + minutes;
      }

      final summaries = sleepByDate.entries
          .map(
            (entry) => DailyHealthSummary(
              date: entry.key,
              sleepMinutes: entry.value > 0 ? entry.value : null,
              sleepSource: SleepDataSource.healthConnect,
            ),
          )
          .toList();

      summaries.sort((a, b) => a.date.compareTo(b.date));
      _log('Sleep summaries: ${_describeSleep(summaries)}');
      return summaries;
    } catch (e) {
      _log('Sleep summary fetch failed: $e');
      return [];
    }
  }

  @override
  Future<List<DailyHealthSummary>> getLast7DaysHealthData() async {
    _log('Fetching merged 7-day health data.');
    final stepsSummaries = await getLast7DaysSteps();
    final sleepSummaries = await getLast7DaysSleep();

    final merged = <DateTime, DailyHealthSummary>{};
    final today = DateTime.now();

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

    for (var i = 0; i < 7; i++) {
      final date = DateTime(today.year, today.month, today.day - (6 - i));
      if (merged[date] == null) {
        merged[date] = DailyHealthSummary(
          date: date,
          sleepSource: SleepDataSource.healthConnect,
        );
      }
      // No sample-data fallback: if sleepMinutes is null, leave it null so
      // the UI can show a proper "no data" state instead of fake values.
    }

    final summaries = merged.values.toList();
    summaries.sort((a, b) => a.date.compareTo(b.date));
    _log('Merged summaries count: ${summaries.length}.');
    _log(
      'Merged summaries: ${summaries.map((day) => '${day.date.toIso8601String().split('T').first}(steps=${day.steps}, sleep=${day.sleepMinutes})').join(' | ')}',
    );
    return summaries;
  }
}
