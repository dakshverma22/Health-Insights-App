# Decisions, Assumptions & Open Questions

Submission companion for the Confident Pose software challenge.

## Platform choice

**Decision:** Support **Google Health Connect on Android** via the [`health`](https://pub.dev/packages/health) plugin.

**Why:** The brief asks for one platform. Focusing on Android keeps the permission flow, setup instructions, implementation, and demo coherent. Demo/sample mode remains available when Health Connect is unavailable.

## Demo mode vs live data

**Decision:** Live health data is the default. Pass `--dart-define=DEMO_MODE=true` to use `MockHealthRepository` (widget tests and emulators without Health Connect).

**Assumption:** Reviewers may test on an Android emulator without Health Connect installed. Demo mode documents the full UI without requiring Play Store setup.

## Sleep data fallback

**Decision:** If real sleep data is missing for a day, the repository fills in **7.5 hours (450 min)** marked as sample data, per the brief (“you may use mock/sample sleep data”).

**Unknown:** Sleep attribution varies by source (in-bed vs asleep). We read `SLEEP_ASLEEP` only.

## Custom insight

**Decision:** “Most active day” — the weekday with the highest step count over the last 7 days.

**Alternatives considered:** Weekday vs weekend comparison, week-over-week sleep trend.

## Android setup

- **minSdk 26** required by Health Connect / `health` plugin.
- `MainActivity` extends `FlutterFragmentActivity` (required for Health Connect permission flow on Android 14+).
- Health Connect must be installed on the device/emulator for live data.

## Questions and unknowns

- **How Health Connect sources attribute sleep:** sources may represent sleep with different stages. The app reads `SLEEP_ASLEEP`; when it is absent, it uses the brief's permitted sample fallback.
- **Whether reviewers have Health Connect data:** demo mode provides deterministic data without requiring a configured device.
- **How missing step days affect averages:** the app averages days with recorded steps rather than treating missing permission/source data as zero activity.
- **Device APIs in automated tests:** widget tests inject `MockHealthRepository`; Health Connect itself is verified manually with Health Connect Toolbox.

## Still to submit (not in repo)

- [ ] Product demo video (app walkthrough with voiceover)
- [ ] Public GitHub repo link
