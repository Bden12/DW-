#!/usr/bin/env python3
"""Hit against miss, side by side (step 618): runs tools/impact_view.gd twice and writes <out>/<family>.png (a strip round each
contact, the miss above the hit) and <out>/<family>.mp4 (real pace, then a third of it; needs ffmpeg).  python3 tools/impact_clip.py <out> <family> [...]"""
import os, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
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
            with ThreadPoolExecutor(2) as pool:
                one, two = pool.submit(run, family, True, a), pool.submit(run, family, False, b)
                (miss, ca), (hit, cb) = one.result(), two.result()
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
        # real pace, then a third of it; raw frames straight to ffmpeg (a PNG each took longer than the renders)
        film = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "1120x520", "-framerate", "60", "-i", "-",
                                 "-pix_fmt", "yuv420p", "-crf", "23", "-movflags", "+faststart", os.path.join(out, family.lower().replace(" ", "_") + ".mp4")],
                                stdin=subprocess.PIPE)
        for slow in (1, 3):
            for i in range(max(len(miss), len(hit))):
                f = Image.new("RGB", (1120, 520), "white")
                for j, s in enumerate((miss, hit)):
                    f.paste(s[min(i, len(s) - 1)], (j * 560, 40))
                d = ImageDraw.Draw(f)
                d.text((10, 8), f"{family}: miss" + ("  (slow)" if slow > 1 else ""), fill="black", font=font(20))
                d.text((570, 8), "hit", fill="black", font=font(20))
                film.stdin.write(f.tobytes() * slow)
        film.stdin.close()
        if film.wait():
            sys.exit(f"ffmpeg failed on {family}")
        print(family, len(miss), "frames missing,", len(hit), "hitting; contacts", cb)


if __name__ == "__main__":
    main()
