#!/bin/sh
set -eu

binary=${1:-bin/swanium-crystal}
title='Swanium Crystal SDL2 smoke test'
state_root=$(mktemp -d "${TMPDIR:-/tmp}/swanium-keyboard.XXXXXX")
export XDG_STATE_HOME=$state_root
pid=
cleanup() {
  [ -z "$pid" ] || kill "$pid" 2>/dev/null || true
  rm -rf "$state_root"
}
trap cleanup EXIT INT TERM

SWANIUM_EXPECT_KEYBOARD_SMOKE=1 "$binary" --sdl-smoke &
pid=$!

attempt=0
top_level=
game_window=
while [ "$attempt" -lt 100 ]; do
  # SDL_CreateWindowFrom gives its X11 child the GTK title as well. Identify
  # both windows explicitly and inject into the SDL child, rather than relying
  # on which title match xdotool focuses first.
  for candidate in $(xdotool search --name "^$title$" 2>/dev/null || true); do
    if xprop -id "$candidate" WM_STATE 2>/dev/null | grep -q 'window state:'; then
      top_level=$candidate
    else
      game_window=$candidate
    fi
  done
  [ -n "$top_level" ] && [ -n "$game_window" ] && break
  attempt=$((attempt + 1))
  sleep 0.01
done

if [ -z "$top_level" ] || [ -z "$game_window" ]; then
  echo "keyboard smoke did not find both GTK and SDL windows" >&2
  exit 1
fi

sleep 0.2
xdotool windowmap --sync "$top_level"
xdotool windowfocus --sync "$top_level"
xdotool key --window "$game_window" --clearmodifiers a
wait "$pid"
pid=
echo "keyboard smoke passed: X11 key event reached the SDL child wrapper"
