#!/bin/bash
# Export a finished SplatKit World run to the public Hugging Face Space (live viewer).
#   bash scripts/export_world.sh <run dir> <slug>
# Needs: `hf auth login` done once on this machine (write token), node/npx.
set -e
RUN="$1"; SLUG="$2"; SPACE="${SPACE:-SAFWAAN/timewalk}"
OUT=/workspace/export/$SLUG; mkdir -p "$OUT"
# 709 MB .ply -> compressed .ply (PlayCanvas format, ~4x smaller; Spark loads it)
npx -y @playcanvas/splat-transform "$RUN/world.ply" "$OUT/world.compressed.ply"
cp "$RUN/world.json" "$OUT/world.json" 2>/dev/null || true
ls -la "$OUT"
hf upload "$SPACE" "$OUT" "worlds/$SLUG" --repo-type space --commit-message "world $SLUG"
echo "EXPORTED https://huggingface.co/spaces/$SPACE/tree/main/worlds/$SLUG"
