#!/usr/bin/env python3
"""Steam's store pictures at every size (docs/PLAN-steam.md section 6): renders tools/store_art.gd at twice each size, then adds the logo.
Usage (repo root, after `. tools/sh/env.sh`): "$PYTHON" tools/store_art.py [piece ...]    -> docs/marketing/store/ (the share picture: site/media/og.jpg)
Only art and the game's name go on them: no slogans. Needs Pillow and a real GPU (Windows; elsewhere under xvfb-run)."""
import os
import subprocess
import sys

from PIL import Image, ImageFilter

OUT = "docs/marketing/store"
RAW = os.path.join(os.environ.get("SF_LOGS", ".logs"), "store")
POSE = "c=30;21,dir=180,act=cast,len=8,t=4.2"   # a cast in slow motion, stopped as he leans in: the moment does not depend on the frame rate
# piece: size, camera, logo (centre x, centre y, width, as shares of the picture) or None
PIECES = {
    "header_920x430": ((920, 430), "yaw=30,pitch=-5,dist=3.0,fov=32,x=-0.98,y=1.14", (0.29, 0.44, 0.50)),
    "small_capsule_462x174": ((462, 174), "yaw=30,pitch=-3,dist=2.4,fov=28,x=-1.06,y=1.27", (0.32, 0.46, 0.59)),
    "main_capsule_1232x706": ((1232, 706), "yaw=30,pitch=-5,dist=3.4,fov=34,x=-0.90,y=1.10", (0.275, 0.42, 0.47)),
    "share_1200x630": ((1200, 630), "yaw=30,pitch=-5,dist=3.4,fov=33,x=-0.92,y=1.12", (0.275, 0.43, 0.47)),   # the website's og.jpg
    "vertical_capsule_748x896": ((748, 896), "yaw=30,pitch=-5,dist=3.6,fov=38,x=0.1,y=1.32", (0.5, 0.17, 0.86)),
    "library_capsule_600x900": ((600, 900), "yaw=30,pitch=-5,dist=3.6,fov=43,x=0.12,y=1.38", (0.5, 0.17, 0.88)),
    "library_hero_3840x1240": ((3840, 1240), "yaw=30,pitch=-5,dist=3.6,fov=33,x=-1.3,y=1.12", None),
}
LOGO = "site/media/evoshard-logo.png"


def logo(width):
    im = Image.open(LOGO).convert("RGBA")
    im = im.crop(im.getbbox())
    return im.resize((width, round(im.height * width / im.width)), Image.LANCZOS)


def add_logo(im, at):
    mark = logo(round(im.width * at[2]))
    x, y = round(im.width * at[0] - mark.width / 2), round(im.height * at[1] - mark.height / 2)
    # a soft dark glow behind the letters, so they read on grass and stone when tiny
    shade = Image.new("L", im.size, 0)
    shade.paste(mark.getchannel("A"), (x, y))
    r = im.width / 60
    wide = shade.filter(ImageFilter.GaussianBlur(r)).point(lambda v: min(255, int(v * 1.5)))
    im.paste(Image.new("RGB", im.size, (5, 12, 24)), (0, 0), wide)
    im.paste(mark, (x, y), mark)


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(RAW, exist_ok=True)
    names = sys.argv[1:] or list(PIECES)
    jobs = []
    for n in names:
        (w, h), cam, _ = PIECES[n]
        k = 1 if w > 2000 else 2
        jobs.append(f"{n}:{w * k}x{h * k}:{POSE},{cam}")
    run = [sys.executable, "tools/sh/quiet_window.py"] if os.name == "nt" else ["xvfb-run", "-a"]
    subprocess.run(run + [os.environ["GODOT"], "--path", ".", "--rendering-driver", "vulkan", "--audio-driver", "Dummy", "--resolution", "640x360",
                          "--script", "res://tools/store_art.gd", "--", os.path.abspath(RAW).replace("\\", "/")] + jobs, check=False)
    for n in names:
        size, _, at = PIECES[n]
        im = Image.open(f"{RAW}/{n}.png").convert("RGB")
        if at:
            add_logo(im, at)
        im = im.resize(size, Image.LANCZOS)
        if n.startswith("share"):
            im.save("site/media/og.jpg", quality=90)
        else:
            im.save(f"{OUT}/{n}.png", optimize=True)
    logo(1280).save(f"{OUT}/library_logo_1280.png", optimize=True)


if __name__ == "__main__":
    main()
