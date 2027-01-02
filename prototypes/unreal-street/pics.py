# python pics.py out.jpg a.png b.png ...   pictures side by side, two across
import sys; from PIL import Image
o, f = sys.argv[1], sys.argv[2:]; I = [Image.open(x).convert('RGB') for x in f]; w = 1000; h = int(w * I[0].height / I[0].width); S = Image.new('RGB', (w * 2, h * ((len(I) + 1) // 2)))
for n, i in enumerate(I): S.paste(i.resize((w, h)), ((n % 2) * w, n // 2 * h))
S.save(o, quality=88)
