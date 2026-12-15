#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p qa/{home,xdg,config,cache}
export HOME="$PWD/qa/home" XDG_DATA_HOME="$PWD/qa/xdg" XDG_CONFIG_HOME="$PWD/qa/config" XDG_CACHE_HOME="$PWD/qa/cache"
exec godot --headless --path "$PWD" "$@"
