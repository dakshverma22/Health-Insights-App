# Health Insights App

Small Flutter app that reads HealthKit step and sleep data on iOS, and uses
generated demo data on Android so it runs cleanly on an emulator.

Features
- iOS HealthKit integration (read-only)
- Mock repository for Android emulators and local testing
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
- The app uses the `health` package for HealthKit access on iOS.
- On Android the app automatically switches to demo data, so no HealthKit setup is required.
- This makes the Android emulator the easiest place to try the full UI flow.

Development
- Domain model: `lib/models/daily_health_summary.dart`
- Health repository: `lib/services/health_repository.dart`
- HealthKit repo: `lib/services/health_kit_repository.dart`
- Mock repo: `lib/services/mock_health_repository.dart`
- Screens: `lib/screens/dashboard_screen.dart`, `lib/screens/insights_screen.dart`

