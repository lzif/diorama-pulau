#!/bin/sh
# Linux, Godot 4.8, Vulkan and a display (or wrap this script in xvfb-run -a).
set -eu
repo=$(git rev-parse --show-toplevel)
engine=${GODOT:-godot}
mkdir -p "$1"
out=$(cd "$1" && pwd)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
export XDG_DATA_HOME="$scratch/data" XDG_CONFIG_HOME="$scratch/config" XDG_CACHE_HOME="$scratch/cache"
mkdir -p "$scratch/current" "$scratch/before"
(cd "$repo/godot-diorama" && tar --exclude=.godot -cf - .) | tar -xf - -C "$scratch/current"
cd "$scratch/current"

mobile() {
    "$engine" --audio-driver Dummy --rendering-method mobile --rendering-driver vulkan \
        --resolution 1200x1440 --fixed-fps 60 "$@"
}

probe() {
    mobile --import >"$1/import.log" 2>&1
    grep 'Import VRM: res://naia/naia.vrm' "$1/import.log"
    timeout 30 "$engine" --headless -s naia/test_chain.gd >"$1/test.log" 2>&1
    grep ' PASS' "$1/test.log"
    mobile -s naia/capture.gd -- "$1" >"$1/render.log" 2>&1
    if grep -E 'ERROR:|SCRIPT ERROR' "$1/"*.log; then exit 1; fi
}

mkdir -p "$out/before" "$out/after"
probe "$scratch/before"
cp "$scratch/before/"*.log "$out/before/"
mv .godot/imported/naia.vrm-*.scn "$scratch/first.scn"
probe "$out/after"
diff -u "$out/before/test.log" "$out/after/test.log"
for shot in front quarter profile back blouse blink half jaw glance; do
    cmp "$scratch/before/$shot.png" "$out/after/$shot.png"
    echo "$shot identical"
done
mobile -s naia/plaza.gd -- "$out/after"
# Never boot or write to the other worktree.
git -C "$repo" archive 65b011b godot-diorama | tar -xf - -C "$scratch"
cd "$scratch/godot-diorama"
mobile --import
mobile -s "$scratch/current/naia/plaza.gd" -- "$out/after" legacy
test -s "$out/after/plaza.png"
test -s "$out/after/plaza-old.png"
