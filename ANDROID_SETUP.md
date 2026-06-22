# Android setup (Health Connect)

Your emulator is **Android 17 (API 37)** — Health Connect is **already built in**. You do not need to install the Health Connect app from the Play Store.

## 1. Run the app

```bash
flutter run
```

For sample data without permissions:

```bash
flutter run --dart-define=DEMO_MODE=true
```

## 2. Install Health Connect Toolbox (test data)

The Toolbox lets you insert steps and sleep records into Health Connect.

```bash
chmod +x scripts/install_health_connect_toolbox.sh
./scripts/install_health_connect_toolbox.sh
```

Or manually:

```bash
~/Library/Android/sdk/platform-tools/adb install -r tools/HealthConnectToolbox-2_3_3.apk
```

## 3. Grant permissions

1. Open **Health Insights** on the emulator.
2. Tap **Grant Access**.
3. Allow **Steps** and **Sleep** in the Health Connect permission screen.

Open Health Connect settings anytime:

```bash
~/Library/Android/sdk/platform-tools/adb shell am start -a android.health.connect.action.MANAGE_HEALTH_PERMISSIONS
```

## 4. Add sample health data

In **Health Connect Toolbox** on the emulator:

1. **Insert Health Record** → **Steps** → enter e.g. `8500` → set time to today → **Save**
2. **Insert Health Record** → **Sleep** → enter duration e.g. 7.5 hours → **Save**
3. Return to Health Insights and **pull to refresh**

## Troubleshooting

| Issue | Fix |
|---|---|
| Build fails on minSdk | Already set to 26 in `android/app/build.gradle.kts` |
| "Health Connect unavailable" | Use API 28+ emulator with Google Play; on API 34+ it's built-in |
| Steps show 0 | Grant **Activity recognition** when prompted; insert steps via Toolbox |
| No sleep data | Insert sleep via Toolbox; app falls back to sample sleep if missing |
| Play Store Health Connect | Only needed on **Android 13 and below** (API 33) |

## adb not in PATH

Use the full path:

```bash
export PATH="$HOME/Library/Android/sdk/platform-tools:$PATH"
```
