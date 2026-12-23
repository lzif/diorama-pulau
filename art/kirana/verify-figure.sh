#!/bin/sh
# Use xvfb-run with a screen at least 1520 px tall on Linux without a display.
set -eu
engine=${GODOT:-godot}
out=${1:?Supply an output directory}
mkdir -p "$out/logs" "$out/stress"
out=$(cd "$out" && pwd)
export XDG_DATA_HOME=$(mktemp -d)
trap 'rm -rf "$XDG_DATA_HOME"' EXIT
cd "$(git rev-parse --show-toplevel)/godot-diorama"

run_view() {
    size=$1
    script=$2
    mode=$3
    folder=$out
    if [ "$mode" = stress ]; then folder=$out/stress; fi
    log="$out/logs/$mode.log"
    "$engine" --audio-driver Dummy --rendering-method mobile --rendering-driver vulkan \
        --disable-vsync --resolution "$size" -s "res://naia/$script.gd" -- "$folder" "$mode" >"$log" 2>&1 || {
        cat "$log"
        exit 1
    }
    if grep -E 'ERROR:|FAIL' "$log"; then exit 1; fi
    grep 'failures=0' "$log"
}
"$engine" --headless --import >"$out/logs/import.log" 2>&1
if grep -E 'ERROR:|FAIL' "$out/logs/import.log"; then exit 1; fi
run_view 608x1520 figure_views body
run_view 800x800 figure_views detail
run_view 704x1068 figure_views stress
run_view 576x324 figure_review Naia
run_view 576x324 figure_review Kirana
run_view 832x468 figure_review write
run_view 832x468 figure_review restart
