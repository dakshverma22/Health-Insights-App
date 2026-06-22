import 'package:flutter/material.dart';
import 'screens/dashboard_screen.dart';
import 'screens/insights_screen.dart';
import 'services/health_repository.dart';
import 'services/health_connect_repository.dart';
import 'services/mock_health_repository.dart';

/// Set via `--dart-define=DEMO_MODE=true` to use sample data (tests/emulators).
const bool kDemoMode = bool.fromEnvironment('DEMO_MODE');

class HealthInsightsApp extends StatelessWidget {
  final HealthRepository? healthRepository;
  final bool isDemoMode;

  const HealthInsightsApp({
    super.key,
    this.healthRepository,
    this.isDemoMode = kDemoMode,
  });

  @override
  Widget build(BuildContext context) {
    final demoMode = isDemoMode;
    final repo =
        healthRepository ??
        (demoMode ? MockHealthRepository() : HealthConnectRepository());

    return MaterialApp(
      title: 'Health Insights',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
      ),
      home: HealthInsightsHome(healthRepository: repo, isDemoMode: demoMode),
    );
  }
}

class HealthInsightsHome extends StatefulWidget {
  final HealthRepository healthRepository;
  final bool isDemoMode;

  const HealthInsightsHome({
    super.key,
    required this.healthRepository,
    required this.isDemoMode,
  });

  @override
  State<HealthInsightsHome> createState() => _HealthInsightsHomeState();
}

class _HealthInsightsHomeState extends State<HealthInsightsHome> {
  int _selectedIndex = 0;
  int _refreshEpoch = 0;

  Widget _buildScreen() {
    if (_selectedIndex == 0) {
      return DashboardScreen(
        key: ValueKey('dashboard-$_refreshEpoch'),
        healthRepository: widget.healthRepository,
        isDemoMode: widget.isDemoMode,
      );
    }

    return InsightsScreen(
      key: ValueKey('insights-$_refreshEpoch'),
      healthRepository: widget.healthRepository,
      isDemoMode: widget.isDemoMode,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _buildScreen(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (int index) {
          setState(() {
            _selectedIndex = index;
            _refreshEpoch++;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights),
            selectedIcon: Icon(Icons.insights),
            label: 'Insights',
          ),
        ],
      ),
    );
  }
}
