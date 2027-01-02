"""Street textures. Pictures come from Brent's own ComfyUI (Z-Image-Turbo); signs are drawn here. Each surface also gets
a normal and a roughness map worked out from its picture. python make_textures.py [name ...]   (no names = the missing ones)"""
import io, json, sys, time, urllib.parse, urllib.request
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
HOST, OUT = 'http://192.168.1.53:8188', Path(__file__).parent / 'street/tex'; OUT.mkdir(parents=True, exist_ok=True)
FLAT = ' Perfectly flat orthographic front view filling the whole frame, even overcast lighting, no perspective, no sky, no street, no people, photographic game texture, extremely dirty, soot streaks, rust, water stains, no lettering.'
F = {
 'facade_a': 'Filthy concrete tenement wall with four small barred windows, fat rusty pipes, bundled black cables, metal junction boxes and old air conditioners.',
 'facade_b': 'Wall of riveted rusted steel plates retrofitted with layers of ducts, vents, valves and cable trays, one small grated window.',
 'facade_c': 'Blackened brick apartment wall with six windows, some boarded, some with torn curtains, drainpipes, a broken fire ladder.',
 'facade_d': 'Stacked prefabricated container housing units of corrugated metal, tiny shuttered windows, patched sheet metal, dripping cables.',
 'facade_e': 'Dark industrial machine wall, large ventilation fans behind grilles, thick insulated pipes, gauges, oil stains.',
 'shop_a': 'Closed rolling steel shutter of a small shop covered in scratched paint and grime, with a metal frame and pipes at each side.',
 'shop_b': 'Cramped repair shop front with a dirty glass window full of old electronic parts and circuit boards, metal door, warm dim light inside.',
 'rust': 'Plain sheet of dark corroded painted metal, peeling black paint, orange rust.', 'concrete': 'Plain rough dark stained wet concrete surface, cracks and grime.',
 'ground': 'Top down view of old wet black asphalt with patched repairs, cracks, embedded grit, scattered flattened litter.',
 'tarp': 'Plain sheet of dirty translucent pale blue plastic tarpaulin with creases, stains and repaired tears.'}
P = {
 'screen_hand': 'Giant advertising image, an elegant pale adult hand holding up a flawless glossy white sphere with a thin glowing ring round it, soft cyan studio background, 1980s product photography, soft focus, no text.',
 'screen_eye': 'Giant advertising image, extreme close up of the serene closed eyes and cheek of an adult woman asleep, pale cyan light, 1980s perfume commercial, soft focus, no text.',
 'poster_1': 'Torn dirty street poster, bold graphic print of a boxing match between two adult fighters, faded red and black, no text.', 'poster_2': 'Torn dirty street poster, graphic print of a giant steaming noodle bowl, faded orange and teal, no text.',
 'poster_3': 'Torn dirty street poster, stern propaganda print of a white tower radiating light over a dark city, no text.', 'poster_4': 'Torn dirty street poster, graphic print of a missing old robot sphere, grainy photocopy, no text.'}
n = lambda c, **i: {'class_type': c, 'inputs': i}
def queue(text, seed, w, h):
    g = {'m': n('UNETLoader', unet_name='z_image_turbo_int8_convrot.safetensors', weight_dtype='default'), 'clip': n('CLIPLoader', clip_name='qwen_3_4b_fp8_mixed.safetensors', type='lumina2'),
         'vae': n('VAELoader', vae_name='ae.safetensors'), 'ms': n('ModelSamplingAuraFlow', model=['m', 0], shift=3.0), 'pos': n('CLIPTextEncode', clip=['clip', 0], text=text), 'neg': n('ConditioningZeroOut', conditioning=['pos', 0]),
         'lat': n('EmptySD3LatentImage', width=w, height=h, batch_size=1), 's': n('KSampler', model=['ms', 0], seed=seed, steps=9, cfg=1.0, sampler_name='res_multistep', scheduler='simple', positive=['pos', 0], negative=['neg', 0], latent_image=['lat', 0], denoise=1.0),
         'dec': n('VAEDecode', samples=['s', 0], vae=['vae', 0]), 'save': n('SaveImage', images=['dec', 0], filename_prefix='concept/street')}
    return json.load(urllib.request.urlopen(urllib.request.Request(HOST + '/prompt', json.dumps({'prompt': g}).encode(), {'Content-Type': 'application/json'}), timeout=30))['prompt_id']
def fetch(pid):
    while True:
        h = json.load(urllib.request.urlopen(HOST + '/history/' + pid, timeout=30))
        if pid in h: break
        time.sleep(.5)
    im = [i for o in h[pid]['outputs'].values() for i in o.get('images', [])][0]
    return Image.open(io.BytesIO(urllib.request.urlopen(HOST + '/view?' + urllib.parse.urlencode({k: im[k] for k in ('filename', 'subfolder', 'type')}), timeout=60).read())).convert('RGB')
def tile(im):                                          # cross-fade with itself shifted half way, so edges meet
    a = np.asarray(im, float); b = np.roll(a, (a.shape[0] // 2, a.shape[1] // 2), (0, 1)); y, x = np.mgrid[0:1:a.shape[0] * 1j, 0:1:a.shape[1] * 1j]
    w = np.clip((np.maximum(abs(x - .5), abs(y - .5)) * 2 - .62) / .3, 0, 1)[..., None]; w = w * w * (3 - 2 * w); return Image.fromarray((a * (1 - w) + b * w).astype('uint8'))
def maps(name, im, depth):
    im.save(OUT / f'{name}.jpg', quality=90); g = np.asarray(im.convert('L').filter(ImageFilter.GaussianBlur(1.2)), float) / 255; big = np.asarray(im.convert('L').filter(ImageFilter.GaussianBlur(10)), float) / 255
    h = g * .6 + big * .8; dy, dx = np.gradient(h); v = np.dstack([-dx * depth, dy * depth, np.ones_like(h)]); v /= np.linalg.norm(v, axis=2, keepdims=True); Image.fromarray(((v * .5 + .5) * 255).astype('uint8')).save(OUT / f'{name}_n.png')
    Image.fromarray((np.clip(.3 + .75 * g, 0, 1) * 255).astype('uint8')).save(OUT / f'{name}_r.png')
def sign(name, text, font, col, vertical=False, size=150):
    f = ImageFont.truetype('C:/Windows/Fonts/' + font, size); t = '\n'.join(text) if vertical else text; d = ImageDraw.Draw(Image.new('L', (9, 9))); b = d.multiline_textbbox((0, 0), t, font=f, align='center', spacing=10, stroke_width=7); w, h = int(b[2] - b[0]) + 90, int(b[3] - b[1]) + 90
    m = Image.new('L', (w, h)); dr = ImageDraw.Draw(m); dr.multiline_text((45 - b[0], 45 - b[1]), t, font=f, fill=0, stroke_width=7, stroke_fill=255, align='center', spacing=10); dr.rounded_rectangle((14, 14, w - 15, h - 15), 26, outline=255, width=7)
    core = np.asarray(m.filter(ImageFilter.GaussianBlur(1.3)), float)[..., None] / 255; halo = np.asarray(m.filter(ImageFilter.GaussianBlur(16)), float)[..., None] / 255; c = np.array(col, float)
    Image.fromarray(np.clip(core * (c * .55 + 255 * .45) + halo * c * .9 + c * .03, 0, 255).astype('uint8')).save(OUT / f'sign_{name}.png')
if __name__ == '__main__':
    want = sys.argv[1:]; todo = [(k, v + FLAT, 1024, 1024) for k, v in F.items()] + [(k, v, *((1280, 896) if k.startswith('screen') else (704, 1024))) for k, v in P.items()]
    todo = [t for t in todo if (t[0] in want if want else not (OUT / f'{t[0]}.jpg').exists())]; jobs = [(t[0], queue(t[1], 4242 + len(want) * 7, t[2], t[3])) for t in todo]
    for name, pid in jobs:
        im = fetch(pid)
        if name in P: im.save(OUT / f'{name}.jpg', quality=90)
        else: maps(name, tile(im) if name in ('rust', 'concrete', 'ground', 'tarp') else im, 9)
        print(name, flush=True)
    pink, cyan, amber, red, white, green = (255, 60, 140), (40, 225, 235), (255, 150, 40), (255, 45, 35), (190, 225, 255), (70, 255, 150)
    for a in [('noodles', 'NOODLES', 'impact.ttf', amber), ('pawn', 'PAWN', 'impact.ttf', pink, True), ('scrap', 'WE BUY SCRAP', 'impact.ttf', red), ('hotel', 'HOTEL', 'impact.ttf', cyan, True), ('open', 'OPEN', 'impact.ttf', green), ('repair', '修理', 'YuGothB.ttc', cyan, True), ('men', '麺', 'YuGothB.ttc', red), ('pharmacy', '薬局', 'YuGothB.ttc', green, True), ('bar', '酒場', 'YuGothB.ttc', pink, True), ('rooms', 'ROOMS', 'impact.ttf', white)]: sign(*a)
