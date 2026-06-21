import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'screens/dashboard_screen.dart';
import 'screens/insights_screen.dart';
import 'services/health_repository.dart';
import 'services/health_kit_repository.dart';
import 'services/mock_health_repository.dart';

/// Set via `--dart-define=DEMO_MODE=true` to use sample data (tests/emulators).
const bool kDemoMode = bool.fromEnvironment('DEMO_MODE', defaultValue: false);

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
    final repo = healthRepository ??
        (demoMode ? MockHealthRepository() : HealthKitRepository());

    return MaterialApp(
      title: 'Health Insights',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.light,
        ),
      ),
      home: HealthInsightsHome(
        healthRepository: repo,
        isDemoMode: demoMode,
      ),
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

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      DashboardScreen(
        healthRepository: widget.healthRepository,
        isDemoMode: widget.isDemoMode,
      ),
      InsightsScreen(
        healthRepository: widget.healthRepository,
        isDemoMode: widget.isDemoMode,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (int index) {
          setState(() => _selectedIndex = index);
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
