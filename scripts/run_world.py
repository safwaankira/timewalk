"""Timewalk: turn one public-domain photo into a walkable world with SplatKit World.

Runs on the Vast.ai instance after scripts/setup.sh. Talks to the SplatKit World app
on the same machine (ComfyUI on 127.0.0.1:18188).

  python3 scripts/run_world.py fetch            # download the 1865 photo (CC0)
  python3 scripts/run_world.py start [preview|full]
  python3 scripts/run_world.py approve          # accept the suggested camera paths
  python3 scripts/run_world.py status
"""
import base64
import json
import re
import sys
import urllib.request as u

APP = "http://127.0.0.1:18188/splatkit/world"
PHOTO = "/workspace/photos/bourne_old_court_house_st.jpg"
# Samuel Bourne, "Calcutta. Old Court House Street", 1863-70. Cleveland Museum of Art, CC0.
CMA_ID = 668296

TITLE = "Old Court House Street, Calcutta, 1865"
PROMPT = ("Old Court House Street in Calcutta in the 1860s: a wide dusty road with horse-drawn "
          "carriages, the colonnaded Great Eastern Hotel on the right, a church spire in the "
          "hazy distance, sepia photograph")


def token():
    page = u.urlopen(APP + "/").read().decode()
    return re.search(r'const TOKEN = "([^"]+)"', page).group(1)


def post(path, body):
    req = u.Request(APP + path, data=json.dumps(body).encode(), method="POST",
                    headers={"Content-Type": "application/json", "X-SplatKit-Token": token()})
    return json.loads(u.urlopen(req).read())


def latest_job():
    d = json.loads(u.urlopen(APP + "/api/jobs").read())
    jobs = d.get("jobs") or d if isinstance(d, dict) else d
    return jobs[0]


def fetch():
    import os
    meta = json.loads(u.urlopen(f"https://openaccess-api.clevelandart.org/api/artworks/{CMA_ID}").read())["data"]
    assert meta["share_license_status"] == "CC0", meta["share_license_status"]
    url = (meta["images"].get("print") or meta["images"]["web"])["url"]
    os.makedirs(os.path.dirname(PHOTO), exist_ok=True)
    open(PHOTO, "wb").write(u.urlopen(url).read())
    print(meta["title"], meta["creation_date"], meta["share_license_status"], "->", PHOTO)


def start(quality="preview"):
    img = "data:image/jpeg;base64," + base64.b64encode(open(PHOTO, "rb").read()).decode()
    job = post("/api/jobs", {"mode": "image", "image": img, "filename": "bourne_old_court_house_st.jpg",
                             "quality": quality, "title": TITLE, "prompt": PROMPT})
    print("started", job["id"], quality)


def approve():
    j = latest_job()
    print("approved", post(f"/api/jobs/{j['id']}/approve", {})["id"])


def status():
    j = latest_job()
    print(j["id"], j.get("status"), j.get("error") or "")
    for name, st in j.get("stages", {}).items():
        print(f"  {name:9s} {st.get('status'):8s} {round(st.get('progress', 0) * 100):3d}%  {st.get('detail') or ''}")


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "status"
    {"fetch": fetch, "approve": approve, "status": status,
     "start": lambda: start(sys.argv[2] if len(sys.argv) > 2 else "preview")}[cmd]()
