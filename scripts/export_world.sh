#!/bin/bash
# Export a finished SplatKit World run to the public Hugging Face Space (live viewer).
#   bash scripts/export_world.sh <run dir> <slug>
# Needs: `hf auth login` done once on this machine (write token), node/npx.
set -e
git -C /workspace/timewalk pull -q || true
V=/workspace/ComfyUI/custom_nodes/ComfyUI-SplatKit-World/static/vendor
[ -d /workspace/timewalk/space/vendor ] || cp -r "$V" /workspace/timewalk/space/vendor
RUN="$1"; SLUG="$2"; SPACE="${SPACE:-SAFWAAN/timewalk}"
OUT=/workspace/export/$SLUG; mkdir -p "$OUT"
# 709 MB .ply -> compressed .ply (PlayCanvas format, ~4x smaller; Spark loads it)
npx -y @playcanvas/splat-transform "$RUN/world.ply" "$OUT/world.compressed.ply"
cp "$RUN/world.json" "$OUT/world.json" 2>/dev/null || true
ls -la "$OUT"
# wait up to 45 min for someone to run `hf auth login` (the token is never typed by the agent)
for i in $(seq 90); do hf auth whoami >/dev/null 2>&1 && break; echo "waiting for hf auth login..."; sleep 30; done
python3 -c "from huggingface_hub import create_repo; create_repo('$SPACE', repo_type='space', space_sdk='static', exist_ok=True)"
[ -f /workspace/timewalk/space/index.html ] && hf upload "$SPACE" /workspace/timewalk/space . --repo-type space --commit-message "viewer"
hf upload "$SPACE" "$OUT" "worlds/$SLUG" --repo-type space --commit-message "world $SLUG"
echo "EXPORTED https://huggingface.co/spaces/$SPACE/tree/main/worlds/$SLUG"
