"""Does the mouth follow the voice? Compares how open the jaw is with how loud the recording is, and counts blinks."""
import unreal, bisect, wave, struct, math, os
A = unreal.AnimationLibrary; a = unreal.load_asset('/Game/Voice/Talk'); n = [str(x) for x in A.get_animation_curve_names(a, unreal.RawCurveTrackTypes.RCT_FLOAT)]
f = wave.open(os.path.join(unreal.Paths.convert_relative_path_to_full(unreal.Paths.project_dir()), 'voice', 'line.wav')); sr = f.getframerate(); d = struct.unpack('<%dh' % f.getnframes(), f.readframes(f.getnframes()))
def curve(k): t, v = A.get_float_keys(a, k); return list(t), list(v)
def at(c, x):
    t, v = c; i = bisect.bisect_right(t, x)
    return v[0] if i == 0 else v[-1] if i == len(t) else v[i - 1] + (v[i] - v[i - 1]) * (x - t[i - 1]) / max(1e-6, t[i] - t[i - 1])
jaw = [k for k in n if 'jawopen' in k.lower()]; bl = [k for k in n if 'blinkl' in k.lower()]; unreal.log('NEON %d face controls; jaw %s blink %s' % (len(n), jaw[:3], bl[:3]))
J = curve(jaw[0]); D = len(d) / sr; st = .05; xs = [i * st for i in range(int(D / st))]; loud = [math.sqrt(sum(s * s for s in d[int(x * sr):int((x + st) * sr):4]) / (st * sr / 4)) for x in xs]
def corr(p, q): mp, mq = sum(p) / len(p), sum(q) / len(q); return sum((x - mp) * (y - mq) for x, y in zip(p, q)) / math.sqrt(sum((x - mp) ** 2 for x in p) * sum((y - mq) ** 2 for y in q))
best = max(((corr(loud, [at(J, max(0, x + l)) for x in xs]), l) for l in [k * .05 for k in range(-10, 11)])); wrong = corr(loud, [at(J, (x + D / 2) % D) for x in xs]); q = [l < 200 for l in loud]
unreal.log('NEON mouth follows voice: %.2f at lag %+.2f s (%.2f with the sound half the line out)' % (best[0], best[1], wrong)); jv = [at(J, x) for x in xs]
unreal.log('NEON jaw open: %.3f while speaking, %.3f in the pauses' % (sum(v for v, s in zip(jv, q) if not s) / max(1, q.count(False)), sum(v for v, s in zip(jv, q) if s) / max(1, q.count(True))))
if bl:
    t, v = curve(bl[0]); c = [t[i] for i in range(1, len(v)) if v[i] > .5 >= v[i - 1]]; unreal.log('NEON blinks %d at %s' % (len(c), ['%.1f' % x for x in c]))
