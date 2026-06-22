# Health Insights App

Android Flutter app that shows Health Connect step and sleep summaries with a dashboard and 7-day insights.

## What it does

- Reads Android Health Connect data with the `health` package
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

To use deterministic sample data without Health Connect:

```bash
flutter run --dart-define=DEMO_MODE=true
```

## Android notes

- Install Health Connect on the emulator or device
- Add sample data in Health Connect if you want dummy steps/sleep
- Grant the app Health Connect permissions when prompted

## Key files

- `lib/app.dart` - app entry and live/demo repository selection
- `lib/services/health_connect_repository.dart` - live Android integration
- `lib/services/mock_health_repository.dart` - demo data repository
- `lib/screens/dashboard_screen.dart` - dashboard UI
- `lib/screens/insights_screen.dart` - insights UI
- `lib/models/daily_health_summary.dart` - daily summary model
