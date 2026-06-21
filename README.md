# Health Insights App

Flutter app that shows step and sleep summaries with a dashboard and 7-day insights.

## What it does

- iOS can read HealthKit data with the `health` package
- Android uses Health Connect, so an emulator with the Health Connect app and sample data should work
- Dashboard shows today's steps and sleep
- Insights shows 7-day average steps, 7-day average sleep, and the most active day
- Tests cover aggregation and the main UI states

## Run it

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## Demo mode

If you want to force sample data on any platform:

```bash
flutter run --dart-define=DEMO_MODE=true
```

## Platform notes

### iOS

- HealthKit capability is configured in `ios/Runner/Runner.entitlements`
- Privacy strings are in `ios/Runner/Info.plist`
- Test on a physical iPhone for real HealthKit data

### Android

- Install Health Connect on the emulator or device
- Add sample data in Health Connect if you want dummy steps/sleep
- Grant the app Health Connect permissions when prompted

## Key files

- `lib/app.dart` - app entry and platform routing
- `lib/services/health_kit_repository.dart` - real iOS/Android health integration
- `lib/services/mock_health_repository.dart` - demo data repository
- `lib/screens/dashboard_screen.dart` - dashboard UI
- `lib/screens/insights_screen.dart` - insights UI
- `lib/models/daily_health_summary.dart` - daily summary model
