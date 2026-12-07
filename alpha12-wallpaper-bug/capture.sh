#!/bin/bash
# Boot Alpha 12 ISO in QEMU (Live) and screendump at intervals.
set -u
BUG="$HOME/workspace/dolphinos/alpha12-wallpaper-bug"
W="$HOME/workspace/dolphinos/alpha12-work"
RUN="$W/runs/wpbug"
export DISK="$BUG/target.qcow2"
mkdir -p "$BUG/frames"
bash "$W/launch_a12.sh" wpbug live
START=$(date +%s)
# capture every ~4s for up to ~300s
for i in $(seq 0 75); do
  now=$(( $(date +%s) - START ))
  bash "$W/shot.sh" wpbug "t${now}" >/dev/null 2>&1 && mv "$RUN/t${now}.png" "$BUG/frames/" 2>/dev/null
  sleep 3
done
echo done > "$BUG/capture-done.txt"
