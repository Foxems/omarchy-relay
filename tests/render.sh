#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
export SHOTS=${SHOTS:-$work}
echo "$SHOTS"
mkdir "$work/plugin"
cp -r *.qml *.js i18n "$work/plugin"
for item in "${OMARCHY_PATH:-/usr/share/omarchy}"/shell/*; do
  [[ ${item##*/} == shell.qml ]] || ln -s "$item" "$work/"
done
cp tests/Preview.qml "$work/shell.qml"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software XDG_RUNTIME_DIR="$work" XDG_CACHE_HOME="$work" QT_SCALE_FACTOR=${QT_SCALE_FACTOR:-1}
timeout 15 qs -p "$work" --no-color 2>&1 | tee "$work/result"
for panel in relay bluetooth audio media network monitor agents tokens accounts connections layout devices manage; do
  test -s "$SHOTS/$panel.png"
done
grep -q "arrangement ok" "$work/result"
! grep -Eq 'WARN (qml|scene)|TypeError|ReferenceError|Error:|Failed to load configuration' "$work/result"
