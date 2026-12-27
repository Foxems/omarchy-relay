#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export SHOTS="$(mktemp -d)"
export XDG_CONFIG_HOME="$SHOTS/config"
mkdir -p "$XDG_CONFIG_HOME/omarchy"
echo en > "$XDG_CONFIG_HOME/omarchy/language"
QT_SCALE_FACTOR=2 bash tests/render.sh
for panel in home settings bluetooth audio media network monitor agents tokens accounts connections layout devices manage weather location clock cities globe; do
  magick "$SHOTS/$panel.png" -define webp:lossless=true "assets/$panel.webp"
done
rsvg-convert assets/hero.svg | magick png:- -define webp:lossless=true assets/hero.webp
magick montage "$SHOTS"/{home,weather,media}.png -tile 3x1 -geometry +26+42 \
  -background '#101011' miff:- | magick miff:- -resize 2100x -quality 94 preview.webp
