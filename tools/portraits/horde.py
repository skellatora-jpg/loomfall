"""Minimal AI Horde client (https://aihorde.net, free, crowd-sourced Stable Diffusion workers).
Anonymous key by default; set HORDE_KEY for a registered (faster) key."""
import base64
import io
import json
import os
import time
import urllib.request

API = "https://aihorde.net/api/v2"
KEY = os.environ.get("HORDE_KEY", "0000000000")
HDR = {"apikey": KEY, "User-Agent": "loomfall-portraits/1.0 (python)", "Content-Type": "application/json", "Client-Agent": "loomfall-portraits:1.0:anon"}


def _req(method, path, body=None):
    data = json.dumps(body).encode() if body is not None else None
    r = urllib.request.Request(API + path, data=data, method=method, headers=HDR)
    with urllib.request.urlopen(r, timeout=120) as f:
        return json.loads(f.read())


def generate(prompt, negative="", model="Nova Anime XL", width=832, height=1024, steps=28, cfg=6.0,
             seed=None, n=1, sampler="k_euler_a", source=None, mask=None, denoise=0.5, mode="img2img",
             clip_skip=2, log=print):
    """Returns a list of PIL images. source/mask: PIL images for img2img / inpainting."""
    from PIL import Image
    params = {"sampler_name": sampler, "cfg_scale": cfg, "steps": steps, "width": width, "height": height,
              "n": n, "karras": True, "clip_skip": clip_skip}
    if seed is not None:
        params["seed"] = str(seed)
    body = {"prompt": prompt + (" ### " + negative if negative else ""), "params": params, "models": [model],
            "nsfw": False, "censor_nsfw": True, "r2": True, "shared": False, "trusted_workers": False,
            "slow_workers": True}
    if source is not None:
        b = io.BytesIO()
        source.convert("RGB").save(b, "WEBP", quality=95)
        body["source_image"] = base64.b64encode(b.getvalue()).decode()
        body["source_processing"] = mode
        params["denoising_strength"] = denoise
        if mask is not None:
            b = io.BytesIO()
            mask.convert("L").save(b, "WEBP", quality=95)
            body["source_mask"] = base64.b64encode(b.getvalue()).decode()
    rid = _req("POST", "/generate/async", body)["id"]
    t0 = time.time()
    while True:
        time.sleep(6)
        try:
            st = _req("GET", "/generate/check/" + rid)
        except Exception as e:      # transient network errors
            log("check error", e)
            continue
        if st.get("done"):
            break
        if st.get("faulted") or not st.get("is_possible", True):
            raise RuntimeError("horde request failed: %s" % st)
        if time.time() - t0 > 1800:
            _req("DELETE", "/generate/status/" + rid)
            raise TimeoutError("horde request timed out")
    out = []
    for g in _req("GET", "/generate/status/" + rid)["generations"]:
        url = g["img"]
        if url.startswith("http"):
            with urllib.request.urlopen(url, timeout=120) as f:
                raw = f.read()
        else:
            raw = base64.b64decode(url)
        out.append((Image.open(io.BytesIO(raw)).convert("RGB"), g.get("seed")))
    log("horde: %d image(s) in %.0fs" % (len(out), time.time() - t0))
    return out
