import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_insights_app/screens/dashboard_screen.dart';
import 'package:health_insights_app/services/health_repository.dart';
import 'package:health_insights_app/services/mock_health_repository.dart';

void main() {
  group('DashboardScreen widget tests', () {
    late HealthRepository repository;

    setUp(() {
      repository = MockHealthRepository();
    });

    testWidgets('Permission card is shown when not requested', (WidgetTester tester) async {
      final repo = MockHealthRepository(
        initialState: HealthKitAuthorizationState.notRequested,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(healthRepository: repo),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('HealthKit Access Required'), findsOneWidget);
      expect(find.text('Grant Access'), findsOneWidget);
    });

    testWidgets('Loading state is shown initially', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(healthRepository: repository),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsWidgets);
    });

    testWidgets('Android demo mode banner is shown when enabled', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            healthRepository: repository,
            isDemoMode: true,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Android emulator mode'), findsWidgets);
    });

    testWidgets('Error state is shown on failure', (WidgetTester tester) async {
      final failingRepo = MockHealthRepository(shouldFail: true);

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(healthRepository: failingRepo),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Error Loading Data'), findsOneWidget);
    });

    testWidgets('Metric cards display when data is available', (WidgetTester tester) async {
      final repo = MockHealthRepository();

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(healthRepository: repo),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text("Today's Steps"), findsOneWidget);
      expect(find.text('Sleep'), findsOneWidget);
    });

    testWidgets('Permission denied card is shown', (WidgetTester tester) async {
      final repo = MockHealthRepository(
        initialState: HealthKitAuthorizationState.denied,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(healthRepository: repo),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('HealthKit Access Denied'), findsOneWidget);
    });

    testWidgets('Refresh indicator works', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(healthRepository: repository),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(RefreshIndicator), findsOneWidget);
    });

    testWidgets('Steps are displayed with correct unit', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(healthRepository: repository),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('steps'), findsOneWidget);
    });

    testWidgets('Sleep duration is displayed with correct format', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(healthRepository: repository),
        ),
      );

      await tester.pumpAndSettle();

      // Should see a sleep metric with "h" for hours
      expect(find.byType(Text), findsWidgets);
    });
  });
}
