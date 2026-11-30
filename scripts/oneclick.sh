#!/bin/bash
# One-click Timewalk: runs by itself when a Vast instance starts from the Timewalk template.
# Env (set in the template before renting):
#   PHOTO_URL  link to your photo (or leave empty and drop photo.jpg into /workspace in Jupyter)
#   TITLE      name of the place, e.g. "Park Street, 1950"   (optional)
#   PROMPT     one sentence describing the place              (optional)
#   HF_TOKEN   Hugging Face write token -> publishes your own live site (optional)
#   QUALITY    full (default, ~1 h) or quick (~30 min, smearier when you walk far)
# Progress: /workspace/autopilot.log. The instance stops itself when done.
cd /workspace
log(){ echo "$(date +%H:%M:%S) $*" | tee -a /workspace/autopilot.log; }
log "Timewalk one-click starting"
touch /tmp/tw_start   # photos dropped in after this moment count
[ -d timewalk ] && git -C timewalk pull -q || git clone -q https://github.com/safwaankira/timewalk
bash timewalk/scripts/setup.sh > setup.log 2>&1
log "setup done"
supervisorctl restart comfyui >/dev/null
until curl -sf http://127.0.0.1:18188/splatkit/world/ >/dev/null; do sleep 10; done
log "app up"
mkdir -p photos
case "$PHOTO_URL" in http*) ;; *) PHOTO_URL="" ;; esac   # template placeholder = no link
case "$HF_TOKEN" in hf_*) ;; *) HF_TOKEN="" ;; esac
if [ -n "$PHOTO_URL" ]; then
  curl -sL -A 'Mozilla/5.0' -o photos/input "$PHOTO_URL"
else
  log "waiting for your photo: drag a .jpg/.png into Jupyter (any folder view: / or /workspace)"
  while :; do
    P=$(find / /workspace -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) -newer /tmp/tw_start 2>/dev/null | head -1)
    [ -n "$P" ] && sleep 5 && break    # give the upload a moment to finish
    sleep 10
  done
  log "got photo: $P"
  cp "$P" photos/input
  # no TITLE given? use the file name: park-street_1950.jpg -> Park Street 1950
  [ "$TITLE" = "My Timewalk world" ] || [ -z "$TITLE" ] && TITLE=$(basename "${P%.*}" | tr '_-' '  ' | sed 's/\b\(.\)/\u\1/g')
fi
# normalise to JPEG and trim plain borders / mounts (they become a floating frame in the world)
/venv/main/bin/python - <<'PY'
from PIL import Image, ImageChops
im = Image.open("photos/input").convert("RGB")
bg = Image.new("RGB", im.size, im.getpixel((2, 2)))
box = ImageChops.difference(im, bg).convert("L").point(lambda v: 255 if v > 28 else 0).getbbox()
if box and (box[2] - box[0]) * (box[3] - box[1]) > 0.5 * im.size[0] * im.size[1]:
    im = im.crop(box)
im.save("photos/photo.jpg", quality=95)
print("photo", im.size)
PY
TITLE="${TITLE:-My Timewalk world}"
PROMPT="${PROMPT:-$TITLE, an old photograph of a real place, seen at street level}"
SLUG=$(echo "$TITLE" | tr 'A-Z' 'a-z' | tr -cs 'a-z0-9' '-' | sed 's/^-//;s/-$//' | cut -c1-40)
if [ -n "$HF_TOKEN" ]; then
  hf auth login --token "$HF_TOKEN" >/dev/null 2>&1 && log "Hugging Face login ok"
  EXPORT=1 AUTOSTOP_DELAY=0
else
  EXPORT=0 AUTOSTOP_DELAY=1800   # no live site: keep the box 30 min so you can walk it in the app
fi
SLUG=$SLUG TITLE="$TITLE" CREDIT="${CREDIT:-}" EXPORT=$EXPORT AUTOSTOP=1 AUTOSTOP_DELAY=$AUTOSTOP_DELAY \
  /venv/main/bin/python timewalk/scripts/autopilot.py photos/photo.jpg "$TITLE" "$PROMPT" "${QUALITY:-full}"
