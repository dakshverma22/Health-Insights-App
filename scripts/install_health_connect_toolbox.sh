#!/usr/bin/env bash
# Installs Health Connect Toolbox on a connected Android emulator/device.
# Toolbox is used to insert sample steps/sleep data for testing.

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TOOLS_DIR="$ROOT/tools"
ZIP="$TOOLS_DIR/health-connect-toolbox.zip"
ADB="${ANDROID_HOME:-$HOME/Library/Android/sdk}/platform-tools/adb"

if [[ ! -x "$ADB" ]]; then
  echo "adb not found. Set ANDROID_HOME or install Android SDK platform-tools."
  exit 1
fi

DEVICE=$("$ADB" devices | awk 'NR>1 && $2=="device" {print $1; exit}')
if [[ -z "$DEVICE" ]]; then
  echo "No Android device/emulator connected. Start an emulator first."
  exit 1
fi

API=$("$ADB" shell getprop ro.build.version.sdk | tr -d '\r')
echo "Connected: $DEVICE (API $API)"

mkdir -p "$TOOLS_DIR"
if [[ ! -f "$ZIP" ]]; then
  echo "Downloading Health Connect Toolbox..."
  curl -L -o "$ZIP" "https://goo.gle/health-connect-toolbox"
fi

APK=$(unzip -Z1 "$ZIP" '*.apk' | grep -v __MACOSX | head -1)
unzip -o -j "$ZIP" "$APK" -d "$TOOLS_DIR"

echo "Installing $APK..."
"$ADB" install -r "$TOOLS_DIR/$(basename "$APK")"

echo "Launching Health Connect Toolbox..."
"$ADB" shell monkey -p androidx.health.connect.client.devtool -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1 || true

cat <<EOF

Done.

Next steps on the emulator:
1. Open Health Insights app → tap "Grant Access" → allow Steps + Sleep.
2. In Health Connect Toolbox → Insert Health Record → Steps (today).
3. In Health Connect Toolbox → Insert Health Record → Sleep (last night).
4. Pull to refresh in Health Insights.

Open Health Connect permissions:
  $ADB shell am start -a android.health.connect.action.MANAGE_HEALTH_PERMISSIONS

Note: On Android 14+ (API 34+), Health Connect is built into the system.
You do NOT need to install it from the Play Store.
EOF
