# Timewalk

**Walk into an 1865 photograph of Calcutta.** One public-domain photo goes in. A 3D world comes out, and you can walk through it, including the street behind the photographer, which no camera ever recorded.

🌐 **Walk it yourself, in the browser (no login, no install):** https://safwaan-timewalk.static.hf.space
Two worlds: Old Court House Street (1865) and Upper Chitpore Road (1890s, hand-coloured). WASD to walk, drag to look. Each world is a ~180 MB download, so give it a moment.

![Turning around inside the 1865 photo](docs/turn_around.gif)

![The 1865 photo next to the generated view behind the camera](docs/hero.jpg)

![Upper Chitpore Road, a hand-coloured 1890s photochrom, as a walkable world](docs/chitpore_world.jpg)

▶ **Demo (16.6 s, captions readable on mute):** [`media/timewalk_demo.mp4`](media/timewalk_demo.mp4)

#BuiltOnVast, for the Vast.ai Showcase Contest Fall 2026.

## The numbers

Both runs used one rented **RTX PRO 6000 WS (96 GB)** on Vast.ai at **$2.034/hr**. The stage times come from the app's own job log.

| Stage | Preview world | Full world |
|---|---|---|
| 360° panorama (Krea 2 + 360 LoRA) | 2.9 min | 2.7 min |
| Scene geometry (MoGe) | 0.7 min | 0.6 min |
| Fly-through videos (WAN 2.1 I2V 14B) + camera solve (SphereSfM) | 41.3 min | 43.5 min |
| Gaussian-splat training (Spirula, Vulkan) | 2.6 min (7,000 steps) | 10.8 min (30,000 steps) |
| **GPU work** | **47.6 min, about $1.61** | **57.6 min, about $1.95** |
| Output | 984 training views, 3,000,000 splats, 709 MB `.ply` | 984 views, 3,000,000 splats |

**Honest baseline:** the original photo shows about 70° of the street, from one spot. A 360° panorama model (for example Tencent HY-World Panorama, now on OpenRouter) gets you to 360°, but you're still standing on that one spot. Timewalk adds the step after that: a 3D world you can walk forward into and turn around in.

**Rebuilt again on 30 Nov** on a second Vast machine (RTX PRO 6000, $1.631/hr), run unattended by `scripts/queue.sh`: Old Court House Street full world in 63.6 min (pano 2.5, geometry 0.8, fly-throughs + camera solve 52.1, training 8.2), then Upper Chitpore Road in about 45 min. Both were compressed (709 MB → 184 MB) and uploaded to the live viewer, then the instance stopped itself.

**What the whole session cost:** $7.30 of credit across about 3.6 hours of rental. That includes setup, model downloads, one failed training run and idle time. The GPU work itself is the column above.

## How it works

```
1865 photo ──► 360° panorama ──► depth (MoGe) ──► 4 drone fly-through videos (WAN 2.1)
                                                        │
              walkable world ◄── Gaussian splats ◄── 984 posed views (SphereSfM)
```

The parts of the street the photographer never captured, such as the view behind the camera, are painted in by the panorama and video models. Splat training then fuses all the views into one consistent 3D scene, which renders in real time in the browser (Spark viewer: WASD to move, drag to look).

## Run it yourself

1. Rent a Vast.ai GPU with ≥48 GB VRAM using the `vastai/comfy` template. Add `-e NVIDIA_DRIVER_CAPABILITIES=all` to the docker options; Spirula needs Vulkan.
2. On the instance: `bash scripts/setup.sh`. It installs the node packs, downloads 11 models from Hugging Face and fetches Spirula. Then restart ComfyUI: `supervisorctl restart comfyui`.
3. `python3 scripts/run_world.py fetch`. This checks the Cleveland Museum of Art API says CC0, then downloads the photo.
4. `python3 scripts/run_world.py start preview` (or `full`), then `approve` once the camera paths are ready, and `status` to follow progress.
5. Open the ComfyUI app link, go to `/splatkit/world/` and click **Walk through it**.

## Make your own world

Turn your own old photo into a walkable world in **2 steps**. You need a Vast.ai account with about $3 of credit.

1. **Open a template and click Rent on the cheapest offer** (the list only shows GPUs big enough for this):
   - **Full quality, about 1 hour plus ~10 min setup (~$1.50):** https://cloud.vast.ai/?ref_id=696444&template_id=b7bce693f453d1c8c53406407267fd34
   - **Quick, about 40 minutes plus setup (~$1):** https://cloud.vast.ai/?ref_id=696444&template_id=31a11b01d28b0e7de05d948075ee4e7d. Keeps 2 of the 5 camera passes and trains a shorter run, so it gets smearier when you walk far from where the photo was taken. *Tested on 30 Nov through the drop-in, the 2-of-5 camera choice and 71% of the fly-throughs (21 min in); the finish time is an estimate from that run.*
2. **Drag your photo into Jupyter:** on the Instances page click **Open**, then **Jupyter**, and drop the photo onto the file list. You can do this straight away, even while it's still setting up.

That's it. The world builds on its own (`/workspace/autopilot.log` shows progress). When it's ready, open the instance's **ComfyUI** link, go to `/splatkit/world/` and walk around. The GPU stops itself 30 minutes later.

- **Name your world** by naming the file: `park-street-1950.jpg` becomes "Park Street 1950".
- **Your own live site (optional):** before renting, click the template's pencil and set `HF_TOKEN` to a Hugging Face *write* token. The world then goes up at `https://<your-hf-name>-timewalk.static.hf.space` and the GPU stops right after.
- **Plain borders and mounts** around old prints are trimmed off automatically.
- **Best photos:** a street, square or room seen from eye level, at least 1500 px wide.

The templates just run [`scripts/oneclick.sh`](scripts/oneclick.sh) when the instance starts.

## Running unattended

`scripts/queue.sh` waits for setup, then builds each world with `scripts/autopilot.py`: it approves the camera paths as soon as they are ready (no idle GPU), logs every stage to one file, runs `scripts/export_world.sh` (compress + upload to the Hugging Face Space) and finally stops the Vast instance with its own API key. The viewer is `space/index.html` (Spark + three.js).

## What I fixed on the way (all in [`scripts/setup.sh`](scripts/setup.sh))

| Problem | Fix |
|---|---|
| The `vastai/comfy` template serves ComfyUI from `/workspace/ComfyUI`, and the nodes had been installed into a different copy | Installs into `/workspace/ComfyUI` (`C=` on line 4) |
| Splat training failed with **exit 127**: `libOpenGL.so.0` isn't in the template image | Installs `libopengl0` and related libraries, then checks with `ldd` that Spirula's libraries are all present |
| The Spirula release asset is named `ubuntu`, not `linux`, so a search for the asset came back empty | Pins the tested release URL (`v2026.11.12`) |
| The Approve button didn't register in the browser | `run_world.py approve` calls `POST /api/jobs/{id}/approve` directly |

## Evidence

| Claim | Where to check |
|---|---|
| Built and running on a Vast GPU | `media/timewalk_demo.mp4` and `media/raw_walk_recording.webm`, a live canvas recording of the viewer with no cuts |
| Real input photo, public domain | Cleveland Museum of Art open access, artwork id 668296, CC0 ([API record](https://openaccess-api.clevelandart.org/api/artworks/668296)). The copy used is in `docs/photo_1865_full.jpg` |
| Stage times and splat counts | The table above, taken from the job log (`GET /api/jobs`) |
| Setup fixes | `scripts/setup.sh` |

## Limits (stated plainly)

- **The parts nobody photographed are invented.** The church, carriages and trees behind the camera come from the panorama and video models. They are plausible, not historical record.
- **Floaters:** walk far from where the photographer stood and stretched, smeared splats appear near the edges. One is visible near the end of the demo.
- **Big download.** Each live world is ~180 MB; slow connections will wait a while before it appears.
- **The photochrom's white border is baked in.** In Upper Chitpore Road you can see the print's mount as a floating frame. Cropping the border first would fix it.
- **One build takes about 1 hour of GPU work** on a 96 GB card, and the camera-path step waits for a human (or `run_world.py approve`) before it continues.

## Built on (reuse disclosure)

This project wraps and runs other people's open work. My part is the setup, the fixes, the photo choice, the run scripts and the demo.

| Project | Role | License |
|---|---|---|
| [mickmumpitz/ComfyUI-SplatKit-World](https://github.com/mickmumpitz/ComfyUI-SplatKit-World) | The whole photo-to-world app and pipeline | MIT |
| [mickmumpitz/ComfyUI-SplatKit](https://github.com/mickmumpitz/ComfyUI-SplatKit), ComfyUI-Mickmumpitz-Nodes | Splat and helper nodes | see repo |
| [harry7557558/spirula-studio](https://github.com/harry7557558/spirula-studio) | Gaussian-splat trainer (Vulkan) | GPL |
| Krea 2 Turbo (Comfy-Org) + mickmumpitz 360 ERP LoRAs | 360° panorama | Krea 2 license / see repo |
| WAN 2.1 I2V 14B (Kijai fp8 build) + Pano360 LoRA | Fly-through videos | see model cards |
| MoGe | Scene depth and geometry | see repo |
| ComfyUI, ComfyUI_essentials, ComfyUI_UltimateSDUpscale, Krea2-Ostris-Edit | Runtime and nodes | see repos |
| Samuel Bourne, *Calcutta. Old Court House Street*, 1863–70 | Input photo | CC0 (Cleveland Museum of Art) |
| Photochrom after Dr. Kurt Boeck, *India. Calcutta. Upper Chitpore Road*, c. 1890–1910 | Second input photo | CC0 (Cleveland Museum of Art, id 360444) |
| PlayCanvas splat-transform | Compresses the world for the web | MIT |

The scripts in this repo are MIT-licensed (see `LICENSE`).
