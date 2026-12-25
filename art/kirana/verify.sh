#!/bin/sh
# Run under xvfb-run with a display of at least 1280x1520.
set -eu
engine=${GODOT:-godot}
out=${1:?Supply an output directory}
mkdir -p "$out" "$out/logs" "$out/stress"
out=$(cd "$out" && pwd)
export XDG_DATA_HOME=$(mktemp -d)
trap 'rm -rf "$XDG_DATA_HOME"' EXIT
cd "$(git rev-parse --show-toplevel)/godot-diorama"

run_view() {
    size=$1
    script=$2
    mode=$3
    folder=$out
    if [ "$script" = stress ]; then folder="$out/stress"; fi
    log="$out/logs/${script##*/}-$mode.log"
    "$engine" --audio-driver Dummy --rendering-method mobile --rendering-driver vulkan \
        --disable-vsync --resolution "$size" -s "res://naia/$script.gd" -- "$folder" "$mode" > "$log" 2>&1 || {
        cat "$log"
        exit 1
    }
    if grep -E 'ERROR:|FAIL' "$log"; then exit 1; fi
    tail -1 "$log"
}
"$engine" --headless --import > "$out/logs/import.log" 2>&1
if grep -E 'ERROR:|FAIL' "$out/logs/import.log"; then exit 1; fi
run_view 1280x720 kirana/creator_review studio
run_view 720x1280 kirana/creator_review phone
run_view 1280x720 kirana/creator_review write
run_view 1280x720 kirana/creator_review restart
run_view 1280x960 world_review kirana
run_view 640x848 stress kirana
run_view 608x1520 kirana/turnaround body
run_view 800x1000 kirana/turnaround head
run_view 640x900 kirana/turnaround action
