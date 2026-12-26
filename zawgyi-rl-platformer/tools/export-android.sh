#!/bin/sh
# Inject the Android release password from ~/.android/zawgyi-release.password
# into export_presets.cfg for one export, then restore the file.
# Usage: sh tools/export-android.sh <godot-binary> [preset-name]
set -eu
GODOT_BIN=${1:?usage: export-android.sh <godot-binary> [preset-name]}
PRESET_NAME=${2:-Android}
cd "$(dirname "$0")/.."
PRESET=godot-game/export_presets.cfg
PASSFILE="$HOME/.android/zawgyi-release.password"
if [ ! -f "$PASSFILE" ]; then
	echo "Missing $PASSFILE (see README: Android signing)." >&2
	exit 1
fi
BACKUP=$(mktemp)
cp "$PRESET" "$BACKUP"
trap 'cp "$BACKUP" "$PRESET"; rm -f "$BACKUP"' EXIT INT TERM
PASS=$(tr -d '\r\n' < "$PASSFILE")
if [ -n "$PASS" ]; then
	PASS="$PASS" perl -i -pe 's/^keystore\/release_password=.*/keystore\/release_password="$ENV{PASS}"/' "$PRESET"
fi
"$GODOT_BIN" --headless --path godot-game --export-release "$PRESET_NAME"
