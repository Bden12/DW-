#!/usr/bin/env python3
"""Hit against miss, side by side (step 618): runs tools/impact_view.gd twice and writes <out>/<family>.png (a strip round each
contact, the miss above the hit) and <out>/<family>.gif (real pace, then a third of it).  python3 tools/impact_clip.py <out> <family> [...]"""
import os, shutil, subprocess, sys, tempfile
from PIL import Image, ImageDraw, ImageFont
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GODOT = os.environ.get("GODOT") or shutil.which("godot")
STEPS = [-3, 0, 4, 8, 11, 14, 18, 23, 30]      # frames (1/60 s) from the contact, as watched


def run(family, miss, to):
    env = dict(os.environ, MISS="1" if miss else "")
    subprocess.run(["xvfb-run", "-a", "-s", "-screen 0 560x480x24", GODOT, "--path", ROOT, "--rendering-driver", "vulkan", "--audio-driver", "Dummy",
                    "--fixed-fps", "60", "--resolution", "560x480", "--script", "res://tools/impact_view.gd", "--", to, family],
                   env=env, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=500)
    n = len([f for f in os.listdir(to) if f.startswith("f_")])
    contacts = [(int(l.split()[0]), l.split()[1]) for l in open(os.path.join(to, "contacts.txt"))]
    return [Image.open(os.path.join(to, f"f_{i:04d}.png")).convert("RGB") for i in range(n)], contacts


def font(size):
    try:
        return ImageFont.truetype("DejaVuSans-Bold.ttf", size)
    except OSError:
        return ImageFont.load_default()


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    for family in sys.argv[2:]:
        with tempfile.TemporaryDirectory() as a, tempfile.TemporaryDirectory() as b:
            miss, ca = run(family, True, a)
            hit, cb = run(family, False, b)
        w, h = 200, 172
        strip = Image.new("RGB", (w * len(STEPS), (2 * h + 6) * len(cb)), "white")
        d = ImageDraw.Draw(strip)
        for r, ((fa, act), (fb, _)) in enumerate(zip(ca, cb)):
            for j, (frames, at) in enumerate(((miss, fa), (hit, fb))):
                for c, s in enumerate(STEPS):
                    i = min(max(at + s, 0), len(frames) - 1)
                    strip.paste(frames[i].resize((w, h)), (c * w, r * (2 * h + 6) + j * h))
                d.text((4, r * (2 * h + 6) + j * h + 3), f"{act} {'hit' if j else 'miss'}", fill="black", font=font(13))
        strip.save(os.path.join(out, family.lower().replace(" ", "_") + ".png"))
        frames, times = [], []
        for slow in (1, 3):
            for i in range(0, max(len(miss), len(hit)), 2 if slow == 1 else 1):
                f = Image.new("RGB", (720, 330), "white")
                for j, s in enumerate((miss, hit)):
                    f.paste(s[min(i, len(s) - 1)].resize((360, 308)), (j * 360, 22))
                ImageDraw.Draw(f).text((6, 3), f"{family}: miss" + ("  (slow)" if slow > 1 else ""), fill="black", font=font(14))
                ImageDraw.Draw(f).text((366, 3), "hit", fill="black", font=font(14))
                frames.append(f.quantize(96))
                times.append(33 if slow == 1 else 50)
        frames[0].save(os.path.join(out, family.lower().replace(" ", "_") + ".gif"), save_all=True, append_images=frames[1:], duration=times, loop=0, optimize=True)
        print(family, len(miss), "frames missing,", len(hit), "hitting; contacts", cb)


if __name__ == "__main__":
    main()
