import 'package:health/health.dart';

import '../models/daily_health_summary.dart';

/// Aggregates step data points into the seven local calendar days ending at
/// [now].
List<DailyHealthSummary> aggregateDailySteps(
  Iterable<HealthDataPoint> dataPoints, {
  required DateTime now,
}) {
  final stepsByDate = <DateTime, int>{};

  for (var i = 0; i < 7; i++) {
    final date = DateTime(now.year, now.month, now.day - (6 - i));
    stepsByDate[date] = 0;
  }

  for (final data in dataPoints) {
    final dataDate = data.dateFrom.toLocal();
    final date = DateTime(dataDate.year, dataDate.month, dataDate.day);

    final healthValue = data.value;
    if (healthValue is! NumericHealthValue) {
      continue;
    }
    final value = healthValue.numericValue.toInt();

    if (stepsByDate.containsKey(date)) {
      stepsByDate[date] = stepsByDate[date]! + value;
    }
  }

  final summaries = stepsByDate.entries
      .map(
        (entry) => DailyHealthSummary(
          date: entry.key,
          steps: entry.value > 0 ? entry.value : null,
          sleepSource: SleepDataSource.healthConnect,
        ),
      )
      .toList();

  summaries.sort((a, b) => a.date.compareTo(b.date));
  return summaries;
}
