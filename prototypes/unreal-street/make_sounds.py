"""The fight's sounds, made from noise and tones (nothing downloaded). python make_sounds.py -> sounds/*.wav"""
import numpy as np, wave, os
SR = 44100; R = np.random.default_rng(4); here = os.path.dirname(os.path.abspath(__file__))
def t(s): return np.arange(int(SR * s)) / SR
def noise(s): return R.standard_normal(int(SR * s))
def low(x, hz):   # steep enough low-pass, done on the whole sound at once
    f = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(f / (1 + (q / hz) ** 4), len(x))
def high(x, hz): return x - low(x, hz)
def dec(s, k): return np.exp(-t(s) * k)
def sweep(s, a, b, p=1): x = t(s); f = a + (b - a) * (x / s) ** p; return np.sin(2 * np.pi * np.cumsum(f) / SR)
def room(x, wet=.25, s=.7):   # a wet street: noise tail
    ir = low(noise(s), 3500) * dec(s, 7); n = len(x) + len(ir); y = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n); y /= np.abs(y).max() + 1e-9; z = np.zeros(n); z[:len(x)] = x / (np.abs(x).max() + 1e-9); return z + y * wet
def save(n, x, peak=.8):
    x = np.tanh(x / (np.abs(x).max() + 1e-9) * 1.4); x = x / np.abs(x).max() * peak; k = min(200, len(x) // 4)
    if n != 'rain': x[-k:] *= np.linspace(1, 0, k)
    f = wave.open(os.path.join(here, 'sounds', n + '.wav'), 'wb'); f.setparams((1, 2, SR, 0, 'NONE', '')); f.writeframes((x * 32767).astype('<i2').tobytes()); f.close()
save('pistol', room(high(noise(.16), 500) * dec(.16, 38) + sweep(.16, 210, 48, .4) * dec(.16, 22) * 1.5, .35))
save('rifle', room(high(noise(.12), 900) * dec(.12, 45) + sweep(.12, 520, 90, .3) * dec(.12, 30), .28), .55)
save('hit', low(noise(.09), 1600) * dec(.09, 50) + sweep(.09, 160, 60) * dec(.09, 35))
save('head', np.sin(2 * np.pi * 1850 * t(.14)) * dec(.14, 34) + np.sin(2 * np.pi * 2770 * t(.14)) * dec(.14, 44) * .6 + high(noise(.14), 3000) * dec(.14, 80), .6)
save('wall', high(noise(.1), 1800) * dec(.1, 60), .3)
save('shove', room(low(noise(.5), 420) * dec(.5, 7) + sweep(.5, 130, 28, .5) * dec(.5, 6) * 1.6 + high(noise(.5), 2500) * dec(.5, 30) * .3, .4), .95)
save('float', room(sweep(.9, 110, 620, 2) * np.minimum(1, t(.9) * 4) * dec(.9, 1.2) + sweep(.9, 165, 934, 2) * .5 * np.minimum(1, t(.9) * 3), .5), .55)
save('slam', room(low(noise(.35), 700) * dec(.35, 14) * 1.4 + sweep(.35, 95, 30) * dec(.35, 10) * 1.6, .3), .95)
save('hurt', low(noise(.2), 900) * dec(.2, 20) + sweep(.2, 300, 90) * dec(.2, 18), .7)
save('charge', sweep(.8, 70, 190, 2) * np.minimum(1, t(.8) * 2) * (1 + .4 * np.sin(2 * np.pi * 27 * t(.8))), .5)
save('swing', high(low(noise(.28), 1600), 250) * np.sin(np.pi * t(.28) / .28) ** 2, .5)
c = np.zeros(int(SR * 1.3))
for a, f in ((.05, 1400), (.38, 900), (.95, 1700)): n = int(a * SR); k = high(noise(.05), f) * dec(.05, 90) + np.sin(2 * np.pi * f * t(.05)) * dec(.05, 90); c[n:n + len(k)] += k
save('reload', c, .45)
save('empty', high(noise(.04), 2500) * dec(.04, 120), .35); save('step', low(noise(.11), 700) * dec(.11, 45) + high(noise(.11), 4000) * dec(.11, 30) * .25, .22)
save('pop', room(high(noise(.3), 1200) * dec(.3, 16) + sweep(.3, 1500, 200, .4) * dec(.3, 12), .5), .8); save('dodge', high(low(noise(.3), 2200), 350) * np.sin(np.pi * t(.3) / .3), .35)
v = np.concatenate([np.sign(np.sin(2 * np.pi * f * t(.055))) * .4 + np.sin(2 * np.pi * f * 1.5 * t(.055)) for f in (330, 247, 294)]); save('orb', room(v, .3, .4), .3)
s = 6.; x = low(noise(s), 5200) * .5 + high(noise(s), 2500) * .22 + low(noise(s), 130) * 2.2; d = np.zeros(len(x))
for _ in range(900): n = R.integers(0, len(x) - 900); d[n:n + 900] += np.sin(2 * np.pi * R.uniform(900, 3200) * np.arange(900) / SR) * np.exp(-np.arange(900) / 120) * R.uniform(.05, .35)
x += d; k = int(SR * .5); x[:k] = x[:k] * np.linspace(0, 1, k) + x[-k:] * np.linspace(1, 0, k); save('rain', x[:-k], .32)
