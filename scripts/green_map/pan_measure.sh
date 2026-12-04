#!/usr/bin/env bash
# T-024 (from the D-002 prototype): pan the map with 20 adb swipes, then print the Android frame summary.
# Run: bash scripts/green_map/pan_measure.sh <package> [device serial]   (the app must be open on the map)
# Example: bash scripts/green_map/pan_measure.sh com.example.summit_tracker
set -euo pipefail
if [ $# -lt 1 ]; then
  echo "usage: $0 <package> [device serial]" >&2
  exit 2
fi
PKG=$1
ADB=(adb)
if [ $# -ge 2 ]; then ADB=(adb -s "$2"); fi
"${ADB[@]}" shell dumpsys gfxinfo "$PKG" reset >/dev/null
for _ in $(seq 1 10); do
  "${ADB[@]}" shell input swipe 300 1400 900 1200 400
  "${ADB[@]}" shell input swipe 900 1200 300 1400 400
done
"${ADB[@]}" shell dumpsys gfxinfo "$PKG" | grep -E "Total frames|Janky|percentile|Number Slow"
