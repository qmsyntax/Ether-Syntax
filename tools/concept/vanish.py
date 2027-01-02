"""Make part of a figure look like optical camouflage: the empty street shows through it, bent like glass, with cyan edges.
python vanish.py <figure.png> <empty background.png> <out.png> <x where it starts> <y where it starts> [outline of his body: x,y,x,y,...]"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
fig, bg, out, x0, y0 = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4]), int(sys.argv[5])
F = Image.open(fig).convert('RGB'); a = np.asarray(F, float); b = np.asarray(Image.open(bg).convert('RGB'), float); h, w = a.shape[:2]
g = np.asarray(F.convert('L').filter(ImageFilter.GaussianBlur(2)), float); gy, gx = np.gradient(g)
Y, X = np.mgrid[0:h, 0:w]  # the folds of his clothes bend what is seen through him
glass = b[np.clip(Y + gy * 5, 0, h - 1).astype(int), np.clip(X + gx * 5 + 5 * np.sin(Y / 17), 0, w - 1).astype(int)]
edge = np.clip(np.hypot(gx, gy) / 9, 0, 1)[..., None]; glass = glass * 1.06 + edge * np.array([70, 175, 190]) * .55
rng = np.random.default_rng(4); n = lambda s: np.kron(rng.random((h // s + 1, w // s + 1)), np.ones((s, s)))[:h, :w]
d = np.minimum(X - x0, (Y - y0) * 1.3) + (n(26) - .5) * 90 + (n(11) - .5) * 60  # broken into squares where it starts
m = np.clip(d / 14 + .5, 0, 1)[..., None]; rim = np.clip(1 - np.abs(d) / 9, 0, 1)[..., None] * np.array([40, 120, 130]) * .6
if len(sys.argv) > 6:
    M = Image.new('L', (w, h)); ImageDraw.Draw(M).polygon([int(v) for v in sys.argv[6].split(',')], fill=255)
    k = np.asarray(M.filter(ImageFilter.GaussianBlur(5)), float)[..., None] / 255; m = m * k; rim = rim * k
Image.fromarray(np.clip(a * (1 - m) + glass * m + rim, 0, 255).astype('uint8')).save(out)
