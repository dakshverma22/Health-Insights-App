import 'package:flutter/material.dart';
import '../models/daily_health_summary.dart';
import '../platform_health_config.dart';
import '../services/health_repository.dart';
import '../widgets/demo_mode_card.dart';
import '../widgets/loading_state.dart';
import '../widgets/metric_card.dart';
import '../widgets/no_data_state.dart';

class InsightsScreen extends StatefulWidget {
  final HealthRepository healthRepository;
  final bool isDemoMode;

  const InsightsScreen({
    super.key,
    required this.healthRepository,
    this.isDemoMode = false,
  });

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  late Future<void> _loadingFuture;
  List<DailyHealthSummary> _last7Days = [];
  HealthKitAuthorizationState _authState = HealthKitAuthorizationState.notRequested;
  bool _hasError = false;
  bool _hasNoData = false;

  @override
  void initState() {
    super.initState();
    _loadingFuture = _loadData();
  }

  Future<void> _loadData() async {
    try {
      final authState = await healthRepository.getAuthorizationState();
      setState(() => _authState = authState);

      if (authState != HealthKitAuthorizationState.granted) {
        return;
      }

      final data = await healthRepository.getLast7DaysHealthData();
      setState(() {
        _last7Days = data;
        _hasNoData = data.isEmpty || _hasNoStepData(data);
      });
    } catch (e) {
      setState(() => _hasError = true);
    }
  }

  bool _hasNoStepData(List<DailyHealthSummary> data) {
    return data.every((day) => day.steps == null);
  }

  int _calculateAverageSteps(List<DailyHealthSummary> data) {
    final stepsData = data.where((day) => day.steps != null).toList();
    if (stepsData.isEmpty) return 0;

    final total = stepsData.fold<int>(0, (sum, day) => sum + (day.steps ?? 0));
    return total ~/ stepsData.length;
  }

  int _calculateAverageSleep(List<DailyHealthSummary> data) {
    final sleepData = data.where((day) => day.sleepMinutes != null).toList();
    if (sleepData.isEmpty) return 0;

    final total = sleepData.fold<int>(0, (sum, day) => sum + (day.sleepMinutes ?? 0));
    return total ~/ sleepData.length;
  }

  String _getMostActiveDay(List<DailyHealthSummary> data) {
    final stepsData = data.where((day) => day.steps != null).toList();
    if (stepsData.isEmpty) return '';

    DailyHealthSummary mostActive = stepsData.first;
    for (final day in stepsData) {
      if ((day.steps ?? 0) > (mostActive.steps ?? 0)) {
        mostActive = day;
      }
    }

    return _getDayName(mostActive.date);
  }

  String _getDayName(DateTime date) {
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return days[date.weekday - 1];
  }

  String _formatMinutesToHours(int minutes) {
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    if (mins == 0) {
      return '$hours h';
    }
    return '$hours h ${mins}m';
  }

  Future<void> _refresh() async {
    await _loadData();
  }

  HealthRepository get healthRepository => widget.healthRepository;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isDemoMode ? 'Demo Insights' : 'Insights'),
        centerTitle: true,
        elevation: 0,
      ),
      body: FutureBuilder<void>(
        future: _loadingFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return LoadingState(message: 'Loading insights...');
          }

          if (_hasError) {
            return NoDataState(
              title: 'Error Loading Insights',
              description: 'Unable to fetch insight data. Please try again.',
              onRetry: _refresh,
            );
          }

          if (_authState != HealthKitAuthorizationState.granted) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: EdgeInsets.all(16),
                children: [
                  NoDataState(
                    title: _authState == HealthKitAuthorizationState.denied
                        ? PlatformHealthConfig.accessDeniedTitle
                        : PlatformHealthConfig.accessRequiredTitle,
                    description: _authState == HealthKitAuthorizationState.denied
                        ? PlatformHealthConfig.deniedDescription
                        : PlatformHealthConfig.permissionDescription,
                    onRetry: _refresh,
                  ),
                ],
              ),
            );
          }

          if (_hasNoData || _last7Days.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: EdgeInsets.all(16),
                children: [
                  if (widget.isDemoMode) ...[
                    DemoModeCard(
                      title: 'Demo mode',
                      description:
                          'Insights are calculated from sample health data.',
                    ),
                    SizedBox(height: 16),
                  ],
                  NoDataState(
                    title: 'Not Enough Data',
                    description:
                        'We need 7 days of data to show insights. Keep moving!',
                    onRetry: _refresh,
                  ),
                ],
              ),
            );
          }

          final avgSteps = _calculateAverageSteps(_last7Days);
          final avgSleep = _calculateAverageSleep(_last7Days);
          final mostActiveDay = _getMostActiveDay(_last7Days);
          final hasMostActiveDay = _last7Days.any((day) => day.steps != null);

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: EdgeInsets.all(16),
              children: [
                if (widget.isDemoMode) ...[
                  DemoModeCard(
                    title: 'Demo mode',
                    description:
                        'These insights use generated sample data.',
                  ),
                  SizedBox(height: 16),
                ],
                SizedBox(height: 8),
                MetricCard(
                  title: '7-Day Average Steps',
                  value: avgSteps.toString(),
                  unit: 'steps per day',
                ),
                SizedBox(height: 16),
                MetricCard(
                  title: '7-Day Average Sleep',
                  value: _formatMinutesToHours(avgSleep),
                  unit: 'per night',
                ),
                SizedBox(height: 16),
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Most Active Day',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w500,
                              ),
                        ),
                        SizedBox(height: 12),
                        if (hasMostActiveDay)
                          Text(
                            'Your most active day is $mostActiveDay.',
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                          )
                        else
                          Text(
                            'Not enough step data yet to find your most active day.',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Colors.grey[700],
                                ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
