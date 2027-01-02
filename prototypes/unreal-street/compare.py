"""Godot on the left, Unreal on the right: the same street from the same cameras. Needs both shots/ folders."""
from PIL import Image, ImageDraw, ImageFont
G, U = '../neon-street/shots/', 'shots/'
rows = [('street', 'street', 'Street level'), ('talk_over', 'over', 'Conversation'), ('talk_orb', 'orb', 'Close-up of him')]
W, H, T = 960, 540, 44
s = Image.new('RGB', (W * 2 + 8, (H + 8) * len(rows) + T), (14, 14, 16)); d = ImageDraw.Draw(s); f = ImageFont.truetype('arial.ttf', 26)
d.text((16, 8), 'Godot', font=f, fill='white'); d.text((W + 24, 8), 'Unreal (people are blank stand-ins)', font=f, fill='white')
for i, (g, u, n) in enumerate(rows):
    for k, p in enumerate((G + g, U + u)):
        im = Image.open(p + '.png').convert('RGB'); w, h = im.size; c = min(w / 16, h / 9); cw, ch = int(c * 16), int(c * 9)
        s.paste(im.crop(((w - cw) // 2, (h - ch) // 2, (w + cw) // 2, (h + ch) // 2)).resize((W, H), Image.LANCZOS), (k * (W + 8), T + i * (H + 8)))
    d.text((16, T + i * (H + 8) + 8), n, font=f, fill='white', stroke_width=2, stroke_fill='black')
s.save('pictures/godot-and-unreal.jpg', quality=88)
