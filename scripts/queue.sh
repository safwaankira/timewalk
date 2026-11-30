#!/bin/bash
# Unattended run: wait for setup, build both worlds one after another, export each, stop the instance.
cd /workspace
T=/workspace/timewalk/scripts
log(){ echo "$(date +%H:%M:%S) $*" | tee -a /workspace/autopilot.log; }
until grep -q SETUP_DONE setup.log; do sleep 20; done
log "setup done; restarting ComfyUI"
supervisorctl restart comfyui >/dev/null
until curl -sf http://127.0.0.1:18188/splatkit/world/ >/dev/null; do sleep 10; done
log "app up"
get(){ curl -s -A 'Mozilla/5.0' https://openaccess-api.clevelandart.org/api/artworks/$1 | python3 -c "import json,sys;a=json.load(sys.stdin)['data'];assert a['share_license_status']=='CC0';print((a['images'].get('print') or a['images']['web'])['url'])"; }
[ -f photos/668296.jpg ] || curl -s -o photos/668296.jpg "$(get 668296)"
[ -f photos/360444.jpg ] || curl -s -o photos/360444.jpg "$(get 360444)"
SLUG=old-court-house-1865 AUTOSTOP=0 python3 $T/autopilot.py photos/668296.jpg "Old Court House Street, Calcutta, 1865" \
  "Old Court House Street in Calcutta in the 1860s: a wide dusty road with horse-drawn carriages, the colonnaded Great Eastern Hotel on the right, a church spire in the hazy distance, sepia photograph" full
SLUG=upper-chitpore-road-1890s AUTOSTOP=1 python3 $T/autopilot.py photos/360444.jpg "Upper Chitpore Road, Calcutta, 1890s" \
  "Upper Chitpore Road in north Calcutta in the 1890s, hand-coloured photochrom: a dusty street with bullock carts and a horse cart, tiled-roof shops, a corner shop with painted signboards, people in white dhotis and turbans, old buildings and a dome in the distance" full
