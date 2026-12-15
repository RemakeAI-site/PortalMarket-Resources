#!/usr/bin/env bash
set -euo pipefail
R=$(cd "$(dirname "$0")/.." && pwd)
d=${PORTAL_DISPLAY_NO:-87}
A=$(mktemp /tmp/pauth.XXXXXX)
LOG=$(mktemp /tmp/portal-xlog.XXXXXX)
export XAUTHORITY="$A" DISPLAY="127.0.0.1:$d" LIBGL_ALWAYS_SOFTWARE=1
xauth -f "$A" add "$DISPLAY" . "$(mcookie)"
/usr/lib/xorg/Xorg ":$d" -config "$R/tools/xorg.conf" -logfile "$LOG" -listen tcp -nolisten local -nolisten unix -noreset -auth "$A" >"$LOG.stdout" 2>&1 &
xp=$!
trap 'kill "$xp" 2>/dev/null || true; rm -f "$A"' EXIT
for n in {1..15}; do if xdpyinfo >/dev/null 2>&1; then break; fi; sleep .2; done
if ! xdpyinfo >/dev/null 2>&1; then cat "$LOG.stdout"; exit 1; fi
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-$R/tmp/cache}"
mkdir -p "$XDG_CACHE_HOME"
godot --audio-driver Dummy --rendering-method gl_compatibility --rendering-driver opengl3 --resolution 1280x720 "$@"
