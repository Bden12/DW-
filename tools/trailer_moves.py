"""Moves from one shot into the next, and title cards, for endgame_cut.py (numpy and PIL only).

A move lives in the last frames of one shot and the first of the next, so the cut itself stays on its beat and no clip has to be longer:
the camera rushes off, and comes to rest in the next place. Only "mix" (a dissolve) wants a few frames past the first shot's end.
    push   forward, through the picture        whip   off to the side        tear   push with the colours pulled apart
    light  push into white light               dark   the light closes to a point, and opens again on the next place
"""
import subprocess

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT, IN, MIX = 15, 24, 14   # frames at 60 a second: leaving, arriving, a dissolve
SAMPLES = 14


def _look(frame, scale, dx, split=0.0):
    """The frame through a camera moved by `scale` and `dx` (in widths); past its edges it mirrors. Colours part by `split`."""
    h, w, _ = frame.shape
    out = np.empty((h, w, 3), np.float32)
    for c in range(3):
        s = scale * (1 + split * (c - 1))
        x = (np.arange(w) - w / 2) / s + w / 2 + dx * w
        y = (np.arange(h) - h / 2) / s + h / 2
        ix, iy = (_mirror(np.floor(v).astype(int), n) for v, n in ((x, w), (y, h)))
        jx, jy = (_mirror(np.floor(v).astype(int) + 1, n) for v, n in ((x, w), (y, h)))
        fx, fy = (x % 1).astype(np.float32), (y % 1).astype(np.float32)[:, None]
        p = frame[:, :, c]
        a, b = p[iy], p[jy]
        rows = a * (1 - fy) + b * fy
        out[:, :, c] = rows[:, ix] * (1 - fx) + rows[:, jx] * fx
    return out


def _mirror(i, n):
    i = np.mod(i, 2 * n)
    return np.where(i < n, i, 2 * n - 1 - i)


def _place(kind, u, leaving):
    """Where the camera is, u from 0 (at rest) to 1 (at the cut)."""
    e = u ** 3
    if kind == "whip":
        return 1.0, (0.7 * e if leaving else -0.7 * e)
    far = {"light": 0.5, "tear": 0.9}.get(kind, 1.3)
    return 1 + far * e * (1.0 if leaving else 0.6), 0.0   # arriving, it settles back: from further off the picture's edges would show


def moved(frame, kind, k, n, leaving):
    """Frame k of the n that leave (the last is the cut) or arrive (the first is the cut)."""
    u0, u1 = ((k / n, (k + 1) / n) if leaving else (1 - k / n, 1 - (k + 1) / n))
    f = (frame.astype(np.float32) / 255) ** 2   # light adds up, so a blur keeps its bright streaks
    h, w, _ = f.shape
    u = max(u0, u1)
    if kind == "dark":
        x, y = (np.arange(w) - w / 2) / h, (np.arange(h) - h * 0.52)[:, None] / h
        r = np.sqrt(x * x + y * y)
        open_ = 1.25 * (1 - u) ** 1.5
        f *= np.clip((open_ + 0.05 - r) / (0.12 + 0.35 * open_), 0, 1)[:, :, None] ** 1.5 * min(1.0, (1 - u) * 5)
    elif kind == "whip":   # a smear as wide as the camera turned in this frame
        a, b = (_place(kind, v, leaving)[1] * w for v in (u0, u1))
        wide, first = max(1, round(abs(a - b) * 1.3)), round(min(a, b))
        run = np.cumsum(np.concatenate([np.zeros((h, 1, 3), np.float64), f[:, _mirror(np.arange(w + wide) + first, w)]], 1), 1)
        f = ((run[:, wide:wide + w] - run[:, :w]) / wide).astype(np.float32)
    else:
        out = np.zeros_like(f)
        # as many looks as the fastest edge of the picture needs
        a, b = _place(kind, u0, leaving), _place(kind, u1, leaving)
        reach = (abs(a[0] - b[0]) / min(a[0], b[0]) * 0.5 + abs(a[1] - b[1])) * w
        m = int(np.clip(reach / 9, 1, SAMPLES * 2))
        for i in range(m):
            v = u0 + (u1 - u0) * (i + 0.5) / m
            s, dx = _place(kind, v, leaving)
            out += _look(f, s, dx, 0.06 * v ** 1.5 if kind == "tear" else 0.0)
        f = out / m
        if kind == "light":
            g = u ** 4
            f = f * (1 + 3 * g) + np.array([0.80, 0.95, 1.0], np.float32) * g
    return _eight(np.sqrt(np.clip(f, 0, 1)) * 255)


def _eight(f):
    """To 8 bits with a little noise, or a dark fade shows steps."""
    noise = np.random.default_rng(int(f[::97, ::89].sum()) % 2 ** 31).random(f.shape[:2], np.float32)
    return np.clip(f + noise[:, :, None], 0, 255).astype(np.uint8)


def frames_of(path, at, count, width, height, look):
    """A generator of `count` frames; the last one holds if the clip ends."""
    p = subprocess.Popen(["ffmpeg", "-v", "error", "-ss", f"{at:.4f}", "-t", f"{count / 60 + 0.5:.4f}", "-i", path, "-vf",
                          look + f"tpad=stop_mode=clone:stop_duration=12,trim=end_frame={count},scale=in_range=tv:in_color_matrix=bt709:out_range=pc,format=rgb24",
                          "-an", "-f", "rawvideo", "-"], stdout=subprocess.PIPE)
    size = width * height * 3
    for _ in range(count):
        raw = p.stdout.read(size)
        if len(raw) < size:
            break
        yield np.frombuffer(raw, np.uint8).reshape(height, width, 3)
    p.stdout.close()
    p.wait()


def write_part(out, clip, at, count, width, height, look, head=None, tail=None, before=None):
    """One shot with its moves. `before`: (clip, time) the shot before it goes on from, for head == "mix"."""
    enc = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{width}x{height}", "-r", "60", "-i", "-",
                            "-vf", "scale=out_range=tv:out_color_matrix=bt709,format=yuv420p", "-c:v", "libx264", "-preset", "veryfast", "-crf", "12",
                            "-color_range", "tv", "-colorspace", "bt709", out], stdin=subprocess.PIPE)
    old = list(frames_of(before[0], before[1], MIX, width, height, look)) if head == "mix" else []
    for i, f in enumerate(frames_of(clip, at, count, width, height, look)):
        if head == "mix" and i < len(old):
            u = (i + 1) / (MIX + 1)
            u = u * u * (3 - 2 * u)
            f = _eight(old[i].astype(np.float32) * (1 - u) + f.astype(np.float32) * u)
        elif head and head != "mix" and i < IN:
            f = moved(f, head, i, IN, False)
        if tail and i >= count - OUT:
            f = moved(f, tail, i - (count - OUT), OUT, True)
        enc.stdin.write(f.tobytes())
    enc.stdin.close()
    if enc.wait():
        raise RuntimeError(f"could not write {out}")


def title_card(out, title, sub, seconds, width, k, font):
    """A strip with a chapter's title: it opens from the middle, drifts a little nearer, and goes. Returns its height."""
    height = round(190 * k / 2) * 2
    big, small = ImageFont.truetype(font, round(66 * k)), ImageFont.truetype(font, round(27 * k))
    gap = 9 * k
    wide = sum(big.getlength(c) for c in title) + gap * (len(title) - 1)
    layer = Image.new("L", (width, height))
    d, x = ImageDraw.Draw(layer), (width - wide) / 2
    for c in title:
        d.text((x, 92 * k), c, 255, big, anchor="ls")
        x += big.getlength(c) + gap
    under = Image.new("L", (width, height))
    ImageDraw.Draw(under).text((width / 2, 152 * k), sub, 255, small, anchor="ms")
    enc = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{width}x{height}", "-r", "60", "-i", "-",
                            "-c:v", "png", "-pix_fmt", "rgba", out], stdin=subprocess.PIPE)
    half = wide / 2 + 20 * k
    off = np.abs(np.arange(width) - width / 2) / half
    n = round(seconds * 60)
    for i in range(n):
        t, left = i / 60, (n - 1 - i) / 60
        go = 1 - (1 - min(t / 0.9, 1)) ** 3
        end = min(left / 0.35, 1.0)
        s = 1 + 0.035 * t / seconds
        cx, cy = width / 2, 70 * k
        at = (1 / s, 0, cx - cx / s, 0, 1 / s, cy - cy / s)
        top = np.asarray(layer.transform(layer.size, Image.AFFINE, at, Image.BICUBIC), np.float32) / 255
        top = top * np.clip((go * 1.35 - off) / 0.35, 0, 1)
        low = np.asarray(under, np.float32) / 255 * np.clip((t - 0.45) / 0.4, 0, 1)
        line = np.zeros_like(top)
        y = round(114 * k)
        line[y:y + max(1, round(1.5 * k))] = np.clip((go - off) / 0.25, 0, 1) * 0.85
        ink = np.maximum(np.maximum(top, low), line)
        dark = Image.fromarray((ink * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(7 * k))
        dark = np.clip(np.asarray(dark, np.float32) / 255 * 1.5, 0, 0.75)
        alpha = ink + dark * (1 - ink)
        rgba = np.empty((height, width, 4), np.float32)
        tint = np.where(line > np.maximum(top, low), 1.0, 0.0)
        for c, v in enumerate((0.55, 0.9, 1.0)):
            rgba[:, :, c] = (1 - tint * (1 - v)) * ink / np.maximum(alpha, 1e-4)
        rgba[:, :, 3] = alpha * end
        enc.stdin.write((np.clip(rgba, 0, 1) * 255).astype(np.uint8).tobytes())
    enc.stdin.close()
    enc.wait()
    return height


def whoosh(rng, kind, rate):
    """The air of a move, loudest at the cut: 0.9 s, the cut at 0.45."""
    n = int(rate * 0.9)
    t = np.arange(n) / rate - 0.45
    f = np.fft.rfftfreq(n, 1 / rate)
    out = np.zeros((2, n))
    low, high = {"dark": (60, 260), "whip": (350, 2600)}.get(kind, (160, 1300))
    for side in range(2):
        spec = np.fft.rfft(rng.standard_normal(n))
        for share, mid in ((0.6, low), (1.0, (low * high) ** 0.5), (0.7, high)):
            band = np.fft.irfft(spec * np.exp(-(np.log(np.maximum(f, 1) / mid) / 0.55) ** 2), n)
            late = 0.05 * np.log(mid / low) / np.log(high / low)   # the bright part comes last before the cut
            out[side] += share * band / max(band.std(), 1e-9) * np.exp(-((t + 0.05 - late) / np.where(t < 0, 0.17, 0.11)) ** 2)
    if kind == "whip":
        pan = np.clip(0.5 + t * 1.4, 0.15, 0.85)
        out *= np.stack([np.sqrt(1 - pan), np.sqrt(pan)]) * 1.4
    return (out * 0.05).astype(np.float32)
