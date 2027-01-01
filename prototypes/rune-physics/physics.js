// Rune physics: runes are verbs that push on a packet of ether; laws decide what happens.
// RULE OF THE FILE: no law may know a rune's name, a combination, or a core's name. Verbs only move energy,
// size and stuff about. If a result needs an `if (word is ...)`, the physics has failed.
var RP = (() => {
  // n = [heat, substance, vitality, light, mind] from game/data/runes.json "affinity_positions".
  // charge is NEW: on the game's five axes fire and lightning are nearly the same thing.
  const STUFF = {
    fire:      {n: [1, -0.3, 0, 0.6, 0], charge: 0},
    water:     {n: [-0.3, -0.6, 0.5, 0, 0.6], charge: 0},
    ice:       {n: [-1, 0.5, -0.3, 0.1, 0.2], charge: 0},
    lightning: {n: [0.6, -0.5, 0, 0.7, -0.1], charge: 1},
  };
  const VERBS = ['Motion', 'Stillness', 'Contract', 'Expand', 'Hold', 'Loose', 'Attract', 'Repel', 'Bind', 'Sever', 'Order', 'Entropy'];
  const ADDS = ['Fire', 'Water', 'Ice', 'Lightning'];
  const HEAT = 1.5;                       // heat carried per unit of a stuff's heat axis
  // the tipping points (law 5): the only numbers that differ between characters
  const TIPS = {solid: 0.6, gas: -0.7, burst: 0.6, grip: 1, pierce: 1.2, shove: 0.9, burn: 0.8, sear: 3, chill: 0.6, freeze: 1.8, field: 0.8, dazzle: 0.5, jump: 0.35};
  const clamp = (x, a, b) => Math.max(a, Math.min(b, x));

  function tips(seed) {
    if (!seed) return {...TIPS};
    let s = (seed * 2654435761) >>> 0;
    const rnd = () => { s = (s + 0x6D2B79F5) >>> 0; let t = s; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
    const o = {};
    for (const k in TIPS) o[k] = TIPS[k] * (1 + (rnd() * 2 - 1) * 0.12);
    return o;
  }
  // a cast is never quite the same twice: the tipping points waver by sigma (more when you run hot)
  function waver(t, sigma, rnd) { const o = {}; for (const k in t) o[k] = t[k] * (1 + sigma * (rnd() + rnd() + rnd() - 1.5) * 1.6); return o; }
  function odds(core, runes, opt = {}) {
    const t = opt.tips || TIPS, N = opt.n || 40, m = new Map(); let s = opt.seed || 7;
    const rnd = () => (s = (s * 48271) % 2147483647) / 2147483647;
    for (let i = 0; i < N; i++) { const o = run(core, runes, {tips: waver(t, opt.sigma ?? 0.05, rnd)}), e = m.get(o.sig) || {n: 0, o}; e.n++; m.set(o.sig, e); }
    return [...m.values()].sort((a, b) => b.n - a.n).map(e => ({share: e.n / N, o: e.o}));
  }
  const dot = n => n.reduce((a, x) => a + x * x, 0);

  function start(core) {
    const s = STUFF[core];
    return {q: 1, r: 1, pieces: 1, n: [...s.n], charge: s.charge, H: s.n[0] * HEAT,
      K: 0, P: 0, S: 0, g: 0, shell: 0, grip: 0, coh: 0, ord: 0, B: 0,     // motion, pressure, strain, field, closures, energy bound in structure
      W: 0, X: 0, A: 0, inn: 0,                                            // ledger: to the caster as reflux, pushed out, leaked away, put in
      sudden: false, jet: false, bursts: [], released: 0, why: []};
  }
  const own = p => p.K + p.H + p.P + p.S + Math.abs(p.g) + p.B + 0.5 * p.q * dot(p.n);
  const ledger = p => own(p) + p.W + p.X + p.A - p.inn;

  function body(p, t) {
    const f = p.n[1] + p.ord + 0.2 * p.coh + 0.25 * Math.log2(p.q / (p.r * p.r)) - 0.55 * p.H / p.q;
    p.firm = f;
    return f > t.solid ? 'solid' : f > t.gas ? 'liquid' : p.charge >= t.jump ? 'plasma' : 'gas';
  }
  // hot stuff pushes outward, but only against something that holds it
  const hotPush = p => p.shell > 0 ? 0.5 * Math.max(0, p.H) : 0;

  // --- what the laws do -------------------------------------------------------------------------------
  function push(p, e, t) {                          // energy into moving
    if (p.grip > 0) {
      p.S += e;
      if (p.S >= p.grip * t.grip) { p.K += p.S; p.S = 0; p.grip = 0; p.sudden = true; p.why.push('The strain beats the grip: it slips, all at once.'); }
      else p.why.push('It is gripped too hard to move. The push is stored as strain.');
    } else p.K += e;
  }
  function letGo(p, b, how) {                       // pressure gets out
    const heat = hotPush(p), e = p.P + heat, T = p.H / (p.r * p.r);
    p.P = 0; p.H -= heat; p.X += e; p.released += e;
    const was = p.r;
    p.r *= 1 + 0.5 * e;
    if (b === 'solid') p.pieces = Math.min(48, p.pieces * Math.round(3 + 2 * e));
    p.bursts.push({e, r: was * (1 + e), solid: b === 'solid', heat: T, flying: p.K > 0.08});
    p.why.push(how + (b === 'solid' ? ' It is solid, so it goes as shards.' : ''));
  }
  function settle(p, t) {
    if (p.shell === 0) { const d = p.H * 0.08; p.H -= d; p.A += d; }      // open things drift to the world's warmth
    const b = body(p, t);
    const holds = t.burst + p.shell + 0.3 * p.coh + (b === 'solid' ? 0.6 : 0);
    if (p.P + hotPush(p) > holds) {
      const sealed = p.shell > 0;
      letGo(p, b, sealed ? 'More pressure than the shell can hold: it bursts.' : 'Pressure comes faster than it can leak: it bursts.');
      p.shell = 0; p.W += 0;
    } else if (p.P > 0.02 && p.shell === 0) {
      const v = p.P / 2; p.P -= v; p.X += v; p.released += v; p.r *= 1 + 0.2 * v;
      p.why.push('Nothing holds the pressure in, so half of it leaks away.');
    }
    const c = body(p, t);
    if (p.body && c !== p.body) p.why.push({solid: 'It sets solid.', liquid: p.body === 'solid' ? 'It melts.' : 'It thickens into liquid.', gas: 'It boils off into vapour.', plasma: 'It thins into live, crackling air.'}[c]);
    p.body = c;
  }
  function mix(p, dq, n, H, charge) {               // ether becomes like what it touches; the difference has to go somewhere
    const q = p.q + dq, d = n.map((x, i) => x - p.n[i]);
    const rel = 0.5 * (p.q * dq / q) * dot(d);
    p.inn += 0.5 * dq * dot(n) + H;
    p.n = p.n.map((x, i) => (x * p.q + n[i] * dq) / q);
    const lost = p.K * (1 - p.q / q); p.K -= lost; p.H += lost;
    p.r *= Math.sqrt(q / p.q);                      // more stuff takes more room
    p.q = q; p.H += H + rel / 2; p.P += rel / 2; p.charge += charge; p.released += rel;
    if (rel > 0.35) p.why.push('Opposites meet and the difference breaks loose as heat and pressure.');
    return rel;
  }
  function field(p, s) {                            // a pull or a push on everything round it
    p.inn += 1;
    if (p.g * s < 0) {
      const m = Math.min(1, Math.abs(p.g)), rest = 1 - m;
      p.g += s * m; p.P += 2 * m; p.g += s * rest; p.released += 2 * m;
      p.why.push('Pull meets push: they cancel, and what both held becomes pressure.');
    } else p.g += s;
  }

  // --- what the verbs do ------------------------------------------------------------------------------
  const DO = {
    Motion(p, t) { p.inn += 1; push(p, 1, t); },
    Stillness(p) {
      p.inn += 1; p.W += 1;
      if (p.K > 0.02) { p.H += p.K; p.why.push('It stops, and the motion turns to heat.'); p.K = 0; }
      else { p.H -= 0.8; p.W += 0.8; p.why.push('With nothing left to stop but its own trembling, it cools. You take the heat.'); }
      p.grip += 1; p.sudden = false;
    },
    Contract(p) {                                   // the same work squeezes less when what is inside pushes back
      const back = p.P + 0.5 * Math.max(0, p.H) + 0.2 * p.q / (p.r * p.r);
      p.inn += 1; p.r *= 1 - 0.45 / (1 + 0.5 * back); p.H += 0.5; p.P += 0.5;
      if (back > 2.5) p.why.push('It pushes back hard. There is little left to squeeze.');
    },
    Expand(p) { p.inn += 1; p.X += 1; p.r *= 1.5; const a = Math.min(0.5, p.P); p.P -= a; p.H -= 0.5 - a; p.X += 0.5; if (a < 0.5) p.why.push('Spreading out costs it heat.'); },
    Hold(p) { p.inn += 1; p.B += 1; p.shell += 1.5; },
    Loose(p, t) {
      const e = p.P + hotPush(p);
      if (e >= t.burst) letGo(p, p.body, 'The shell opens with everything still pressing on it: it bursts.');
      else if (p.P > 0) { p.X += p.P; p.released += p.P; p.P = 0; p.why.push('It opens with too little inside to burst.'); }
      if (p.S > 0) { p.K += p.S; p.S = 0; p.sudden = true; p.why.push('The strain is let go: it leaps.'); }
      p.W += p.B; p.B = 0; p.shell = p.grip = p.coh = 0; p.r *= 1.2;
    },
    Attract(p) { field(p, -1); p.r *= 0.9; mix(p, 0.25, [0, 0, 0, 0, 0], 0, 0); },
    Repel(p) { field(p, 1); },
    Bind(p) { p.inn += 1; p.B += 1; p.coh += 1; if (p.pieces > 1) { p.pieces = Math.ceil(p.pieces / 3); p.why.push('The pieces knit together.'); } },
    Sever(p, t) {
      p.inn += 1; p.W += 1;
      if (p.shell > 0) {
        const heat = hotPush(p), e = p.P + heat;
        p.P = 0; p.H -= heat; p.shell = 0;
        if (e > 0.05) { p.X += 0.2 * e; p.released += e; p.grip = 0; p.K += 0.8 * e + p.S; p.S = 0; p.sudden = p.jet = true; p.why.push('The shell is cut on one side: what was inside comes out as a jet.'); } else p.X += e;
      } else if (p.coh > 0) { p.coh -= 1; const b = Math.min(1, p.B); p.B -= b; p.W += b; p.why.push('The tie is cut.'); }
      else if (p.body === 'solid') p.pieces = Math.min(48, p.pieces * 3);
      else if (p.body === 'liquid') p.pieces = Math.min(48, p.pieces * 2);
      else { p.r *= 1.15; p.why.push('You cannot cut vapour. It only stirs.'); }
    },
    Order(p) {
      p.inn += 1; p.W += 1; p.ord += 0.5;
      const d = 0.7 * clamp(p.H, 0, 1);
      if (d > 0.05) { p.H -= d; if (p.K > 0.02) { p.K += d; p.why.push('Its heat falls into line and drives it forward.'); } else { p.B += d; p.why.push('Its heat is spent on giving it a shape.'); } }
    },
    Entropy(p) {
      p.inn += 1;
      p.H += 1 + p.K / 2 + p.S + p.B; p.K /= 2; p.S = p.B = 0;
      p.grip = p.coh = 0; p.shell *= 0.5; p.ord -= 0.5;
      if (p.body === 'solid') { p.pieces = Math.min(48, p.pieces * 4); p.why.push('It crumbles.'); } else p.r *= 1.25;
      p.why.push('Everything orderly in it turns to heat.');
    },
  };
  for (const a of ADDS) DO[a] = p => { const s = STUFF[a.toLowerCase()]; p.inn += 0; mix(p, 0.5, s.n, 0.5 * s.n[0] * HEAT, 0.5 * s.charge); };

  // --- reading the result off the packet ---------------------------------------------------------------
  function read(p, t) {
    const tags = new Set(), area = p.r * p.r, moving = p.K > 0.08, b = p.body;
    const inside = p.P + hotPush(p), armed = (p.shell > 0 && inside >= t.burst) || p.S >= 0.5;
    if (p.bursts.length) tags.add('burst');
    if (p.bursts.some(x => x.solid)) tags.add('shards');
    const press = p.K / area, mom = Math.sqrt(2 * p.K * p.q) * (b === 'solid' || b === 'liquid' ? 1 : 0.4);
    if (moving) {
      if (press >= t.pierce * (b === 'solid' ? 1 : b === 'liquid' ? 2.5 : 1e9)) tags.add('pierce');
      else if (mom >= 2.2 * t.shove) tags.add('hurl');
      else if (mom >= t.shove) tags.add('shove');
    }
    const heat = p.H / area;
    if (heat >= t.sear) tags.add('sear'); else if (heat >= t.burn) tags.add('burn');
    if (-heat >= t.freeze) tags.add('freeze'); else if (-heat >= t.chill) tags.add('chill');
    if (p.g <= -t.field) tags.add('pull');
    if (p.g >= t.field) tags.add('push');
    if (p.coh >= 1) tags.add('cling');
    if (b === 'liquid') tags.add('soak');
    if (p.n[3] * p.q / area >= t.dazzle && b !== 'solid') tags.add('dazzle');
    if (b === 'gas' && p.n[3] < 0.35) tags.add('veil');
    if (!moving && !armed) { if (b === 'solid') tags.add(p.pieces > 3 ? 'rubble' : 'wall'); }
    const leaps = p.charge >= t.jump ? Math.max(1, Math.round(2 * p.charge * (b === 'liquid' ? 1.6 : b === 'solid' ? 0.5 : 1))) : 0;
    if (leaps) tags.add('leap');
    const delivery = p.S >= 0.5 && p.shell === 0 ? 'springs' : armed ? (moving ? 'bomb' : 'mine') : moving ? (p.jet ? 'jet' : p.sudden ? 'lunge' : 'thrown') : 'stands';
    const many = p.pieces >= 9 ? 'many' : p.pieces > 1 ? 'few' : 'one';
    // how much of it is useful, and how concentrated: the balance numbers
    const useful = p.K + Math.abs(p.H) + Math.abs(p.g) + p.bursts.reduce((a, x) => a + x.e, 0) + (armed ? inside + p.S : 0);
    return {T: p.H / p.q, rho: p.q / area, body: b, moving, sudden: p.sudden, armed, stored: inside + p.S, pieces: p.pieces, leaps, tags, delivery, many, released: p.released,
      speed: Math.sqrt(2 * p.K / p.q), heat, press, useful, peak: (p.K + Math.abs(p.H) + (armed ? inside : 0)) / area + p.bursts.reduce((a, x) => a + x.e / (x.r * x.r), 0),
      reflux: p.W, p, sig: [delivery, b, many, ...[...tags].sort()].join(' ')};
  }
  const snap = p => ({...p, n: [...p.n], bursts: p.bursts.length, why: p.why});
  function run(core, runes, opt = {}) {
    const t = opt.tips || TIPS, p = start(core);
    p.body = body(p, t);
    const steps = opt.trace ? [snap(p)] : null;
    for (const r of runes) { p.why = []; DO[r](p, t); settle(p, t); if (steps) steps.push(snap(p)); }
    const o = read(p, t);
    if (steps) o.steps = steps;
    return o;
  }

  // --- saying it in words: built from the reading, never from the runes ----------------------------------
  const NOUN = {solid: 'solid', liquid: 'liquid', gas: 'vapour', plasma: 'crackling air'};
  function describe(o) {
    const size = o.p.r > 1.9 ? 'wide, thin ' : o.p.r > 1.25 ? 'spreading ' : o.p.r < 0.55 ? 'tight, dense ' : '';
    const lot = o.many === 'one' ? 'A ' + size + (o.body === 'solid' ? 'solid mass' : 'body of ' + NOUN[o.body]) : (o.many === 'few' ? 'A few ' : 'A swarm of ') + size + (o.body === 'solid' ? 'shards' : o.body === 'liquid' ? 'drops' : 'wisps');
    const one = o.many !== 'few';
    const go = {springs: ', wound tight where you left it, leaping at the first touch', bomb: ', flying sealed, bursting on whatever it hits', mine: ', sitting sealed where you left it, bursting when touched', jet: ', driven out in a jet', lunge: ', waiting, then gone all at once', thrown: o.speed > 1.8 ? ', flying fast' : ', flying', stands: ', staying where you put it'}[o.delivery];
    const E = {pierce: 'goes straight through', hurl: 'hurls bodies back', shove: 'shoves', sear: 'sears', burn: 'burns', freeze: 'freezes', chill: 'chills', pull: 'drags things in', push: 'holds things off', cling: 'clings to what it touches', soak: 'soaks', dazzle: 'dazzles', veil: 'hides what is in it', wall: 'blocks the way', rubble: 'litters the ground'};
    const does = [...o.tags].filter(k => E[k]).map(k => E[k]);
    if (o.leaps) does.push('leaps to ' + o.leaps + ' more');
    let s = lot + go + '.';
    if (o.p.bursts.length) { const b = o.p.bursts, e = Math.max(...b.map(x => x.e)); s = (e > 2 ? 'A great ' : e > 1 ? 'A ' : 'A sharp ') + (b.some(x => x.heat >= TIPS.burn) ? 'burning ' : b.some(x => x.heat <= -TIPS.chill) ? 'freezing ' : '') + (e > 1 ? 'blast' : 'pop') + (b.length > 1 ? ', ' + b.length + ' times over' : '') + (b.some(x => x.solid) ? ', throwing shards' : '') + '. Then: ' + s[0].toLowerCase() + s.slice(1); }
    if (does.length) s += ' It ' + (does.length > 1 ? does.slice(0, -1).join(', ') + ' and ' + does[does.length - 1] : does[0]) + '.';
    return s;
  }
  return {STUFF, VERBS, ADDS, ALL: [...VERBS, ...ADDS], CORES: Object.keys(STUFF), TIPS, tips, waver, odds, run, describe, start, ledger};
})();
