#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
echo "$work"
export HOME="$work" XDG_RUNTIME_DIR="$work" XDG_CACHE_HOME="$work" XDG_STATE_HOME="$work/state"
unset HYPRLAND_INSTANCE_SIGNATURE DBUS_SESSION_BUS_ADDRESS WAYLAND_DISPLAY DISPLAY SWAYSOCK
export WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 QT_QUICK_BACKEND=software
mkdir "$work/config" "$work/bin"
for item in "${OMARCHY_PATH:-/usr/share/omarchy}"/shell/*; do
  [[ ${item##*/} == shell.qml ]] || ln -s "$item" "$work/config/"
done
ln -s "$PWD" "$work/config/plugin"
cp tests/Bar.qml "$work/config/shell.qml"
for name in omarchy-monitor-state omarchy-network-status omarchy-network-band omarchy-agent-usage-update omarchy-agent-account-list omarchy-audio-sink-availability omarchy-bar hyprctl; do ln -s /usr/bin/true "$work/bin/$name"; done
cat > "$work/bin/omarchy-shell" <<'STUB'
#!/bin/bash
echo "$*" >>"$HOME/rescans"
STUB
# Both only write down how they were called.
for name in plugin-disable notification-send; do
  printf '#!/bin/bash\necho "%s $*" >>"$HOME/farewell"\n' "$name" > "$work/bin/omarchy-$name"
  chmod +x "$work/bin/omarchy-$name"
done
for name in resolution scaling layout; do
  printf '#!/bin/bash\necho "%s $*" >>"$HOME/reverts"\n' "$name" > "$work/bin/omarchy-hyprland-monitor-$name"
done
if [[ ${REVERT:-0} == 1 ]]; then
  mkdir -p "$work/.config/omarchy"
  echo en >"$work/.config/omarchy/language"
  rm "$work/bin/omarchy-monitor-state"
  echo 180.08 >"$work/rate"
  cat > "$work/bin/omarchy-monitor-state" <<'STUB'
#!/bin/bash
printf '50\n\nDP-1\n\n\nDP-1\n1.25\n'
printf '[{"name":"DP-1","enabled":true,"focused":true,"width":2560,"height":1440,"x":0,"y":0,"scale":1.25,"transform":0,"mirrorOf":"none","refreshRate":%s,"availableModes":["2560x1440@60.00Hz","2560x1440@120.00Hz","2560x1440@180.08Hz"]}]\noff\n' "$(cat "$HOME/rate")"
STUB
  printf '#!/bin/bash\nsleep .2\necho "${3#*@}" >"$HOME/rate"\n' >"$work/bin/omarchy-hyprland-monitor-resolution"
  chmod +x "$work/bin/omarchy-monitor-state"
fi
# Weather without a network: a saved place and one canned answer.
mkdir -p "$work/.local/state/omarchy/settings"
echo '{"name":"Prague","latitude":50.09,"longitude":14.42,"country":"CZ"}' >"$work/.local/state/omarchy/settings/weather.json"
cat > "$work/bin/curl" <<'STUB'
#!/bin/bash
[[ ${*: -1} == *v1/forecast* ]] || exit 0
echo '{"current":{"time":"2026-12-24T17:30","temperature_2m":7.6,"apparent_temperature":5,"relative_humidity_2m":80,"wind_speed_10m":9,"weather_code":1,"is_day":0},
"hourly":{"time":["2026-12-24T17:00","2026-12-24T18:00"],"temperature_2m":[7,6],"precipitation_probability":[0,60],"weather_code":[1,61],"is_day":[0,0]},
"daily":{"time":["2026-12-24"],"temperature_2m_max":[9],"temperature_2m_min":[4],"weather_code":[61]}}'
STUB
chmod +x "$work/bin/curl"
chmod +x "$work/bin/"omarchy-{shell,hyprland-monitor-{resolution,scaling,layout}}
export PATH="$work/bin:$PATH"
echo 'output * bg #101010 solid_color' >"$work/sway"
sway -c "$work/sway" >"$work/log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
sleep .5
export WAYLAND_DISPLAY=$(basename "$(find "$work" -name 'wayland-*' -type s|head -1)")
test -n "$WAYLAND_DISPLAY" || { cat "$work/log"; exit 1; }
if [[ -n ${SHOTS:-} ]]; then
  (sleep 1.07; grim "$SHOTS/bar.png"; sleep 1.10; grim "$SHOTS/panel.png"; for i in {1..14}; do sleep .25; grim "$SHOTS/step-$i.png" || break; done) &
fi
timeout 15 qs -p "$work/config" --no-color >"$work/result" 2>&1 || { cat "$work/result"; exit 1; }
cat "$work/result"
grep -q "qml: final" "$work/result"
[[ ${REVERT:-0} == 1 ]] || diff "$work/reverts" - <<'WANT'
resolution --monitor HEADLESS-1 1920x1080@60.00
scaling --monitor HEADLESS-1 1.25
layout HEADLESS-1=0x0 DP-9=1536x144
WANT
if [[ ${REVERT:-0} != 1 ]]; then
  [[ $(head -1 "$work/farewell") == "plugin-disable foxems.relay" ]]
  [[ $(tail -1 "$work/farewell") == notification-send*"--action "*" omarchy-plugin-enable foxems.relay" ]]
fi
if [[ ${LATE:-0} == 1 ]]; then
  [[ $(cat "$work/rescans") == "shell rescanPlugins" ]]
else
  [[ ! -e "$work/rescans" ]]
fi
! grep -Eq "WARN (qml|scene)|TypeError|ReferenceError|Failed to load configuration" "$work/result"
