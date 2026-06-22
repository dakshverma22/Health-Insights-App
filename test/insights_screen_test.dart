import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_insights_app/models/daily_health_summary.dart';
import 'package:health_insights_app/screens/insights_screen.dart';
import 'package:health_insights_app/services/health_repository.dart';
import 'package:health_insights_app/services/mock_health_repository.dart';

class StepsOnlyHealthRepository implements HealthRepository {
  @override
  Future<HealthAuthorizationState> getAuthorizationState() async {
    return HealthAuthorizationState.granted;
  }

  @override
  Future<HealthAuthorizationState> requestAuthorization() async {
    return HealthAuthorizationState.granted;
  }

  @override
  Future<int?> getTodaySteps() async {
    return 1234;
  }

  @override
  Future<List<DailyHealthSummary>> getLast7DaysSteps() async {
    final now = DateTime.now();
    return List.generate(7, (index) {
      final date = DateTime(now.year, now.month, now.day - (6 - index));
      return DailyHealthSummary(
        date: date,
        steps: 4000 + (index * 100),
        sleepSource: SleepDataSource.healthConnect,
      );
    });
  }

  @override
  Future<List<DailyHealthSummary>> getLast7DaysSleep() async {
    return [];
  }

  @override
  Future<List<DailyHealthSummary>> getLast7DaysHealthData() async {
    return getLast7DaysSteps();
  }
}

void main() {
  group('InsightsScreen widget tests', () {
    late HealthRepository repository;

    setUp(() {
      repository = MockHealthRepository();
    });

    testWidgets('Loading state is shown initially', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(home: InsightsScreen(healthRepository: repository)),
      );

      expect(find.byType(CircularProgressIndicator), findsWidgets);
    });

    testWidgets('7-day average steps is displayed', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(home: InsightsScreen(healthRepository: repository)),
      );

      await tester.pumpAndSettle();

      expect(find.text('7-Day Average Steps'), findsOneWidget);
    });

    testWidgets('7-day average sleep is displayed', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(home: InsightsScreen(healthRepository: repository)),
      );

      await tester.pumpAndSettle();

      expect(find.text('7-Day Average Sleep'), findsOneWidget);
    });

    testWidgets('Most active day is displayed', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(home: InsightsScreen(healthRepository: repository)),
      );

      await tester.pumpAndSettle();

      expect(find.text('Most Active Day'), findsOneWidget);
      // Should contain one of the day names
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Text &&
              (widget.data?.contains('Monday') == true ||
                  widget.data?.contains('Tuesday') == true ||
                  widget.data?.contains('Wednesday') == true ||
                  widget.data?.contains('Thursday') == true ||
                  widget.data?.contains('Friday') == true ||
                  widget.data?.contains('Saturday') == true ||
                  widget.data?.contains('Sunday') == true),
        ),
        findsWidgets,
      );
    });

    testWidgets('No data state is shown when permission denied', (
      WidgetTester tester,
    ) async {
      final repo = MockHealthRepository(
        initialState: HealthAuthorizationState.denied,
      );

      await tester.pumpWidget(
        MaterialApp(home: InsightsScreen(healthRepository: repo)),
      );

      await tester.pumpAndSettle();

      expect(find.text('Health Connect Access Denied'), findsOneWidget);
    });

    testWidgets('Error state is shown on failure', (WidgetTester tester) async {
      final failingRepo = MockHealthRepository(shouldFail: true);

      await tester.pumpWidget(
        MaterialApp(home: InsightsScreen(healthRepository: failingRepo)),
      );

      await tester.pumpAndSettle();

      expect(find.text('Error Loading Insights'), findsOneWidget);
    });

    testWidgets('Refresh indicator works', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(home: InsightsScreen(healthRepository: repository)),
      );

      await tester.pumpAndSettle();

      expect(find.byType(RefreshIndicator), findsOneWidget);
    });

    testWidgets('Sleep unit is displayed', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(home: InsightsScreen(healthRepository: repository)),
      );

      await tester.pumpAndSettle();

      expect(find.text('per night'), findsOneWidget);
    });

    testWidgets('Steps unit is displayed', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(home: InsightsScreen(healthRepository: repository)),
      );

      await tester.pumpAndSettle();

      expect(find.text('steps per day'), findsOneWidget);
    });

    testWidgets('Insights render with steps-only data', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: InsightsScreen(healthRepository: StepsOnlyHealthRepository()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('7-Day Average Steps'), findsOneWidget);
      expect(find.text('Most Active Day'), findsOneWidget);
      expect(find.text('Not Enough Data'), findsNothing);
    });
  });
}
