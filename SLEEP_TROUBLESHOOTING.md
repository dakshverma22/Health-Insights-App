# Sleep Data Troubleshooting Guide

Steps show up but sleep doesn't. This guide works through every layer — Health Connect,
permissions, data format, and app logic — in order of likelihood.

---

## Step 1 — Confirm the data actually exists in Health Connect

Before debugging the app, verify Health Connect received the import.

1. Open the **Health Connect** app on your device.
2. Tap **Browse** (bottom nav) → **Sleep**.
3. You should see individual sleep sessions listed with a start time, end time, and
   duration.

**If no sessions appear here:** The import did not succeed. The app cannot show data
that Health Connect never stored. Re-import using Health Connect Toolbox and check
for any error message during the import step before continuing.

**If sessions appear here but not in the app:** Continue to Step 2.

---

## Step 2 — Check that Sleep permission is specifically granted to this app

This is the most common cause. Health Connect manages permissions per data type, so
it is entirely possible for an app to have Steps access but not Sleep access.

1. Open **Health Connect** → tap the menu (three lines, top-left) → **App permissions**.
2. Find **Health Insights** in the list and tap it.
3. You will see a list of data types. Check that **Sleep** shows **Allowed**, not
   **Not allowed**.

   If Sleep says **Not allowed** while Steps says **Allowed**, that is your problem.

4. Tap **Sleep** and switch it to **Allow**.
5. Return to the app and pull down to refresh the Dashboard.

**Why this happens:** The app requests both `STEPS` and `SLEEP_ASLEEP` in a single
authorization call. Health Connect lets users approve them individually. If the
permission sheet was dismissed or the Sleep toggle was left off, the app receives a
partial grant with no error — steps work and sleep silently returns nothing.

---

## Step 3 — Check the sleep session type in Health Connect Toolbox

The app reads only `SLEEP_ASLEEP` records. Health Connect has multiple sleep stage
types and not all of them count.

When adding data in Health Connect Toolbox:

| Type selected | Does the app see it? |
|--------------|---------------------|
| **Asleep** (or SLEEP_ASLEEP) | ✅ Yes |
| Awake | ❌ No |
| Light sleep | ❌ No |
| Deep sleep | ❌ No |
| REM | ❌ No |
| In bed | ❌ No |

Only records stored as **Asleep** are summed up. All other sleep stage types are
ignored. Make sure you selected **Asleep** (not "In Bed" or a specific stage) when
adding the session in Health Connect Toolbox.

---

## Step 4 — Check the timestamp of the sleep session

The app looks back exactly **7 calendar days** from today, using midnight as the
day boundary. Any session older than that window is invisible to the app regardless
of what Health Connect holds.

**Date range the app queries:**
- Start: midnight of the day 6 days ago (local time)
- End: right now

**The date a session is assigned to is its `dateFrom` (start time), not its end
time.** A session that starts at 11 PM on Tuesday and ends at 7 AM on Wednesday is
counted on Tuesday, not Wednesday.

Things to check in Health Connect Toolbox:

- The session start date is within the last 7 days.
- The session start time is **before** the end time (reversed timestamps return 0 or
  negative minutes, which the app discards).
- The session is not dated in the future.
- The timezone on the device when you imported matches your current timezone. A session
  entered as `10 PM UTC` on a device set to UTC+5:30 will appear at `3:30 AM` local
  time — which may shift the calendar day.

---

## Step 5 — Check that the session has a non-zero duration

The app calculates sleep duration as:

```
minutes = session.endTime − session.startTime
```

If those two timestamps are the same, or the difference rounds to zero minutes, the
record is stored as `null` (not zero) and the Sleep card shows `–` with "No sleep
data recorded."

In Health Connect Toolbox, confirm:
- Start time and end time are different.
- The difference is at least 1 minute.
- A typical night (e.g. 11 PM – 7 AM) should yield 480 minutes. You would see `8 h`
  on the Sleep card.

---

## Step 6 — Force a data refresh in the app

The app does not cache data between sessions, but the `_authState` field is cached
in memory for the lifetime of the app process. If you granted Sleep permission after
the app was already open, the app may still be operating with a stale auth state.

**To properly force a refresh:**

1. Pull down on the Dashboard screen to trigger a full `_loadData()` call. This
   re-fetches from Health Connect — it does not use any local cache.
2. If pulling to refresh does not change anything, force-stop the app:
   - **Settings → Apps → Health Insights → Force Stop**
   - Relaunch the app. This clears the in-memory `_authState` and forces
     `getAuthorizationState()` to query Health Connect fresh.
3. If you recently changed permissions in Health Connect, always force-stop and
   relaunch — a pull-to-refresh alone does not re-evaluate permissions.

---

## Step 7 — Read the debug logs

The app logs every step of the sleep fetch. These logs will tell you exactly where
it stops.

Connect your device via USB and run:

```
adb logcat -s flutter
```

Then open the app. Look for lines tagged `[HealthFetch]`. A successful sleep fetch
looks like this:

```
[HealthFetch] Fetching sleep data from 2026-06-15 00:00:00.000 to 2026-06-22 14:30:00.000.
[HealthFetch] Fetched 3 sleep records.
[HealthFetch] Sleep summaries: 2026-06-15:0, 2026-06-16:0, ..., 2026-06-22:480
```

A failed or empty fetch looks like this:

```
[HealthFetch] Fetched 0 sleep records.
[HealthFetch] Sleep summaries: 2026-06-15:0, 2026-06-16:0, 2026-06-17:0, ...
```

Zero records means either Health Connect returned nothing (permission denied or no
data in the queried window) or the import did not complete. The summary values show
minutes per day — a `0` means that day has no data.

Also check the merged output from `[HealthFetch] Merged summaries:` — this is the
final combined steps+sleep data the Dashboard actually reads from. If sleep is `null`
for all days here, the Sleep card will show `–`.

---

## Step 8 — Re-grant permissions from scratch

If permissions look correct in Health Connect but sleep still does not appear,
revoke and re-grant them:

1. **Health Connect → App permissions → Health Insights → Remove all permissions**.
2. Force-stop the app (**Settings → Apps → Health Insights → Force Stop**).
3. Relaunch the app.
4. Tap **Grant Access** on the permission card.
5. In the Health Connect sheet, explicitly confirm that **both Steps and Sleep** are
   checked before tapping Allow.

This resets the authorization state from `granted` all the way back to `notRequested`,
forcing a clean re-evaluation.

---

## Step 9 — What to collect if sleep still does not appear

If you have worked through all steps above and sleep data is still missing, gather
the following before reporting the issue:

| Item | How to get it |
|------|--------------|
| Full `[HealthFetch]` log output | `adb logcat -s flutter` during a fresh app launch |
| Health Connect app version | Health Connect → Settings (gear icon) → About |
| Android version and device model | Settings → About phone |
| Number of sleep records visible in Health Connect | Health Connect → Browse → Sleep (count the sessions) |
| Exact session start/end times of an imported session | Tap a session in Health Connect → note the times shown |
| Whether sleep type was **Asleep** or another stage | Toolbox import settings when the session was created |

Include a screenshot of:
- Health Connect → App permissions → Health Insights (showing each data type and
  its allowed/not allowed status)
- The Sleep card on the Dashboard (showing `–` or any value)
- The full `[HealthFetch] Merged summaries:` log line

File the report at the project's issue tracker with the above attached.

---

## Quick diagnosis flowchart

```
Sleep card shows "–" or "No sleep data recorded"
│
├─ Does Health Connect → Browse → Sleep show any sessions?
│   └─ No → Re-import using Toolbox, select type = Asleep  [Step 1, 3]
│
├─ Is Sleep permission set to Allowed in Health Connect → App permissions?
│   └─ No → Enable it, force-stop app, relaunch           [Step 2]
│
├─ Was the session type Asleep (not In Bed / Light / Deep / REM)?
│   └─ No → Re-add using correct type                      [Step 3]
│
├─ Is the session dated within the last 7 days?
│   └─ No → Add a session from today or this week          [Step 4]
│
├─ Does the session have a non-zero duration?
│   └─ No → Fix start/end times in Toolbox                 [Step 5]
│
├─ Did you try force-stopping and relaunching after any change?
│   └─ No → Do that now                                    [Step 6]
│
└─ Run adb logcat, check [HealthFetch] Fetched N sleep records
    └─ N = 0 → permission or date window problem           [Step 7]
    └─ N > 0 but still no display → duration calculation   [Step 5, 7]
```
