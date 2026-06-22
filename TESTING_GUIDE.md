# Health Insights App — QA Testing Guide

This guide covers four critical UX scenarios specific to this app. Every test step,
expected string, and widget name is grounded in the actual source code. No specialized
tools are required beyond a physical or emulated Android device with Health Connect.

---

## Setup Reference

| Mode | How to launch | Data source |
|------|--------------|-------------|
| **Live** (default) | `flutter run` | Android Health Connect |
| **Demo** | `flutter run --dart-define=DEMO_MODE=true` | `MockHealthRepository` — hardcoded sample data |

Logs are tagged `[DashboardLoad]`, `[InsightsLoad]`, and `[HealthFetch]`.
Run `adb logcat -s flutter` alongside any test to see them in real time.

---

## Scenario 1 — First-Time Permission Request

### What to test
The app's first-run flow where Health Connect authorization has never been granted.
This covers `HealthAuthorizationState.notRequested` → user taps **Grant Access** →
the Health Connect system sheet appears → user approves → data loads.

### How to trigger it

**On a real device (live mode):**
1. Install a fresh build: `flutter install` (or uninstall and reinstall).
2. Launch the app. `getAuthorizationState()` calls `hasPermissions()` which returns
   `null` (never asked), leaving state as `notRequested`.

**Without reinstalling:**
1. Go to **Settings → Apps → Health Connect → App permissions**.
2. Find the app and set both **Steps** and **Sleep** to **Don't allow**.
3. Back-navigate out of Settings entirely, then force-stop and relaunch the app.

**In demo mode (no device needed):**
1. `flutter run --dart-define=DEMO_MODE=true`
2. `MockHealthRepository` starts with `granted` by default, so override it for this
   test by temporarily constructing it with
   `initialState: HealthAuthorizationState.notRequested` in `app.dart`, or test on a
   fresh install where the mock state resets.

### What to look for

- **App bar title** reads `Health Dashboard` (not `Demo Dashboard`).
- A blue card (`PermissionCard`) is displayed with:
  - A `health_and_safety` icon (blue, 32 px).
  - Title: **"Health Connect Access Required"**
  - Body: **"This app needs Health Connect access to display your step count and sleep information."**
  - A full-width blue **"Grant Access"** button.
- No metric data is visible — the screen is exclusively the permission card.
- Tapping **Grant Access** immediately disables the button and shows a small white
  `CircularProgressIndicator` inside it (`isLoading: true`).
- The Android Health Connect system sheet appears requesting **Steps** and **Sleep**.
- After approving, the spinner disappears, the permission card is replaced by
  `MetricCard` widgets showing live step and sleep data.
- Pull-to-refresh on the permission card screen should re-trigger `_loadData()` without
  crashing.

### How to verify it works

1. ✅ Confirm the permission card is the only thing on screen before tapping.
2. ✅ Tap **Grant Access** — button must disable immediately (no double-tap risk).
3. ✅ The Health Connect sheet lists both **Steps** and **Sleep** — not just one.
4. ✅ After approval, the blue card is gone and metric cards appear.
5. ✅ Force-kill the app and relaunch — permission card should NOT re-appear (state is
   remembered by Health Connect).
6. ✅ Check logcat for `[HealthFetch] requestAuthorization returned true` and
   `[DashboardLoad] Authorization state: HealthAuthorizationState.granted`.

---

## Scenario 2 — Loading States

### What to test
Visual feedback shown while `_loadData()` and `_requestPermission()` are in-flight.
There are two distinct loading indicators in this app.

### How to trigger it

**Initial load spinner (`LoadingState` widget):**
- Any cold launch while `_loadingFuture` (the `FutureBuilder`) is pending shows the
  full-screen spinner. On a fast device this may be brief — use a throttled network or
  Android emulator (which tends to be slower) to observe it comfortably.
- In the emulator: launch the app while watching the screen before Health Connect
  responds.

**Button spinner during permission request:**
- Tap **Grant Access** on the permission card. The button transitions to a spinner
  while `requestAuthorization()` is awaited (the Health Connect sheet takes a moment
  to appear).

**Pull-to-refresh:**
- Once data is loaded, pull down from the top of the Dashboard or Insights screen.
  The `RefreshIndicator` (Material spinning indicator) appears at the top.

### What to look for

| State | Widget | Exact text |
|-------|--------|-----------|
| Cold launch | `LoadingState` (centered `CircularProgressIndicator` + text) | **"Loading health data…"** |
| Insights cold launch | `LoadingState` | **"Loading insights…"** |
| No message fallback | `LoadingState()` (no message) | Spinner only, no text |
| Grant Access in-flight | `CircularProgressIndicator` inside `ElevatedButton` | Button disabled, white 20×20 spinner |
| Pull-to-refresh | `RefreshIndicator` at top edge | Standard Material pull animation |

- During the cold-launch spinner, the app bar is still visible with the correct title.
  Only the body shows the spinner.
- The **"Grant Access"** button must be non-tappable (`onPressed: null`) while loading —
  verify you cannot queue a second tap.

### How to verify it works

1. ✅ Cold-launch on a clean install → full-screen spinner with **"Loading health data…"**
   appears before the permission card.
2. ✅ Navigate to **Insights** tab → spinner shows **"Loading insights…"** briefly.
3. ✅ On the permission card, tap **Grant Access** → button becomes a spinner immediately
   and stays that way until the Health Connect sheet appears.
4. ✅ While the button spinner is visible, tap it again — nothing happens (disabled state).
5. ✅ On the data screen, pull down → `RefreshIndicator` arc appears, data reloads, then
   arc dismisses.
6. ✅ After a pull-to-refresh, data values update to current values (not stale).

---

## Scenario 3 — Permission Denied States

### What to test
Two sub-states: the user **denies** the Health Connect sheet (`denied`), and Health
Connect being **unavailable** on the device (`unavailable` / `error`).

### How to trigger — Denied

1. Launch the app on a fresh install (or after revoking permissions per Scenario 1).
2. When the permission card appears, tap **Grant Access**.
3. In the Health Connect sheet, tap **Don't allow** (or back out without granting).
4. The app receives `authorized == false` from `requestAuthorization()`, setting
   `_authState = HealthAuthorizationState.denied`.

### How to trigger — Unavailable

- Run on an Android 13 (API 33) or below emulator/device that does not have Health
  Connect installed separately. `isHealthConnectAvailable()` returns `false`.
- Alternatively, on a supported device, uninstall the Health Connect app via
  `adb shell pm uninstall -k --user 0 com.google.android.apps.healthdata` (re-install
  from Play Store to restore).

### What to look for — Denied

- A red-tinted card (`Colors.red[50]`) appears with:
  - A `block` icon (red, 32 px).
  - Title: **"Health Connect Access Denied"**
  - Body: **"You denied Health Connect access. Open Health Connect → App permissions and grant this app read access to Steps and Sleep."**
  - A **"Try Again"** button.
- No metric data is shown anywhere on screen.
- Tapping **Try Again** re-calls `_requestPermission()` and shows the Health Connect
  sheet again (not a dead button).

### What to look for — Unavailable

- An orange-tinted card (`Colors.orange[50]`) appears with:
  - A `warning` icon (orange, 32 px).
  - Title: **"Health Connect Unavailable"**
  - Body: **"Health Connect is unavailable on this device. On Android 13 and below, install it from the Play Store. You can also run with --dart-define=DEMO_MODE=true for sample data."**
  - An **"Install Health Connect"** button (only visible when `HealthConnectRepository`
    is the active repository — not in demo mode).
- Tapping **Install Health Connect** opens the Play Store or system install prompt.

### How to verify it works

1. ✅ Deny permission → red card appears with all three elements (icon, title, body).
2. ✅ The exact text **"Health Connect Access Denied"** is the card title.
3. ✅ The body text includes instructions to navigate to **Health Connect → App permissions**.
4. ✅ **Try Again** is tappable and re-shows the Health Connect system sheet.
5. ✅ Granting on the second attempt (via **Try Again**) dismisses the red card and loads
   data — no restart required.
6. ✅ On an API 33 device without Health Connect: orange card appears with **"Install
   Health Connect"** button.
7. ✅ In demo mode with unavailable state: orange card shows but the **"Install Health
   Connect"** button is absent (it only renders for `HealthConnectRepository`).
8. ✅ Pull-to-refresh on either card screen does not crash and re-checks auth state.

---

## Scenario 4 — Missing Data Gracefully

### What to test
Three sub-cases:
- **A.** Permission is granted but no step or sleep data exists at all.
- **B.** Steps present but sleep absent (or vice versa) — partial data.
- **C.** A runtime error during fetch (network issue, Health Connect crash).

### How to trigger — No data at all (Case A)

On a brand-new Health Connect profile with zero recorded data:
1. Grant permissions normally.
2. Ensure Health Connect Toolbox has no entries for today's steps or sleep.
3. The app calls `getTodaySteps()` → returns `0` or `null`; `getLast7DaysHealthData()`
   → all `sleepMinutes: null`, all `steps: null`.
4. `hasSteps` and `hasSleep` both resolve to `false` → `NoDataState` is shown.

To simulate programmatically:
- In `MockHealthRepository`, set `getTodaySteps()` to return `0` and `getLast7DaysHealthData()` to return a list where all `steps` and `sleepMinutes` are `null`.

### How to trigger — Partial data (Case B)

In Health Connect Toolbox:
- Add only a **sleep session** for last night (no steps at all), or
- Add only **steps** for today (no sleep session).

The app handles each metric independently:
- Missing steps → `MetricCard` for **Today's Steps** shows `–` with description
  **"No walking data recorded today"**.
- Missing sleep → `MetricCard` for **Sleep** shows `–` with description
  **"No sleep data recorded"**.

Note: previously, missing sleep was silently backfilled with 450 min of fake data —
this has been fixed. The card now correctly shows `–`.

### How to trigger — Fetch error (Case C)

1. Simulate a crash by temporarily modifying `HealthConnectRepository.getTodaySteps()`
   or `getLast7DaysHealthData()` to throw an exception, run, then revert.
2. Or use `MockHealthRepository(shouldFail: true)` which throws from
   `getLast7DaysHealthData()`.

### What to look for — No data (Case A)

- Screen shows `NoDataState` widget (centered layout):
  - `inbox` icon (grey, 64 px).
  - Title: **"No Health Data Yet"**
  - Body: **"Start moving to see your step count and sleep data here."**
  - A **"Try Again"** text button below.
- No metric cards are rendered — the empty state is fullscreen (within the scroll area).
- **Critically:** a step count of `0` is treated identically to `null` — it does not
  display as `"0 steps"`. Both trigger the empty state.

### What to look for — Partial data (Case B)

Metric cards are shown (at least one data point exists), but missing metrics display
gracefully inline:

| Metric | Value displayed | Description text |
|--------|----------------|-----------------|
| Steps present | e.g. `4,521 steps` | None |
| Steps absent/zero | `–` (em dash) | **"No walking data recorded today"** |
| Sleep present | e.g. `7 h 30m` | None |
| Sleep absent | `–` (em dash) | **"No sleep data recorded"** |

- The `–` value is large (`headlineSmall`, bold) — same size as a real value.
- The description text is smaller (`bodySmall`, `Colors.grey[700]`), clearly secondary.
- No red/error styling — `MetricCard.isError` remains `false` for missing-but-not-broken
  data.

### What to look for — Fetch error (Case C)

- `_hasError` is set to `true` in the `catch` block.
- `NoDataState` renders with:
  - Title: **"Error Loading Data"**
  - Body: **"Unable to fetch health data. Please try again."**
  - **"Try Again"** button.
- Tapping **Try Again** calls `_refresh()` which re-runs `_loadData()` — `_hasError`
  resets on re-entry (note: currently `_hasError` is only set to `true`, never reset
  to `false` before a retry — confirm retry actually re-renders on success).

### Insights screen — missing data

The Insights screen has an additional threshold check: it requires at least one day
with non-null steps across the 7-day window.

| State | What you see |
|-------|-------------|
| Auth not granted | `NoDataState` with title **"Health Connect Access Required"** or **"Health Connect Access Denied"** |
| All days have `steps: null` | `NoDataState` — **"Not Enough Data"** / **"We need 7 days of data to show insights. Keep moving!"** |
| Error | `NoDataState` — **"Error Loading Insights"** / **"Unable to fetch insight data. Please try again."** |
| Partial sleep only, no steps | Same **"Not Enough Data"** state (sleep alone is not sufficient for Insights) |

### How to verify it works

1. ✅ Fresh account, no Health Connect data → `NoDataState` with **"No Health Data Yet"**
   on Dashboard. NOT metric cards showing `0`.
2. ✅ Step count of exactly `0` from Health Connect → treated the same as null, shows `–`
   with **"No walking data recorded today"**. Does NOT show `"0 steps"`.
3. ✅ Sleep session added in Toolbox, no steps → Dashboard shows Sleep metric card with
   real value AND Steps card shows `–` / **"No walking data recorded today"**.
4. ✅ Steps recorded today, no sleep session → Sleep card shows `–` / **"No sleep data
   recorded"**. Sleep card does NOT show `"7 h 30m"` (the old hardcoded fallback).
5. ✅ Tap **Try Again** on any `NoDataState` — spinner reappears, fetch re-runs.
6. ✅ Force an error state (use `MockHealthRepository(shouldFail: true)`) → red-free
   `NoDataState` with **"Error Loading Data"** and **"Try Again"**.
7. ✅ Navigate to Insights tab with only sleep data (no steps) → **"Not Enough Data"**
   message, no averages shown.
8. ✅ After adding steps in Health Connect Toolbox and pulling to refresh → real data
   replaces all `–` placeholders.

---

## Quick Regression Checklist

Run this after any change to `health_connect_repository.dart`, `dashboard_screen.dart`,
or `insights_screen.dart`.

- [ ] Cold launch → loading spinner with correct message appears before any content
- [ ] First-time permission card appears on fresh install
- [ ] Grant Access button disables while permission sheet is pending
- [ ] Granting permission loads data without requiring a restart
- [ ] Denying permission shows red card with Try Again
- [ ] Try Again from denied state re-shows the Health Connect sheet
- [ ] Unavailable state (API ≤ 33 / HC uninstalled) shows orange card + Install button
- [ ] No data → `NoDataState` ("No Health Data Yet"), not metric cards with `0`
- [ ] Steps = 0 → `–` + "No walking data recorded today", not `"0 steps"`
- [ ] Sleep missing → `–` + "No sleep data recorded", NOT `"7 h 30m"` sample fallback
- [ ] Partial data → only present metrics show real values, absent ones show `–`
- [ ] Pull-to-refresh works on every screen state (permission, denied, data, no-data)
- [ ] Demo mode banner appears on all screens when launched with `DEMO_MODE=true`
- [ ] Insights "Not Enough Data" shown when steps are all null across 7 days
