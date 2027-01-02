# python mix.py <log> <frames> <out.wav>   lays every sound the fight asked for on one track, at the moment it asked
import re, sys, wave, numpy as np
R = 44100; n = int(int(sys.argv[2]) / 30 * R); T = np.zeros((n, 2)); C = {}
def load(k):
    if k not in C: w = wave.open(f'sounds/{k}.wav'); C[k] = np.frombuffer(w.readframes(w.getnframes()), '<i2') / 32768
    return C[k]
def put(k, t, v, p=1, pan=0):
    s = load(k); s = np.interp(np.arange(0, len(s) - 1, p), np.arange(len(s)), s); a = int(t * R); m = min(len(s), n - a)
    if a < 0 or m < 1: return
    T[a:a + m, 0] += s[:m] * v * (1 - max(0, pan) * .6); T[a:a + m, 1] += s[:m] * v * (1 + min(0, pan) * .6)
L = len(load('rain')) / R
for i in range(int(n / R / L) + 1): put('rain', i * L, .5)
k = 0
for m in re.finditer(r'NEON SND (\S+) (\w+) (\S+) (\S+) (\S+)', open(sys.argv[1], encoding='utf-8', errors='ignore').read()): put(m[2], float(m[1]), float(m[3]), float(m[4]), float(m[5])); k += 1
T = np.tanh(T * 1.1) * .9; w = wave.open(sys.argv[3], 'w'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(R); w.writeframes((T * 32767).astype('<i2').tobytes()); print(k, 'sounds,', round(n / R, 1), 's, loudest', round(float(abs(T).max()), 2))
