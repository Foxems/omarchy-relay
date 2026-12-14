#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
export SHOTS=${SHOTS:-$work}
echo "$SHOTS"
mkdir "$work/plugin"
cp -r *.qml i18n "$work/plugin"
for item in "${OMARCHY_PATH:-/usr/share/omarchy}"/shell/*; do
  [[ ${item##*/} == shell.qml ]] || ln -s "$item" "$work/"
done
cp tests/Preview.qml "$work/shell.qml"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software XDG_RUNTIME_DIR="$work" XDG_CACHE_HOME="$work" QT_SCALE_FACTOR=${QT_SCALE_FACTOR:-1}
timeout 10 qs -p "$work" --no-color
