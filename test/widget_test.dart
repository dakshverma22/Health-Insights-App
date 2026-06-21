import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_insights_app/app.dart';
import 'package:health_insights_app/services/mock_health_repository.dart';

void main() {
  testWidgets('App loads successfully', (WidgetTester tester) async {
    final mockRepo = MockHealthRepository();
    await tester.pumpWidget(
      HealthInsightsApp(healthRepository: mockRepo),
    );

    await tester.pumpAndSettle();
    
    // Verify app has loaded successfully
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
