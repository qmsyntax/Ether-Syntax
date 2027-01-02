"""Change one small part of a sketch and leave every other pixel alone (Z-Image on Brent's ComfyUI).
python inpaint.py <in.png> <out.png> <crop x0,y0,x1,y1> <mask x0,y0,x1,y1, in the picture's pixels> <seed> <prompt> [denoise, .95] [smooth, 0]
smooth: blur the grain away before repainting (a gentle repaint turns grain into water drops) and lay new grain on after.
A mask of more than four numbers is an outline: x,y,x,y,x,y...
The crop is blown up to 1024 so a small face gets real detail, repainted inside the soft mask, and pasted back."""
import json, sys, time, urllib.parse, urllib.request
from io import BytesIO
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter
HOST = 'http://192.168.1.53:8188'
src, out, crop, box, seed, text = sys.argv[1:7]; denoise = float(sys.argv[7]) if len(sys.argv) > 7 else .95; smooth = float(sys.argv[8]) if len(sys.argv) > 8 else 0; crop = tuple(map(int, crop.split(','))); box = tuple(map(int, box.split(',')))
im = Image.open(src).convert('RGB'); part = im.crop(crop).resize((1024, 1024), Image.LANCZOS); k = 1024 / (crop[2] - crop[0])
mask = Image.new('L', (1024, 1024)); pts = [(v - crop[i % 2]) * k for i, v in enumerate(box)]
if len(box) > 4: ImageDraw.Draw(mask).polygon(pts, fill=255)
else: ImageDraw.Draw(mask).rounded_rectangle(pts, 50, fill=255)
soft = mask.filter(ImageFilter.GaussianBlur(14))

def upload(img, name):
    b = 'x7f3conceptboundary'; f = BytesIO(); img.save(f, 'PNG')
    body = (f'--{b}\r\nContent-Disposition: form-data; name="overwrite"\r\n\r\ntrue\r\n--{b}\r\nContent-Disposition: form-data; name="image"; filename="{name}"\r\nContent-Type: image/png\r\n\r\n').encode() + f.getvalue() + f'\r\n--{b}--\r\n'.encode()
    return json.load(urllib.request.urlopen(urllib.request.Request(HOST + '/upload/image', body, {'Content-Type': 'multipart/form-data; boundary=' + b}), timeout=30))['name']

tag = f'ether-inpaint-{abs(hash(out)) % 10**8}'
n = lambda c, **i: {'class_type': c, 'inputs': i}
g = {'vae': n('VAELoader', vae_name='ae.safetensors'), 'm': n('UNETLoader', unet_name='z_image_turbo_int8_convrot.safetensors', weight_dtype='default'),
     'clip': n('CLIPLoader', clip_name='qwen_3_4b_fp8_mixed.safetensors', type='lumina2'), 'ms': n('ModelSamplingAuraFlow', model=['m', 0], shift=3.0),
     'pos': n('CLIPTextEncode', clip=['clip', 0], text=text), 'neg': n('ConditioningZeroOut', conditioning=['pos', 0]),
     'img': n('LoadImage', image=upload(part.filter(ImageFilter.MedianFilter(3)).filter(ImageFilter.GaussianBlur(smooth)) if smooth else part, tag + '.png')), 'mk': n('LoadImageMask', image=upload(soft.convert('RGB'), tag + '-m.png'), channel='red'),
     'enc': n('VAEEncode', pixels=['img', 0], vae=['vae', 0]), 'lat': n('SetLatentNoiseMask', samples=['enc', 0], mask=['mk', 0]),
     's': n('KSampler', model=['ms', 0], seed=int(seed), steps=10, cfg=1.0, sampler_name='res_multistep', scheduler='simple', positive=['pos', 0], negative=['neg', 0], latent_image=['lat', 0], denoise=denoise),
     'dec': n('VAEDecode', samples=['s', 0], vae=['vae', 0]), 'save': n('SaveImage', images=['dec', 0], filename_prefix='concept/ether')}
r = urllib.request.Request(HOST + '/prompt', json.dumps({'front': True, 'prompt': g}).encode(), {'Content-Type': 'application/json'})
try: pid = json.load(urllib.request.urlopen(r, timeout=30))['prompt_id']
except urllib.error.HTTPError as e: sys.exit(e.read().decode()[:1500])
while True:
    h = json.load(urllib.request.urlopen(HOST + '/history/' + pid, timeout=60))
    if pid in h: break
    time.sleep(.5)
ims = [i for o in h[pid]['outputs'].values() for i in o.get('images', [])]
if not ims: sys.exit(json.dumps(h[pid]['status'])[:900])
new = Image.open(BytesIO(urllib.request.urlopen(HOST + '/view?' + urllib.parse.urlencode({q: ims[0][q] for q in ('filename', 'subfolder', 'type')}), timeout=60).read())).convert('RGB')
if smooth:  # the contrast a gentle repaint loses, and grain
    R, _, B = new.split(); warm = ImageChops.subtract(R, B).point(lambda v: min(255, v * 6)).filter(ImageFilter.GaussianBlur(8))
    new = Image.composite(ImageEnhance.Contrast(ImageEnhance.Color(new).enhance(1.25)).enhance(1.12), new, warm); new = ImageChops.add(new, Image.effect_noise(new.size, 9).convert('RGB'), 1, -128)
done = Image.composite(new, part, soft); w = crop[2] - crop[0]
im.paste(done.resize((w, w), Image.LANCZOS), crop[:2], mask.filter(ImageFilter.GaussianBlur(22)).point(lambda v: min(255, v * 2)).resize((w, w))); im.save(out); done.save(out.replace('.png', '-close.png'))
