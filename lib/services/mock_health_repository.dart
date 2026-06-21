import '../models/daily_health_summary.dart';
import 'health_repository.dart';

/// Mock implementation of HealthRepository for testing and Android
class MockHealthRepository implements HealthRepository {
  HealthKitAuthorizationState _authState = HealthKitAuthorizationState.granted;
  final bool _shouldFail;

  MockHealthRepository({
    HealthKitAuthorizationState initialState = HealthKitAuthorizationState.granted,
    bool shouldFail = false,
  })  : _authState = initialState,
        _shouldFail = shouldFail;

  @override
  Future<HealthKitAuthorizationState> getAuthorizationState() async {
    if (_shouldFail) {
      throw Exception('Mock authorization failure');
    }
    return _authState;
  }

  @override
  Future<HealthKitAuthorizationState> requestAuthorization() async {
    if (_shouldFail) {
      _authState = HealthKitAuthorizationState.denied;
    } else {
      _authState = HealthKitAuthorizationState.granted;
    }
    return _authState;
  }

  @override
  Future<int?> getTodaySteps() async {
    if (_authState != HealthKitAuthorizationState.granted) {
      return null;
    }
    return 8234; // Sample step count
  }

  @override
  Future<List<DailyHealthSummary>> getLast7DaysSteps() async {
    if (_authState != HealthKitAuthorizationState.granted) {
      return [];
    }

    final now = DateTime.now();
    return List.generate(7, (index) {
      final date = DateTime(now.year, now.month, now.day - (6 - index));
      final steps = 5000 + (index * 1000); // Sample data
      return DailyHealthSummary(
        date: date,
        steps: steps,
        sleepMinutes: null,
        sleepSource: SleepDataSource.healthKit,
      );
    });
  }

  @override
  Future<List<DailyHealthSummary>> getLast7DaysSleep() async {
    if (_authState != HealthKitAuthorizationState.granted) {
      return [];
    }

    final now = DateTime.now();
    return List.generate(7, (index) {
      final date = DateTime(now.year, now.month, now.day - (6 - index));
      // Sample sleep: 420-480 minutes (7-8 hours)
      final sleepMinutes = 420 + (index * 10);
      return DailyHealthSummary(
        date: date,
        steps: null,
        sleepMinutes: sleepMinutes,
        sleepSource: SleepDataSource.sample,
      );
    });
  }

  @override
  Future<List<DailyHealthSummary>> getLast7DaysHealthData() async {
    if (_shouldFail) {
      throw Exception('Mock failure');
    }

    if (_authState != HealthKitAuthorizationState.granted) {
      return [];
    }

    final now = DateTime.now();
    return List.generate(7, (index) {
      final date = DateTime(now.year, now.month, now.day - (6 - index));
      final steps = 5000 + (index * 1000);
      final sleepMinutes = 420 + (index * 10);
      return DailyHealthSummary(
        date: date,
        steps: steps,
        sleepMinutes: sleepMinutes,
        sleepSource: SleepDataSource.sample,
      );
    });
  }
}
