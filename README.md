# Health Insights App

Small Flutter app that reads HealthKit step and sleep data and shows a
dashboard and insights.

Features
- iOS HealthKit integration (read-only)
- Mock repository for Android and local testing
- 7-day aggregation and "most active day" insight
- Tests for aggregation and UI states

Quick start
```bash
cd health_insights_app
flutter pub get
flutter analyze
flutter test
flutter run
```

iOS setup
- Add the HealthKit capability to the Runner target in Xcode (Capabilities → HealthKit).
- The project includes `Runner/Runner.entitlements` and `ios/Runner/Info.plist` privacy keys.
- Test on a real iOS device; the simulator may not provide HealthKit data.

Notes
- The app uses the `health` package for HealthKit access.
- On non-iOS platforms the app uses a mock repository and shows an unsupported/placeholder UI.

Development
- Domain model: `lib/models/daily_health_summary.dart`
- Health repository: `lib/services/health_repository.dart`
- HealthKit repo: `lib/services/health_kit_repository.dart`
- Mock repo: `lib/services/mock_health_repository.dart`
- Screens: `lib/screens/dashboard_screen.dart`, `lib/screens/insights_screen.dart`

