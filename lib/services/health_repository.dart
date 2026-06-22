import '../models/daily_health_summary.dart';

/// Authorization state for access to Health Connect.
enum HealthAuthorizationState {
  notRequested,
  requested,
  granted,
  denied,
  unavailable,
  error,
}

/// Abstract repository for health data
abstract class HealthRepository {
  /// Get the current authorization state
  Future<HealthAuthorizationState> getAuthorizationState();

  /// Request Health Connect authorization for steps and sleep.
  Future<HealthAuthorizationState> requestAuthorization();

  /// Get today's step count (from midnight to now)
  Future<int?> getTodaySteps();

  /// Get daily step counts for the last 7 calendar days (including today)
  /// Returns a list of DailyHealthSummary with step data
  Future<List<DailyHealthSummary>> getLast7DaysSteps();

  /// Get daily sleep duration for the last 7 calendar days (including today)
  /// If real sleep data is not available, returns sample data marked as such
  Future<List<DailyHealthSummary>> getLast7DaysSleep();

  /// Get both steps and sleep data for the last 7 days
  /// Combines getLast7DaysSteps and getLast7DaysSleep into a unified structure
  Future<List<DailyHealthSummary>> getLast7DaysHealthData();
}
