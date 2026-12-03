#!/usr/bin/env bash
set -euo pipefail

action=${1:-}
if (($# == 0)); then
  actions=(region-copy region-save region-annotate screen-copy screen-save screen-annotate)
  entries=(
    '<span foreground="#6de5d5">󰆞  REGION</span>&#10;<b>Copy to clipboard</b>&#10;<span foreground="#a4b4c1">Shift+Print</span>'
    '<span foreground="#6de5d5">󰆞  REGION</span>&#10;<b>Save to disk</b>&#10;<span foreground="#a4b4c1">Ctrl+Shift+Print</span>'
    '<span foreground="#6de5d5">󰆞  REGION</span>&#10;<b>Annotate region</b>&#10;<span foreground="#a4b4c1">Open in Satty</span>'
    '<span foreground="#ffca86">󰍹  SCREEN</span>&#10;<b>Copy to clipboard</b>&#10;<span foreground="#a4b4c1">Print</span>'
    '<span foreground="#ffca86">󰍹  SCREEN</span>&#10;<b>Save to disk</b>&#10;<span foreground="#a4b4c1">Ctrl+Print</span>'
    '<span foreground="#ffca86">󰍹  SCREEN</span>&#10;<b>Annotate screen</b>&#10;<span foreground="#a4b4c1">Open in Satty</span>'
  )
  index=$(printf '%s\n' "${entries[@]}" | rofi -dmenu -no-config \
    -no-custom -markup-rows -eh 3 -format i \
    -theme "${XDG_CONFIG_HOME:-$HOME/.config}/rofi/screenshot.rasi") || exit 0
  action=${actions[index]}
fi

case $action in
  region-copy|region-save|region-annotate|screen-copy|screen-save|screen-annotate) ;;
  *) printf 'Usage: %s [{region,screen}-{copy,save,annotate}]\n' "${0##*/}" >&2; exit 2 ;;
esac

if [[ $action == region-* ]]; then
  geometry=$(slurp) || exit 0
  capture=(-g "$geometry")
else
  output=$(niri msg -j focused-output | jq -er '.name')
  capture=(-o "$output")
fi

if [[ $action == *-annotate ]]; then
  satty_args=(-f -)
  if [[ $action == region-annotate ]]; then
    # Satty 0.23.0 can crash when a small crop opens at 5× zoom (Satty #848).
    satty_args+=(--input-scale 1)
  fi
  grim "${capture[@]}" - | satty "${satty_args[@]}"
  exit 0
fi

if [[ $action == *-save ]]; then
  directory="$HOME/Pictures/screenshots"
  mkdir -p -- "$directory"
  image=$(mktemp --suffix=.png "$directory/screenshot-$(date +%Y%m%d-%H%M%S)-XXXXXX")
else
  image=$(mktemp)
fi
trap 'rm -f -- "$image"' EXIT

grim "${capture[@]}" "$image"
if [[ $action == *-save ]]; then
  trap - EXIT
  notify-send 'Screenshot saved' "$image"
else
  wl-copy --type image/png < "$image"
  notify-send 'Screenshot copied' 'PNG is ready to paste.'
fi
