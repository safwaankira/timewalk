"""Timewalk autopilot: runs one world build end to end with nobody watching.

  python3 scripts/autopilot.py <photo.jpg> "<title>" "<prompt>" [preview|full]

1. starts a SplatKit World job for the photo
2. approves the suggested camera paths as soon as they are ready (no idle GPU)
3. when the world is done, runs the export hook (scripts/export_world.sh <run dir>)
4. stops this Vast instance (if AUTOSTOP=1 and the vastai CLI + CONTAINER_API_KEY exist)

Progress goes to /workspace/autopilot.log so a check-in can read one file.
"""
import base64
import json
import os
import re
import subprocess
import sys
import time
import urllib.request as u

APP = "http://127.0.0.1:18188/splatkit/world"
LOG = "/workspace/autopilot.log"


def log(msg):
    line = time.strftime("%H:%M:%S ") + msg
    print(line, flush=True)
    open(LOG, "a").write(line + "\n")


def token():
    return re.search(r'const TOKEN = "([^"]+)"', u.urlopen(APP + "/").read().decode()).group(1)


def post(path, body):
    req = u.Request(APP + path, data=json.dumps(body).encode(), method="POST",
                    headers={"Content-Type": "application/json", "X-SplatKit-Token": token()})
    return json.loads(u.urlopen(req).read())


def job(jid):
    for j in json.loads(u.urlopen(APP + "/api/jobs").read()):
        if j["id"] == jid:
            return j


def stop_instance():
    if os.environ.get("AUTOSTOP", "1") != "1":
        return
    delay = int(os.environ.get("AUTOSTOP_DELAY", "0"))
    if delay:
        log(f"instance stops in {delay // 60} min (time to look around)")
        time.sleep(delay)
    cid = os.environ.get("CONTAINER_ID")
    key = os.environ.get("CONTAINER_API_KEY")
    if cid and key:
        r = subprocess.run(["vastai", "stop", "instance", cid, "--api-key", key], capture_output=True, text=True)
        log(f"stop instance {cid}: rc={r.returncode} {r.stdout.strip()[:120]} {r.stderr.strip()[:120]}")
    else:
        log("no CONTAINER_ID/CONTAINER_API_KEY: stop the instance by hand")


def main():
    photo, title, prompt = sys.argv[1:4]
    quality = sys.argv[4] if len(sys.argv) > 4 else "full"
    quick = quality == "quick"          # quick = preview training + only 2 fly-through cameras (~2x faster)
    if quick:
        quality = "preview"
    img = "data:image/jpeg;base64," + base64.b64encode(open(photo, "rb").read()).decode()
    jid = post("/api/jobs", {"mode": "image", "image": img, "filename": os.path.basename(photo),
                             "quality": quality, "title": title, "prompt": prompt})["id"]
    log(f"started {jid} ({quality})")
    last = ""
    while True:
        j = job(jid)
        st = j.get("status")
        stage = next((f"{k} {round(v.get('progress', 0) * 100)}% {v.get('detail') or ''}"
                      for k, v in j["stages"].items() if v.get("status") == "running"), st)
        if stage != last:
            log(stage)
            last = stage
        if st == "needs_paths":
            body = {}
            if quick:
                paths = post(f"/api/jobs/{jid}/paths", {}).get("paths") or []
                kept = 0
                for p in paths:
                    p["enabled"] = bool(p.get("enabled", True)) and kept < 2
                    kept += p["enabled"]
                body = {"paths": paths}
                log(f"quick mode: {kept} of {len(paths)} camera paths kept")
            post(f"/api/jobs/{jid}/approve", body)
            log("camera paths approved automatically")
        elif st == "done":
            run = f"/workspace/ComfyUI/output/splatkit_world/runs/{jid}"
            times = {k: round((v["finished"] - v["started"]) / 60, 1) for k, v in j["stages"].items()
                     if v.get("started") and v.get("finished")}
            log(f"DONE {jid} stage minutes {json.dumps(times)}")
            if os.environ.get("EXPORT", "1") == "1":
                r = subprocess.run(["bash", os.path.join(os.path.dirname(os.path.abspath(__file__)), "export_world.sh"),
                                    run, os.environ.get("SLUG", jid)])
                log(f"export rc={r.returncode}")
            else:
                log("world ready in the app: open ComfyUI, go to /splatkit/world/, pick it from Worlds")
            break
        elif j.get("error") or st in ("error", "failed", "cancelled"):
            log(f"FAILED {st} {j.get('error')}")
            os.environ["AUTOSTOP_DELAY"] = "0"   # nothing to look at: stop now, don't idle
            break
        time.sleep(30)
    stop_instance()


if __name__ == "__main__":
    main()
