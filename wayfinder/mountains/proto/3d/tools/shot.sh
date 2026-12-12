#!/bin/sh
# usage: tools/shot.sh <page.html?query> <out.png> [WxH]   (headless Edge, own temp profile)
D=$(cd "$(dirname "$0")/.." && pwd -W)
P="${TMP:-/tmp}/kin-edgeprof"
rm -f "$2"
"/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" --headless=new --user-data-dir="$P" \
  --enable-unsafe-swiftshader --hide-scrollbars --window-size="${3:-1300,700}" --virtual-time-budget=20000 \
  --screenshot="$2" "file:///$D/$1" 2>/dev/null
# Edge's launcher returns before the shot is written: wait for the file (max 60 s)
i=0; until [ -s "$2" ] || [ $i -ge 60 ]; do sleep 1; i=$((i+1)); done; sleep 1
