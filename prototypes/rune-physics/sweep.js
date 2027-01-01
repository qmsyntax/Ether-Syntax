{
const L = [], out = s => L.push(s), pct = (a, b) => (100 * a / b).toFixed(1) + '%';
try {
  const R = RP.ALL, run = RP.run;
  // 1. the predictions
  let ok = 0;
  for (const e of EXPECT) { const bad = e.cores.filter(c => !e.ok(run, c)); if (!bad.length) ok++; out((bad.length ? 'FAIL ' : 'ok   ') + e.src.padEnd(6) + e.id.padEnd(13) + e.say + (bad.length ? '   [fails for ' + bad.join(', ') + ']' : '')); }
  out('PREDICTIONS ' + ok + ' of ' + EXPECT.length);
  const words = function* (k) { const ix = Array(k).fill(0); while (true) { yield ix.map(i => R[i]); let j = k - 1; while (j >= 0 && ++ix[j] === R.length) ix[j--] = 0; if (j < 0) return; } };
  // 2. the ledger, and how many different results there are
  let worstW = '', worst = 0, n = 0, bad = 0; const all = new Map(), best = [];
  const perLen = [];
  for (let k = 0; k <= 4; k++) {
    const here = new Set(); let fresh = 0, m = 0;
    for (const c of RP.CORES) { const e0 = RP.ledger(RP.start(c)); for (const w of words(k)) {
      const o = run(c, w); n++; m++;
      const d = Math.abs(RP.ledger(o.p) - e0); if (d > worst) { worst = d; worstW = c + ': ' + w.join(' '); } if (!isFinite(o.useful)) bad++;
      if (!all.has(o.sig)) { fresh++; all.set(o.sig, {n: 0, w: c + ': ' + w.join(' ')}); } all.get(o.sig).n++; here.add(o.sig);
      if (k > 1) { best.push([o.useful / (k + 1), o.peak, c, w, o]); if (best.length > 60000) { best.sort((a, b) => b[0] - a[0]); best.length = 2000; } }
    } }
    perLen.push([k, m, here.size, fresh]);
  }
  out('LEDGER worst error ' + worst.toExponential(1) + ' over ' + n + ' skills, ' + bad + ' not finite; ' + worstW);
  for (const [k, m, h, f] of perLen) out('LEN ' + k + ': ' + m + ' skills, ' + h + ' different results, ' + f + ' new at this length');
  // longer words, sampled: does novelty run out?
  let s = 1; const rnd = () => (s = (s * 48271) % 2147483647) / 2147483647;
  for (const k of [6, 9, 12, 15]) { const h = new Set(); let f = 0; for (let i = 0; i < 60000; i++) { const c = RP.CORES[i % 4], w = Array.from({length: k}, () => R[Math.floor(rnd() * 16)]); const g = run(c, w).sig; if (!h.has(g)) { h.add(g); if (!all.has(g)) { f++; all.set(g, {n: 0, w: c + ': ' + w.join(' ')}); } } } out('LEN ' + k + ' (60000 sampled): ' + h.size + ' different, ' + f + ' new'); }
  for (const k of [3, 6, 9, 15]) { const m = new Map(); let pk = [0], us = [0], N2 = 0; for (let i = 0; i < 40000; i++) { const c = RP.CORES[i % 4], w = Array.from({length: k}, () => R[Math.floor(rnd() * 16)]), o = run(c, w); m.set(o.sig, (m.get(o.sig) || 0) + 1); N2++; if (o.peak > pk[0]) pk = [o.peak, c, w]; if (o.useful / (k + 1) > us[0]) us = [o.useful / (k + 1), c, w]; } let h = 0, top = 0; for (const v of m.values()) { h -= v / N2 * Math.log(v / N2); top = Math.max(top, v); } out('AT LENGTH ' + k + ': effective number ' + Math.exp(h).toFixed(0) + ', commonest ' + pct(top, N2) + ', most power per rune ' + us[0].toFixed(2) + ', highest peak ' + pk[0].toFixed(0) + ' (' + pk[1] + ': ' + pk[2].join(' ') + ')'); }
  for (const c of RP.CORES) for (const v of RP.ALL) { const o = run(c, Array(15).fill(v)); if (o.peak > 25 || o.useful / 16 > 1.5) out('STACKING ' + c + ' 15x ' + v + ': peak ' + o.peak.toFixed(0) + ', power per rune ' + o.useful.toFixed(0) / 16); }
  out('BOIL water with fire x1..5: ' + [1,2,3,4,5].map(k => run('water', Array(k).fill('Fire')).body).join(' '));
  // 3. order
  { let u1 = 0, m1 = 0; for (const c of RP.CORES) for (let a = 0; a < 12; a++) for (let b = a + 1; b < 12; b++) for (let d = b + 1; d < 12; d++) { const q = new Set([[a,b,d],[a,d,b],[b,a,d],[b,d,a],[d,a,b],[d,b,a]].map(x => run(c, x.map(i => R[i])).sig)).size; m1++; if (q > 1) u1++; } out('ORDER, verbs only: ' + pct(u1, m1)); }
  let mixed = 0, sets = 0, kinds = 0;
  for (const c of RP.CORES) for (let a = 0; a < 16; a++) for (let b = a + 1; b < 16; b++) for (let d = b + 1; d < 16; d++) { const q = [[a,b,d],[a,d,b],[b,a,d],[b,d,a],[d,a,b],[d,b,a]].map(x => run(c, x.map(i => R[i])).sig); const u = new Set(q).size; sets++; kinds += u; if (u > 1) mixed++; }
  out('ORDER of three different runes changes the result in ' + pct(mixed, sets) + ' of sets; on average ' + (kinds / sets).toFixed(2) + ' results from 6 orders');
  { let u = 0, k = 0; for (let i = 0; i < 1500; i++) { const pool = [...RP.VERBS]; const w = []; while (w.length < 5) w.push(pool.splice(Math.floor(rnd() * pool.length), 1)[0]); const q = new Set(); for (let j = 0; j < 30; j++) { const x = [...w]; for (let a = 4; a > 0; a--) { const b = Math.floor(rnd() * (a + 1)); [x[a], x[b]] = [x[b], x[a]]; } q.add(run(RP.CORES[i % 4], x).sig); } k += q.size; if (q.size > 1) u++; } out('ORDER, five verbs: changes the result in ' + pct(u, 1500) + ', ' + (k / 1500).toFixed(1) + ' results from 30 shuffles'); }
  out('CONDUCT lightning with water x0..3: leaps ' + [0,1,2,3].map(k => run('lightning', Array(k).fill('Water')).leaps).join(' '));
  // 4. mush and chaos: change one rune of three; and the commonest results
  let ch = 0, tot = 0; for (let i = 0; i < 40000; i++) { const c = RP.CORES[i % 4], w = [0,0,0].map(() => R[Math.floor(rnd() * 16)]), v = [...w]; const j = Math.floor(rnd() * 3); let x; do x = R[Math.floor(rnd() * 16)]; while (x === w[j]); v[j] = x; tot++; if (run(c, w).sig !== run(c, v).sig) ch++; }
  out('SWAP one rune of three: the result changes ' + pct(ch, tot));
  const cnt = new Map(); let N = 0; for (const c of RP.CORES) for (const w of words(3)) { const g = run(c, w).sig; cnt.set(g, (cnt.get(g) || 0) + 1); N++; }
  const sorted = [...cnt].sort((a, b) => b[1] - a[1]); let H = 0; for (const [, v] of sorted) H -= v / N * Math.log(v / N);
  out('MUSH three-rune skills: ' + sorted.length + ' results, effective number ' + Math.exp(H).toFixed(0) + ', commonest takes ' + pct(sorted[0][1], N)); for (const [g, v] of sorted.slice(0, 6)) out('   ' + pct(v, N) + ' ' + g);
  const tag = {}; for (const [g, v] of sorted) for (const x of g.split(' ')) tag[x] = (tag[x] || 0) + v; out('TAGS ' + Object.entries(tag).sort((a, b) => b[1] - a[1]).map(([k, v]) => k + ' ' + pct(v, N)).join(', '));
  // 5. does each rune do something?
  out('IDLE (adding it to a two-rune skill changes nothing): ' + R.map(r => { let same = 0, m = 0; for (const c of RP.CORES) for (const w of words(2)) { m++; if (run(c, w).sig === run(c, [...w, r]).sig) same++; } return r + ' ' + pct(same, m); }).join(', '));
  // 6. other characters
  const shifts = []; for (let sd = 1; sd <= 12; sd++) { const t = RP.tips(sd); let d = 0, m = 0; for (const c of RP.CORES) for (const w of words(3)) { m++; if (run(c, w).sig !== run(c, w, {tips: t}).sig) d++; } shifts.push(100 * d / m); }
  out('CHARACTERS (tipping points +-12%): a three-rune skill turns out differently for ' + Math.min(...shifts).toFixed(1) + '-' + Math.max(...shifts).toFixed(1) + '%');
  const hold = []; for (let sd = 1; sd <= 12; sd++) { const t = RP.tips(sd); hold.push(EXPECT.filter(e => e.cores.every(c => e.ok((a, b) => run(a, b, {tips: t}), c))).length); } out('PREDICTIONS on 12 other characters: ' + hold.join(' '));
  for (const sg of [0.03, 0.05, 0.1]) { const b = [0, 0, 0]; let m = 0; for (let i = 0; i < 3000; i++) { const w = [0,0,0].map(() => R[Math.floor(rnd() * 16)]), x = RP.odds(RP.CORES[i % 4], w, {sigma: sg, n: 30})[0].share; m++; b[x >= 0.95 ? 0 : x >= 0.7 ? 1 : 2]++; } out('WAVER ' + sg * 100 + '%: steady (95%+ the same) ' + pct(b[0], m) + ', shaky ' + pct(b[1], m) + ', wild (under 70%) ' + pct(b[2], m)); }
  // 7. broken ones
  best.sort((a, b) => b[0] - a[0]); const med = (() => { const u = []; for (const c of RP.CORES) for (const w of words(3)) u.push(run(c, w).useful / 4); u.sort((a, b) => a - b); return u[u.length >> 1]; })();
  out('POWER per rune: median ' + med.toFixed(2) + ', top:'); for (const b of best.slice(0, 5)) out('   ' + b[0].toFixed(2) + ' peak ' + b[1].toFixed(1) + '  ' + b[2] + ': ' + b[3].join(' ') + ' -> ' + RP.describe(b[4]));
  let pk = [0]; for (const c of RP.CORES) for (const w of words(4)) { const o = run(c, w); if (o.peak > pk[0]) pk = [o.peak, c, w, o]; } out('PEAK ' + pk[0].toFixed(1) + ' ' + pk[1] + ': ' + pk[2].join(' ') + ' -> ' + RP.describe(pk[3]));
  for (const [c, w] of [['fire', 'Contract Hold Loose'], ['fire', 'Loose Contract Hold'], ['ice', 'Hold Contract Contract Loose'], ['water', 'Attract Repel Motion'], ['lightning', 'Water Bind'], ['water', 'Hold Contract Sever']]) out('EG ' + c + ': ' + w + ' -> ' + RP.describe(run(c, w.split(' '))));
} catch (e) { out('ERROR ' + e.stack); }
document.getElementById('o').textContent = L.join('\n') + '\nEND';
}
