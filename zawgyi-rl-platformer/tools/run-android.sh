#!/bin/sh
# make a: install + launch Zawgyi on a physical phone via adb, or boot an emulator if none is connected.
set -eu
cd "$(dirname "$0")/.."
SDK="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
ADB="$SDK/platform-tools/adb"
EMULATOR="$SDK/emulator/emulator"
AVD="${AVD:-Medium_Phone_API_36.1}"
APK="builds/Android/Zawgyi.apk"
PKG="org.himavanta.zawgyi"
"$ADB" start-server >/dev/null 2>&1 || true
phone=$("$ADB" devices | awk '$2=="device" && $1 !~ /:/ {print $1; exit}')
if [ -n "$phone" ]; then
  echo "Physical device found: $phone"
  TARGET="$phone"
else
  echo "No physical device connected; starting emulator $AVD..."
  "$EMULATOR" -avd "$AVD" -no-snapshot-save >/dev/null 2>&1 &
  "$ADB" wait-for-device
  i=0; while [ "$($ADB shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" != "1" ]; do
    i=$((i+1)); [ "$i" -gt 120 ] && { echo "Emulator did not finish booting within 120s." >&2; exit 1; }
    sleep 2
  done
  TARGET=$("$ADB" devices | awk '$2=="device" {print $1; exit}')
fi
if [ ! -f "$APK" ] || [ godot-game/project.godot -nt "$APK" ]; then
  echo "Building APK..."
  make --no-print-directory apk
fi
echo "Installing $APK on $TARGET..."
"$ADB" -s "$TARGET" install -r "$APK"
"$ADB" -s "$TARGET" shell am start -n "$PKG/org.godotengine.godot.GodotApp" >/dev/null 2>&1 || \
  "$ADB" -s "$TARGET" shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null
echo "Launched $PKG on $TARGET."
