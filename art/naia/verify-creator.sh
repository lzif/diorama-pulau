#!/bin/sh
# Linux with a display or xvfb-run. Test in a fresh profile, never in the game save.
set -eu
engine=${GODOT:-godot}
out=${1:?Supply an empty output directory}
mkdir -p "$out"
out=$(cd "$out" && pwd)
export XDG_DATA_HOME=$(mktemp -d)
trap 'rm -rf "$XDG_DATA_HOME"' EXIT
cd "$(git rev-parse --show-toplevel)/godot-diorama"
run_scene() {
    res=$1
    script=$2
    shift 2
    log="$out/$script-$res-${1:-test}.log"
    "$engine" --audio-driver Dummy --rendering-method mobile --rendering-driver vulkan \
        --disable-vsync --resolution "$res" -s "res://naia/$script.gd" -- "$out" "$@" >"$log" 2>&1 || {
        cat "$log"
        exit 1
    }
    cat "$log"
    if grep -E 'ERROR:|FAIL' "$log"; then exit 1; fi
}
"$engine" --headless --import >"$out/import.log" 2>&1
"$engine" --headless -s res://naia/test_chain.gd
run_scene 1280x720 ui_review
run_scene 720x1280 ui_review
run_scene 640x848 stress
run_scene 1200x1440 plaza legacy match
run_scene 1200x1440 plaza creator
run_scene 1280x720 benchmark
run_scene 1280x720 album_review write
run_scene 1280x720 album_review restart
run_scene 1200x1440 world_review
