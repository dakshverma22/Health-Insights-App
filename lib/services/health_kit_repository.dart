import 'package:flutter/foundation.dart';
import 'package:health/health.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/daily_health_summary.dart';
import 'health_repository.dart';

/// Reads step and sleep data from HealthKit (iOS) or Health Connect (Android).
class HealthKitRepository implements HealthRepository {
  final Health _health = Health();
  Future<void>? _configureFuture;
  HealthKitAuthorizationState _authState =
      HealthKitAuthorizationState.notRequested;

  static const _types = [
    HealthDataType.STEPS,
    HealthDataType.SLEEP_ASLEEP,
  ];

  static const _permissions = [
    HealthDataAccess.READ,
    HealthDataAccess.READ,
    HealthDataAccess.READ,
  ];

  Future<void> _ensureConfigured() async {
    _configureFuture ??= _health.configure();
    await _configureFuture!;
  }

  Future<void> _ensureAndroidPermissions() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    await Permission.activityRecognition.request();
  }

  /// Opens Play Store / system UI to install Health Connect (mainly API 33 and below).
  Future<void> installHealthConnect() async {
    await _ensureConfigured();
    await _health.installHealthConnect();
  }

  @override
  Future<HealthKitAuthorizationState> getAuthorizationState() async {
    await _ensureConfigured();

    if (defaultTargetPlatform == TargetPlatform.android &&
        !await _health.isHealthConnectAvailable()) {
      _authState = HealthKitAuthorizationState.unavailable;
      return _authState;
    }

    if (_authState == HealthKitAuthorizationState.granted ||
        _authState == HealthKitAuthorizationState.denied) {
      return _authState;
    }

    final hasPermissions = await _health.hasPermissions(
      _types,
      permissions: _permissions,
    );

    if (hasPermissions == true) {
      _authState = HealthKitAuthorizationState.granted;
    }

    return _authState;
  }

  @override
  Future<HealthKitAuthorizationState> requestAuthorization() async {
    await _ensureConfigured();

    if (defaultTargetPlatform == TargetPlatform.android &&
        !await _health.isHealthConnectAvailable()) {
      _authState = HealthKitAuthorizationState.unavailable;
      return _authState;
    }

    try {
      _authState = HealthKitAuthorizationState.requested;

      await _ensureAndroidPermissions();

      final authorized = await _health.requestAuthorization(
        _types,
        permissions: _permissions,
      );

      _authState = authorized
          ? HealthKitAuthorizationState.granted
          : HealthKitAuthorizationState.denied;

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

      final steps = await _health.getTotalStepsInInterval(midnight, now);
      return steps;
    } catch (e) {
      return null;
    }
  }

  @override
  Future<List<DailyHealthSummary>> getLast7DaysSteps() async {
    try {
      final now = DateTime.now();
      final sevenDaysAgo = now.subtract(const Duration(days: 6));

      final stepsData = await _health.getHealthDataFromTypes(
        types: [HealthDataType.STEPS],
        startTime: DateTime(
          sevenDaysAgo.year,
          sevenDaysAgo.month,
          sevenDaysAgo.day,
        ),
        endTime: now,
      );

      final stepsByDate = <DateTime, int>{};

      for (var i = 0; i < 7; i++) {
        final date = DateTime(now.year, now.month, now.day - (6 - i));
        stepsByDate[date] = 0;
      }

      for (final data in stepsData) {
        final dataDate = data.dateFrom;
        final date = DateTime(dataDate.year, dataDate.month, dataDate.day);

        var value = 0;
        if (data.value is int) {
          value = data.value as int;
        } else if (data.value is double) {
          value = (data.value as double).toInt();
        }

        stepsByDate[date] = (stepsByDate[date] ?? 0) + value;
      }

      final summaries = stepsByDate.entries
          .map(
            (entry) => DailyHealthSummary(
              date: entry.key,
              steps: entry.value > 0 ? entry.value : null,
              sleepMinutes: null,
              sleepSource: SleepDataSource.healthKit,
            ),
          )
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
      final sevenDaysAgo = now.subtract(const Duration(days: 6));

      final sleepData = await _health.getHealthDataFromTypes(
        types: [HealthDataType.SLEEP_ASLEEP],
        startTime: DateTime(
          sevenDaysAgo.year,
          sevenDaysAgo.month,
          sevenDaysAgo.day,
        ),
        endTime: now,
      );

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
              steps: null,
              sleepMinutes: entry.value > 0 ? entry.value : null,
              sleepSource: SleepDataSource.healthKit,
            ),
          )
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

    final merged = <DateTime, DailyHealthSummary>{};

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
            sleepMinutes: 450,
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
