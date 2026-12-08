#!/bin/bash
# 사용: tools/snap.sh <scene> <out.png> [w] [h] [wait] [extra args...]
# 예: tools/snap.sh res://scenes/gallery.tscn /tmp/g.png 1600 900 1.0
G=${GODOT:-$HOME/godot/Godot_v4.7.2-stable_linux.x86_64}
SCENE=$1; OUT=$2; W=${3:-1600}; H=${4:-900}; WAIT=${5:-0.8}; shift 5 2>/dev/null
cd "$(dirname "$0")/.."
SNAP_OUT="$OUT" SNAP_WAIT="$WAIT" timeout 120 xvfb-run -a -s "-screen 0 ${W}x${H}x24" "$G" --path . --resolution "${W}x${H}" --audio-driver Dummy "$SCENE" "$@" 2>&1 | grep -vE "^\s*$|ALSA|audio" | tail -15
