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
for name in resolution scaling layout; do
  printf '#!/bin/bash\necho "%s $*" >>"$HOME/reverts"\n' "$name" > "$work/bin/omarchy-hyprland-monitor-$name"
done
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
timeout 10 qs -p "$work/config" --no-color >"$work/result" 2>&1 || { cat "$work/result"; exit 1; }
cat "$work/result"
grep -q "qml: final" "$work/result"
diff "$work/reverts" - <<'WANT'
resolution --monitor HEADLESS-1 1920x1080@60.00
scaling --monitor HEADLESS-1 1.25
layout HEADLESS-1=0x0 DP-9=1536x144
WANT
if [[ ${LATE:-0} == 1 ]]; then
  [[ $(cat "$work/rescans") == "shell rescanPlugins" ]]
else
  [[ ! -e "$work/rescans" ]]
fi
! grep -Eq "WARN (qml|scene)|TypeError|ReferenceError|Failed to load configuration" "$work/result"
