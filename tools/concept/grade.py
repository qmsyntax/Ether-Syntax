"""Give a sketch the light of the two approved men: deep teal haze, warm amber on skin and lamps, soft glow, film grain.
python grade.py <in.png> <out.jpg> [top fraction to keep, e.g. 0.62]"""
import sys
import numpy as np
from PIL import Image, ImageFilter
im = Image.open(sys.argv[1]).convert('RGB'); W, H = im.size
if len(sys.argv) > 3:
    k = float(sys.argv[3]); im = im.crop((round(W * (1 - k) / 2), 0, round(W * (1 + k) / 2), round(H * k))).resize((W, H), Image.LANCZOS)
a = np.asarray(im, np.float32) / 255
L = (a @ np.float32([.3, .59, .11]))[..., None]
warm = np.asarray(Image.fromarray((np.clip((a[..., 0] - a[..., 2]) * 3.2 - .12, 0, 1) * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(3)), np.float32)[..., None] / 255
c = a + (a - L) * .25
teal = L * np.float32([.42, 1.06, 1.12]) + np.float32([-.012, .012, .03])
amber = c * np.float32([1.14, .98, .78])
c = (1 - warm) * (c * .38 + teal * .62) + warm * (c * .45 + amber * .55)
c = np.clip(c, 0, 1); c = c * .5 + (c * c * (3 - 2 * c)) * .5
g = np.asarray(Image.fromarray((np.clip(c, 0, 1) * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(22)), np.float32) / 255
c = 1 - (1 - c) * (1 - g * .16)
y, x = np.mgrid[0:H, 0:W]; c *= (1 - .38 * np.clip(np.hypot((x / W - .5) * 1.1, y / H - .45) - .3, 0, 1) ** 1.2 * 1.6)[..., None]
c += np.random.default_rng(1).normal(0, .014, (H, W, 1))
Image.fromarray((np.clip(c, 0, 1) * 255).astype('uint8')).save(sys.argv[2], quality=93)
