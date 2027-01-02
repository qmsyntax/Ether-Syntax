"""Concept sketches on Brent's own ComfyUI (192.168.1.53:8188). Exploration only: nothing here is a game asset.

python concept_art.py <out dir> [--model=zimage|chroma] [--only=name,...] [--seeds=1,2] [--style=style_grunge] [--size=832x1216] [--negative=negative_cast] [--front=1]
Prompts are in concept_prompts.json. No franchise, artist or real person's name goes in a prompt; people are adults.
"""
import json, sys, time, urllib.parse, urllib.request
from pathlib import Path
HOST = 'http://192.168.1.53:8188'
opt = dict(a[2:].split('=', 1) for a in sys.argv[2:] if a.startswith('--'))
out = Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
P = json.loads((Path(__file__).parent / 'concept_prompts.json').read_text(encoding='utf-8'))
model = opt.get('model', 'zimage')

def post(path, d):
    r = urllib.request.Request(HOST + path, json.dumps(d).encode(), {'Content-Type': 'application/json'})
    try: return json.load(urllib.request.urlopen(r, timeout=30))
    except urllib.error.HTTPError as e: sys.exit(e.read().decode()[:1500])
get = lambda path: urllib.request.urlopen(HOST + path, timeout=60).read()

def graph(text, seed, w, h):
    n = lambda c, **i: {'class_type': c, 'inputs': i}
    g = {'vae': n('VAELoader', vae_name='ae.safetensors'), 'lat': n('EmptySD3LatentImage', width=w, height=h, batch_size=1),
         'pos': n('CLIPTextEncode', clip=['clip', 0], text=text),
         'dec': n('VAEDecode', samples=['s', 0], vae=['vae', 0]), 'save': n('SaveImage', images=['dec', 0], filename_prefix='concept/ether')}
    if model == 'zimage':
        g |= {'m': n('UNETLoader', unet_name='z_image_turbo_int8_convrot.safetensors', weight_dtype='default'),
              'clip': n('CLIPLoader', clip_name='qwen_3_4b_fp8_mixed.safetensors', type='lumina2'),
              'ms': n('ModelSamplingAuraFlow', model=['m', 0], shift=3.0), 'neg': n('ConditioningZeroOut', conditioning=['pos', 0]),
              's': n('KSampler', model=['ms', 0], seed=seed, steps=9, cfg=1.0, sampler_name='res_multistep', scheduler='simple', positive=['pos', 0], negative=['neg', 0], latent_image=['lat', 0], denoise=1.0)}
    else:
        g |= {'m': n('UnetLoaderGGUF', unet_name='Chroma1-HD-Q6_K.gguf'), 'clip': n('CLIPLoader', clip_name='t5xxl_fp8_e4m3fn.safetensors', type='chroma'),
              'ms': n('ModelSamplingAuraFlow', model=['m', 0], shift=1.0), 'neg': n('CLIPTextEncode', clip=['clip', 0], text=P[opt.get('negative', 'negative')]),
              's': n('KSampler', model=['ms', 0], seed=seed, steps=26, cfg=3.8, sampler_name='euler', scheduler='beta', positive=['pos', 0], negative=['neg', 0], latent_image=['lat', 0], denoise=1.0)}
    return g

jobs = []
for name, t in P['scenes'].items():
    if 'only' in opt and name not in opt['only'].split(','): continue
    for s in map(int, opt.get('seeds', '1,2').split(',')):
        jobs.append((name, s, post('/prompt', {'front': 'front' in opt, 'prompt': graph(t + ' ' + P[opt.get('style', 'style')], 1000 + s * 77, *map(int, opt.get('size', '1344x768').split('x')))})['prompt_id']))
for name, s, pid in jobs:
    while True:
        h = json.loads(get('/history/' + pid))
        if pid in h: break
        time.sleep(1)
    im = [i for o in h[pid]['outputs'].values() for i in o.get('images', [])]
    if not im: print(name, s, 'FAILED', json.dumps(h[pid]['status'])[:700]); continue
    f = out / f'{name}-{model}-{s}.png'; f.write_bytes(get('/view?' + urllib.parse.urlencode({k: im[0][k] for k in ('filename', 'subfolder', 'type')}))); print(f.name)
