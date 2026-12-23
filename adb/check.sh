#!/bin/bash
# Checks that the finished adb runs on a Mac without any other installed tool.
set -euo pipefail

adb="$1/adb"
file "$adb" | grep -q arm64
otool -L "$adb"
if otool -L "$adb" | tail -n +2 | grep -vE '^\s+(/usr/lib/|/System/Library/)'; then
  echo "adb needs libraries that a plain Mac does not have" >&2
  exit 1
fi
vtool -show-build "$adb" | grep -E 'minos +12\.0'
[ "$(ls "$1/licences" | wc -l)" -gt 8 ]

export HOME ANDROID_ADB_SERVER_PORT=5099
HOME=$(mktemp -d)
"$adb" version
"$adb" start-server
"$adb" devices | grep -q "List of devices attached"
"$adb" kill-server
