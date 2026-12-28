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
# The real world clock supplies the data. Only its own popup window needs a
# compositor, so an empty stand-in replaces that one type.
rm "$work/Ui"
mkdir "$work/Ui"
ln -s "${OMARCHY_PATH:-/usr/share/omarchy}"/shell/Ui/* "$work/Ui/"
rm "$work/Ui/KeyboardPanel.qml"
cat > "$work/Ui/KeyboardPanel.qml" <<'STUB'
import QtQuick
Item {
  property var anchorItem
  property var owner
  property var bar
  property bool open
  property var focusTarget
  property real contentWidth
  property real contentHeight
  property Component content
  readonly property Item loadedContent: null
  readonly property real loadedContentHeight: 0
  function fittedContentWidth(w) { return w; }
  function fittedContentHeight(h) { return h; }
  function ensureContent() { return null; }
}
STUB
# Offline weather for the world clock, on a computer that lives in Prague.
mkdir "$work/bin"
cat > "$work/bin/curl" <<'STUB'
#!/bin/bash
[[ ${*: -1} == *v1/forecast* ]] && echo '[{"current":{"temperature_2m":7.5,"weather_code":2}},{"current":{"temperature_2m":24.1,"weather_code":0}},{"current":{"temperature_2m":5.2,"weather_code":61}},{"current":{"temperature_2m":17.6,"weather_code":1}},{"current":{"temperature_2m":-2.3,"weather_code":71}}]'
STUB
chmod +x "$work/bin/curl"
export PATH="$work/bin:$PATH" TZ=Europe/Prague OMARCHY_PATH="${OMARCHY_PATH:-/usr/share/omarchy}"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software XDG_RUNTIME_DIR="$work" XDG_CACHE_HOME="$work" QT_SCALE_FACTOR=${QT_SCALE_FACTOR:-1}
# Two independent halves, side by side.
FIRST=0 LAST=12 timeout 20 qs -p "$work" --no-color >"$work/one" 2>&1 & one=$!
FIRST=13 timeout 20 qs -p "$work" --no-color >"$work/two" 2>&1 & two=$!
status=0
wait "$one" || status=$?
wait "$two" || status=$?
cat "$work/one" "$work/two" | tee "$work/result"
[[ $status == 0 ]]
for panel in home settings bluetooth audio media network monitor agents tokens accounts connections layout devices manage weather location clock cities globe; do
  test -s "$SHOTS/$panel.png"
done
for part in home music arrangement skies clocks; do grep -q "$part ok" "$work/result"; done
! grep -Eq 'WARN (qml|scene)|TypeError|ReferenceError|Error:|Failed to load configuration' "$work/result"
