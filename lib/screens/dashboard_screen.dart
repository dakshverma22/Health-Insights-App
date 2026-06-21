import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../models/daily_health_summary.dart';
import '../platform_health_config.dart';
import '../services/health_repository.dart';
import '../services/health_kit_repository.dart';
import '../widgets/demo_mode_card.dart';
import '../widgets/loading_state.dart';
import '../widgets/metric_card.dart';
import '../widgets/no_data_state.dart';
import '../widgets/permission_card.dart';

class DashboardScreen extends StatefulWidget {
  final HealthRepository healthRepository;
  final bool isDemoMode;

  const DashboardScreen({
    super.key,
    required this.healthRepository,
    this.isDemoMode = false,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<void> _loadingFuture;
  HealthKitAuthorizationState _authState = HealthKitAuthorizationState.notRequested;
  bool _isRequestingPermission = false;
  int? _todaySteps;
  int? _todaySleepMinutes;
  SleepDataSource? _sleepSource;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _loadingFuture = _loadData();
  }

  Future<void> _loadData() async {
    try {
      final authState = await widget.healthRepository.getAuthorizationState();
      setState(() => _authState = authState);

      if (authState != HealthKitAuthorizationState.granted) {
        return;
      }

      final todaySteps = await widget.healthRepository.getTodaySteps();
      final last7Days = await widget.healthRepository.getLast7DaysHealthData();

      if (last7Days.isNotEmpty) {
        final todayData = last7Days.last;
        setState(() {
          _todaySteps = todaySteps;
          _todaySleepMinutes = todayData.sleepMinutes;
          _sleepSource = todayData.sleepSource;
        });
      }
    } catch (e) {
      setState(() => _hasError = true);
    }
  }

  Future<void> _requestPermission() async {
    setState(() => _isRequestingPermission = true);
    try {
      final newAuthState = await widget.healthRepository.requestAuthorization();
      setState(() {
        _authState = newAuthState;
        _isRequestingPermission = false;
      });

      if (newAuthState == HealthKitAuthorizationState.granted) {
        await _loadData();
      }
    } catch (e) {
      setState(() {
        _isRequestingPermission = false;
        _hasError = true;
      });
    }
  }

  Future<void> _refresh() async {
    await _loadData();
  }

  String _formatMinutesToHours(int minutes) {
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    if (mins == 0) {
      return '$hours h';
    }
    return '$hours h ${mins}m';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isDemoMode ? 'Demo Dashboard' : 'Health Dashboard'),
        centerTitle: true,
        elevation: 0,
      ),
      body: FutureBuilder<void>(
        future: _loadingFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return LoadingState(message: 'Loading health data...');
          }

          // Check for errors or specific states
          if (_hasError) {
            return NoDataState(
              title: 'Error Loading Data',
              description: 'Unable to fetch health data. Please try again.',
              onRetry: _refresh,
            );
          }

          if (_authState == HealthKitAuthorizationState.notRequested ||
              _authState == HealthKitAuthorizationState.requested) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: EdgeInsets.all(16),
                children: [
                  if (widget.isDemoMode) ...[
                    DemoModeCard(
                      title: 'Demo mode',
                      description:
                          'Sample health data is shown. Run without DEMO_MODE on a real device for live data.',
                    ),
                    SizedBox(height: 16),
                  ],
                  PermissionCard(
                    title: widget.isDemoMode
                        ? 'Demo data ready'
                        : PlatformHealthConfig.accessRequiredTitle,
                    description: widget.isDemoMode
                        ? 'No permission prompt is needed in demo mode. Tap Grant Access to load sample data.'
                        : PlatformHealthConfig.permissionDescription,
                    onRequestPermission: _requestPermission,
                    isLoading: _isRequestingPermission,
                  ),
                ],
              ),
            );
          }

          if (_authState == HealthKitAuthorizationState.denied) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: EdgeInsets.all(16),
                children: [
                  Card(
                    color: Colors.red[50],
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.block,
                            color: Colors.red,
                            size: 32,
                          ),
                          SizedBox(height: 16),
                          Text(
                            PlatformHealthConfig.accessDeniedTitle,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          SizedBox(height: 8),
                          Text(
                            PlatformHealthConfig.deniedDescription,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          SizedBox(height: 20),
                          ElevatedButton(
                            onPressed: _requestPermission,
                            child: Text('Try Again'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          if (_authState == HealthKitAuthorizationState.unavailable ||
              _authState == HealthKitAuthorizationState.error) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: EdgeInsets.all(16),
                children: [
                  Card(
                    color: Colors.orange[50],
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.warning,
                            color: Colors.orange,
                            size: 32,
                          ),
                          SizedBox(height: 16),
                          Text(
                            PlatformHealthConfig.unavailableTitle,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          SizedBox(height: 8),
                          Text(
                            PlatformHealthConfig.unavailableDescription,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          if (defaultTargetPlatform == TargetPlatform.android &&
                              widget.healthRepository is HealthKitRepository) ...[
                            SizedBox(height: 20),
                            ElevatedButton(
                              onPressed: () async {
                                await (widget.healthRepository as HealthKitRepository)
                                    .installHealthConnect();
                              },
                              child: Text('Install Health Connect'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          // Permission granted - show data
          if (_authState == HealthKitAuthorizationState.granted) {
            if (_todaySteps == null && _todaySleepMinutes == null) {
              return RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  padding: EdgeInsets.all(16),
                  children: [
                    if (widget.isDemoMode) ...[
                      DemoModeCard(
                        title: 'Demo mode',
                        description:
                            'Sample step and sleep data for UI testing.',
                      ),
                      SizedBox(height: 16),
                    ],
                    NoDataState(
                      title: 'No Health Data Yet',
                      description:
                          'Start moving to see your step count and sleep data here.',
                      onRetry: _refresh,
                    ),
                  ],
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: EdgeInsets.all(16),
                children: [
                  if (widget.isDemoMode) ...[
                    DemoModeCard(
                      title: 'Demo mode',
                      description:
                          'These values are simulated sample data.',
                    ),
                    SizedBox(height: 16),
                  ],
                  SizedBox(height: 8),
                  MetricCard(
                    title: 'Today\'s Steps',
                    value: _todaySteps?.toString() ?? '–',
                    unit: 'steps',
                  ),
                  SizedBox(height: 16),
                  MetricCard(
                    title: 'Sleep',
                    value: _todaySleepMinutes != null
                        ? _formatMinutesToHours(_todaySleepMinutes!)
                        : '–',
                    unit: '',
                    description: _sleepSource == SleepDataSource.sample
                        ? 'Showing sample data'
                        : null,
                  ),
                ],
              ),
            );
          }

          return LoadingState();
        },
      ),
    );
  }
}
