import 'package:flutter/material.dart';
import '../platform_health_config.dart';
import '../services/health_repository.dart';
import '../services/health_connect_repository.dart';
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
  HealthAuthorizationState _authState = HealthAuthorizationState.notRequested;
  bool _isRequestingPermission = false;
  int? _todaySteps;
  int? _todaySleepMinutes;
  bool _hasError = false;

  void _log(String message) {
    debugPrint('[DashboardLoad] $message');
  }

  @override
  void initState() {
    super.initState();
    _loadingFuture = _loadData();
  }

  Future<void> _loadData() async {
    try {
      _log('Loading dashboard data.');
      final authState = await widget.healthRepository.getAuthorizationState();
      _log('Authorization state: $authState.');
      setState(() => _authState = authState);

      if (authState != HealthAuthorizationState.granted) {
        _log('Stopping load because authorization is not granted.');
        return;
      }

      final todaySteps = await widget.healthRepository.getTodaySteps();
      final last7Days = await widget.healthRepository.getLast7DaysHealthData();
      _log('Today steps: $todaySteps.');
      _log('Last 7 days count: ${last7Days.length}.');
      _log(
        'Last 7 days data: ${last7Days.map((day) => '${day.date.toIso8601String().split('T').first}(steps=${day.steps}, sleep=${day.sleepMinutes})').join(' | ')}',
      );

      if (last7Days.isNotEmpty) {
        final todayData = last7Days.last;
        setState(() {
          _todaySteps = todaySteps;
          _todaySleepMinutes = todayData.sleepMinutes;
        });
      }
    } catch (e) {
      _log('Dashboard load failed: $e');
      setState(() => _hasError = true);
    }
  }

  Future<void> _requestPermission() async {
    _log('Requesting permission.');
    setState(() => _isRequestingPermission = true);
    try {
      final newAuthState = await widget.healthRepository.requestAuthorization();
      _log('Permission result: $newAuthState.');
      setState(() {
        _authState = newAuthState;
        _isRequestingPermission = false;
      });

      if (newAuthState == HealthAuthorizationState.granted) {
        await _loadData();
      }
    } catch (e) {
      _log('Permission request failed: $e');
      setState(() {
        _isRequestingPermission = false;
        _hasError = true;
      });
    }
  }

  Future<void> _refresh() async {
    _log('Refreshing dashboard.');
    await _loadData();
  }

  String _formatMinutesToHours(int minutes) {
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    return mins == 0 ? '$hours h' : '$hours h ${mins}m';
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
            return const LoadingState(message: 'Loading health data...');
          }

          if (_hasError) {
            return NoDataState(
              title: 'Error Loading Data',
              description: 'Unable to fetch health data. Please try again.',
              onRetry: _refresh,
            );
          }

          if (_authState == HealthAuthorizationState.notRequested ||
              _authState == HealthAuthorizationState.requested) {
            return _PermissionRequestBody(
              isDemoMode: widget.isDemoMode,
              isLoading: _isRequestingPermission,
              onRequestPermission: _requestPermission,
              onRefresh: _refresh,
            );
          }

          if (_authState == HealthAuthorizationState.denied) {
            return _DeniedBody(
              onRequestPermission: _requestPermission,
              onRefresh: _refresh,
            );
          }

          if (_authState == HealthAuthorizationState.unavailable ||
              _authState == HealthAuthorizationState.error) {
            return _UnavailableBody(
              healthRepository: widget.healthRepository,
              onRefresh: _refresh,
            );
          }

          if (_authState == HealthAuthorizationState.granted) {
            final hasSteps = _todaySteps != null && _todaySteps! > 0;
            final hasSleep = _todaySleepMinutes != null;

            if (!hasSteps && !hasSleep) {
              return _NoDataBody(
                isDemoMode: widget.isDemoMode,
                onRefresh: _refresh,
              );
            }

            return _DataBody(
              isDemoMode: widget.isDemoMode,
              todaySteps: _todaySteps,
              todaySleepMinutes: _todaySleepMinutes,
              formatMinutesToHours: _formatMinutesToHours,
              onRefresh: _refresh,
            );
          }

          return const LoadingState();
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Private body widgets — extract complex build sub-trees out of the
// FutureBuilder callback to keep the main build() readable and allow Flutter
// to rebuild only the parts that actually change.
// ---------------------------------------------------------------------------

class _PermissionRequestBody extends StatelessWidget {
  final bool isDemoMode;
  final bool isLoading;
  final VoidCallback onRequestPermission;
  final Future<void> Function() onRefresh;

  const _PermissionRequestBody({
    required this.isDemoMode,
    required this.isLoading,
    required this.onRequestPermission,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (isDemoMode) ...[
            const DemoModeCard(
              title: 'Demo mode',
              description:
                  'Sample health data is shown. Run without DEMO_MODE on a real device for live data.',
            ),
            const SizedBox(height: 16),
          ],
          PermissionCard(
            title: isDemoMode
                ? 'Demo data ready'
                : PlatformHealthConfig.accessRequiredTitle,
            description: isDemoMode
                ? 'No permission prompt is needed in demo mode. Tap Grant Access to load sample data.'
                : PlatformHealthConfig.permissionDescription,
            onRequestPermission: onRequestPermission,
            isLoading: isLoading,
          ),
        ],
      ),
    );
  }
}

class _DeniedBody extends StatelessWidget {
  final VoidCallback onRequestPermission;
  final Future<void> Function() onRefresh;

  const _DeniedBody({
    required this.onRequestPermission,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: Colors.red[50],
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.block, color: Colors.red, size: 32),
                  const SizedBox(height: 16),
                  Text(
                    PlatformHealthConfig.accessDeniedTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    PlatformHealthConfig.deniedDescription,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: onRequestPermission,
                    child: const Text('Try Again'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UnavailableBody extends StatelessWidget {
  final HealthRepository healthRepository;
  final Future<void> Function() onRefresh;

  const _UnavailableBody({
    required this.healthRepository,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: Colors.orange[50],
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.warning, color: Colors.orange, size: 32),
                  const SizedBox(height: 16),
                  Text(
                    PlatformHealthConfig.unavailableTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    PlatformHealthConfig.unavailableDescription,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if (healthRepository is HealthConnectRepository) ...[
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () async {
                        await (healthRepository as HealthConnectRepository)
                            .installHealthConnect();
                      },
                      child: const Text('Install Health Connect'),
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
}

class _NoDataBody extends StatelessWidget {
  final bool isDemoMode;
  final Future<void> Function() onRefresh;

  const _NoDataBody({required this.isDemoMode, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (isDemoMode) ...[
            const DemoModeCard(
              title: 'Demo mode',
              description: 'Sample step and sleep data for UI testing.',
            ),
            const SizedBox(height: 16),
          ],
          NoDataState(
            title: 'No Health Data Yet',
            description:
                'Start moving to see your step count and sleep data here.',
            onRetry: onRefresh,
          ),
        ],
      ),
    );
  }
}

class _DataBody extends StatelessWidget {
  final bool isDemoMode;
  final int? todaySteps;
  final int? todaySleepMinutes;
  final String Function(int) formatMinutesToHours;
  final Future<void> Function() onRefresh;

  const _DataBody({
    required this.isDemoMode,
    required this.todaySteps,
    required this.todaySleepMinutes,
    required this.formatMinutesToHours,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final hasSteps = todaySteps != null && todaySteps! > 0;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (isDemoMode) ...[
            const DemoModeCard(
              title: 'Demo mode',
              description: 'These values are simulated sample data.',
            ),
            const SizedBox(height: 16),
          ],
          const SizedBox(height: 8),
          MetricCard(
            title: "Today's Steps",
            value: hasSteps ? todaySteps!.toString() : '–',
            unit: hasSteps ? 'steps' : '',
            description:
                hasSteps ? null : 'No walking data recorded today',
          ),
          const SizedBox(height: 16),
          MetricCard(
            title: 'Sleep',
            value: todaySleepMinutes != null
                ? formatMinutesToHours(todaySleepMinutes!)
                : '–',
            unit: '',
            description:
                todaySleepMinutes == null ? 'No sleep data recorded' : null,
          ),
        ],
      ),
    );
  }
}
