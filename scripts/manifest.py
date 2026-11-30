"""Add one world to worlds.json in a Hugging Face Space (the live viewer's list).
  python3 manifest.py <space> <slug> <name> [credit]"""
import json, sys, tempfile
from huggingface_hub import hf_hub_download, upload_file
space, slug, name = sys.argv[1:4]
credit = sys.argv[4] if len(sys.argv) > 4 else ""
try:
    worlds = json.load(open(hf_hub_download(space, "worlds.json", repo_type="space")))
except Exception:
    worlds = []
worlds = [w for w in worlds if w["slug"] != slug] + [{"slug": slug, "name": name, "credit": credit}]
f = tempfile.NamedTemporaryFile("w", suffix=".json", delete=False)
json.dump(worlds, f, indent=1); f.close()
upload_file(path_or_fileobj=f.name, path_in_repo="worlds.json", repo_id=space, repo_type="space",
            commit_message=f"list world {slug}")
print("worlds.json:", [w["slug"] for w in worlds])
