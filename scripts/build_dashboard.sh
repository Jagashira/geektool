#!/bin/zsh
set -euo pipefail

root=${0:A:h:h}
bundle="${1:-$root/build/Desk Status.app}"
contents="$bundle/Contents"
mkdir -p "$contents/MacOS" "$contents/Resources"
xcrun swiftc "$root/dashboard/main.swift" -o "$contents/MacOS/DeskStatus"
cp "$root/geeklets/sys.sh" "$root/geeklets/weather.sh" "$contents/Resources/"
cp "$root/geeklets/clock.html" "$root/geeklets/calendar.html" "$contents/Resources/"
cp "$root/dashboard/Info.plist" "$contents/Info.plist"
printf '%s\n' "$bundle"
