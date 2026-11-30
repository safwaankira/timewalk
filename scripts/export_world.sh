#!/bin/bash
# Export a finished SplatKit World run to a Hugging Face Space (the live viewer).
#   bash scripts/export_world.sh <run dir> <slug>
# Env: SPACE (default <your HF user>/timewalk), TITLE, CREDIT. Needs `hf auth login` once.
set -e
T=$(cd "$(dirname "$0")/.." && pwd)
git -C "$T" pull -q || true
V=/workspace/ComfyUI/custom_nodes/ComfyUI-SplatKit-World/static/vendor
[ -d "$T/space/vendor" ] || cp -r "$V" "$T/space/vendor"
RUN="$1"; SLUG="$2"
OUT=/workspace/export/$SLUG; mkdir -p "$OUT"
# 709 MB .ply -> compressed .ply (PlayCanvas format, ~4x smaller; Spark loads it)
npx -y @playcanvas/splat-transform "$RUN/world.ply" "$OUT/world.compressed.ply"
cp "$RUN/world.json" "$OUT/world.json" 2>/dev/null || true
# wait up to 45 min for `hf auth login` (or HF_TOKEN in the environment)
for i in $(seq 90); do hf auth whoami >/dev/null 2>&1 && break; echo "waiting for hf auth login..."; sleep 30; done
HFUSER=$(python3 -c "from huggingface_hub import whoami; print(whoami()['name'])")
SPACE="${SPACE:-$HFUSER/timewalk}"
python3 -c "from huggingface_hub import create_repo; create_repo('$SPACE', repo_type='space', space_sdk='static', exist_ok=True)"
hf upload "$SPACE" "$T/space" . --repo-type space --commit-message "viewer"
hf upload "$SPACE" "$OUT" "worlds/$SLUG" --repo-type space --commit-message "world $SLUG"
python3 "$T/scripts/manifest.py" "$SPACE" "$SLUG" "${TITLE:-$SLUG}" "${CREDIT:-}"
SUB=$(echo "$SPACE" | tr 'A-Z/_' 'a-z--')
echo "EXPORTED https://$SUB.static.hf.space" | tee -a /workspace/autopilot.log
