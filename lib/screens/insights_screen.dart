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
  HealthAuthorizationState _authState = HealthAuthorizationState.notRequested;
  bool _hasError = false;
  bool _hasNoData = false;

  void _log(String message) {
    debugPrint('[InsightsLoad] $message');
  }

  @override
  void initState() {
    super.initState();
    _loadingFuture = _loadData();
  }

  Future<void> _loadData() async {
    try {
      _log('Loading insights data.');
      final authState =
          await widget.healthRepository.getAuthorizationState();
      _log('Authorization state: $authState.');
      setState(() => _authState = authState);

      if (authState != HealthAuthorizationState.granted) {
        _log('Stopping load because authorization is not granted.');
        return;
      }

      final data = await widget.healthRepository.getLast7DaysHealthData();
      _log('Fetched ${data.length} merged days.');
      _log(
        'Merged days: ${data.map((day) => '${day.date.toIso8601String().split('T').first}(steps=${day.steps}, sleep=${day.sleepMinutes})').join(' | ')}',
      );
      setState(() {
        _last7Days = data;
        _hasNoData = data.isEmpty || _allStepsNull(data);
        _log('hasNoData=$_hasNoData.');
      });
    } catch (e) {
      _log('Insights load failed: $e');
      setState(() => _hasError = true);
    }
  }

  Future<void> _refresh() async {
    _log('Refreshing insights.');
    await _loadData();
  }

  // ---------------------------------------------------------------------------
  // Helpers — pure functions that do not depend on widget state
  // ---------------------------------------------------------------------------

  static bool _allStepsNull(List<DailyHealthSummary> data) =>
      data.every((day) => day.steps == null);

  static int _averageSteps(List<DailyHealthSummary> data) {
    final days = data.where((d) => d.steps != null).toList();
    if (days.isEmpty) return 0;
    return days.fold<int>(0, (sum, d) => sum + d.steps!) ~/ days.length;
  }

  static int _averageSleep(List<DailyHealthSummary> data) {
    final days = data.where((d) => d.sleepMinutes != null).toList();
    if (days.isEmpty) return 0;
    return days.fold<int>(0, (sum, d) => sum + d.sleepMinutes!) ~/
        days.length;
  }

  static String _mostActiveDay(List<DailyHealthSummary> data) {
    final days = data.where((d) => d.steps != null).toList();
    if (days.isEmpty) return '';
    final best = days.reduce((a, b) => a.steps! > b.steps! ? a : b);
    return _dayName(best.date);
  }

  static String _dayName(DateTime date) {
    const names = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return names[date.weekday - 1];
  }

  static String _formatMinutesToHours(int minutes) {
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    return mins == 0 ? '$hours h' : '$hours h ${mins}m';
  }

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
            return const LoadingState(message: 'Loading insights...');
          }

          if (_hasError) {
            return NoDataState(
              title: 'Error Loading Insights',
              description:
                  'Unable to fetch insight data. Please try again.',
              onRetry: _refresh,
            );
          }

          if (_authState != HealthAuthorizationState.granted) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  NoDataState(
                    title:
                        _authState == HealthAuthorizationState.denied
                            ? PlatformHealthConfig.accessDeniedTitle
                            : PlatformHealthConfig.accessRequiredTitle,
                    description:
                        _authState == HealthAuthorizationState.denied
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
                padding: const EdgeInsets.all(16),
                children: [
                  if (widget.isDemoMode) ...[
                    const DemoModeCard(
                      title: 'Demo mode',
                      description:
                          'Insights are calculated from sample health data.',
                    ),
                    const SizedBox(height: 16),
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

          final avgSteps = _averageSteps(_last7Days);
          final avgSleep = _averageSleep(_last7Days);
          final mostActive = _mostActiveDay(_last7Days);
          final hasMostActive = _last7Days.any((d) => d.steps != null);

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (widget.isDemoMode) ...[
                  const DemoModeCard(
                    title: 'Demo mode',
                    description: 'These insights use generated sample data.',
                  ),
                  const SizedBox(height: 16),
                ],
                const SizedBox(height: 8),
                MetricCard(
                  title: '7-Day Average Steps',
                  value: avgSteps.toString(),
                  unit: 'steps per day',
                ),
                const SizedBox(height: 16),
                MetricCard(
                  title: '7-Day Average Sleep',
                  value: _formatMinutesToHours(avgSleep),
                  unit: 'per night',
                ),
                const SizedBox(height: 16),
                _MostActiveDayCard(
                  hasMostActiveDay: hasMostActive,
                  mostActiveDay: mostActive,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MostActiveDayCard extends StatelessWidget {
  final bool hasMostActiveDay;
  final String mostActiveDay;

  const _MostActiveDayCard({
    required this.hasMostActiveDay,
    required this.mostActiveDay,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(24),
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
            const SizedBox(height: 12),
            Text(
              hasMostActiveDay
                  ? 'Your most active day is $mostActiveDay.'
                  : 'Not enough step data yet to find your most active day.',
              style: hasMostActiveDay
                  ? Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)
                  : Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[700],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
