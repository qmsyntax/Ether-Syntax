"""The person: Godot's hero on the left, Unreal's on the right, from the same place."""
from PIL import Image, ImageDraw, ImageFont
W, H, T = 960, 540, 44; s = Image.new('RGB', (W * 2 + 8, T + H), (14, 14, 16)); d = ImageDraw.Draw(s); f = ImageFont.truetype('arial.ttf', 26)
for k, (n, p) in enumerate((('Godot', '../neon-street/shots/talk_hero.png'), ('Unreal', 'shots/hero.png'))):
    im = Image.open(p).convert('RGB'); w, h = im.size; c = min(w / 16, h / 9); cw, ch = int(c * 16), int(c * 9)
    s.paste(im.crop(((w - cw) // 2, (h - ch) // 2, (w + cw) // 2, (h + ch) // 2)).resize((W, H), Image.LANCZOS), (k * (W + 8), T)); d.text((k * (W + 8) + 16, 8), n, font=f, fill='white')
s.save('pictures/people-godot-and-unreal.jpg', quality=90)
