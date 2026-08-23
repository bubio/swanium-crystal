#!/bin/sh
# Run a command under the X11 window manager used by the Linux GUI smoke tests.
# xvfb-run supplies an X server but no window manager, so EWMH requests such as
# GTK fullscreen otherwise have no process to handle them.
set -eu

openbox >/dev/null 2>&1 &
wm_pid=$!
cleanup() {
  kill "$wm_pid" 2>/dev/null || true
  wait "$wm_pid" 2>/dev/null || true
}
trap cleanup EXIT INT TERM

# Wait until Openbox has claimed the WM selection before starting the product.
attempt=0
while [ "$attempt" -lt 50 ]; do
  if xprop -root _NET_SUPPORTING_WM_CHECK 2>/dev/null | grep -q 'window id'; then
    break
  fi
  attempt=$((attempt + 1))
  sleep 0.05
done

"$@"
