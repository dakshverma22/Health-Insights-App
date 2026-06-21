import 'package:flutter/material.dart';
import 'dart:io';
import 'screens/dashboard_screen.dart';
import 'screens/insights_screen.dart';
import 'services/health_repository.dart';
import 'services/health_kit_repository.dart';
import 'services/mock_health_repository.dart';

class HealthInsightsApp extends StatelessWidget {
  final HealthRepository? healthRepository;

  const HealthInsightsApp({
      Key? key,
    this.healthRepository,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Use mock repository for Android or if no repository provided
    final repo = healthRepository ??
        (Platform.isIOS
            ? HealthKitRepository()
            : MockHealthRepository());

    return MaterialApp(
      title: 'Health Insights',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.light,
        ),
      ),
      home: HealthInsightsHome(healthRepository: repo),
    );
  }
}

class HealthInsightsHome extends StatefulWidget {
  final HealthRepository healthRepository;

  const HealthInsightsHome({
      Key? key,
    required this.healthRepository,
  }) : super(key: key);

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
      DashboardScreen(healthRepository: widget.healthRepository),
      InsightsScreen(healthRepository: widget.healthRepository),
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
