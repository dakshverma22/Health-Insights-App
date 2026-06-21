/// Represents a day's health data summary
class DailyHealthSummary {
  final DateTime date;
  
  /// Step count for the day, null if not available
  final int? steps;
  
  /// Sleep duration in minutes, null if not available
  final int? sleepMinutes;
  
  /// Source of the sleep data
  final SleepDataSource sleepSource;

  DailyHealthSummary({
    required this.date,
    this.steps,
    this.sleepMinutes,
    required this.sleepSource,
  });

  /// Create a summary with sample/mock sleep data
  factory DailyHealthSummary.withSampleSleep({
    required DateTime date,
    int? steps,
    int sleepMinutes = 450, // 7.5 hours
  }) {
    return DailyHealthSummary(
      date: date,
      steps: steps,
      sleepMinutes: sleepMinutes,
      sleepSource: SleepDataSource.sample,
    );
  }

  @override
  String toString() => 'DailyHealthSummary(date: $date, steps: $steps, '
      'sleepMinutes: $sleepMinutes, sleepSource: $sleepSource)';
}

/// Source of the sleep data
enum SleepDataSource {
  healthKit,
  sample,
}
