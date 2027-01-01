// Written BEFORE physics.js existed (see git history). What good laws should produce without being told.
// run(core, [runes]) -> outcome:
//   T heat per amount, rho density, body 'solid'|'liquid'|'gas'|'plasma', moving, sudden, armed (goes off when
//   touched), stored (energy waiting), pieces, leaps, tags: Set of burst, shards, pierce, pull, push, cling, burn,
//   chill, freeze, ...
// src: 'word' = a word already in constructs.json that these verbs can spell; 'claim' = something Claude told Brent
//   on 2027-01-01; 'world' = how the real thing behaves.
var CORES4 = ['fire', 'water', 'ice', 'lightning'];
var EXPECT = [
  {id: 'friction', src: 'word', say: 'Motion, Stillness: it stops, and the motion turns to heat', cores: CORES4,
    ok: (r, c) => { const a = r(c, ['Motion', 'Stillness']), b = r(c, []); return !a.moving && a.T > b.T; }},
  {id: 'lurch', src: 'word', say: 'Stillness, Motion: it waits, then goes all at once (not the same as Friction)', cores: CORES4,
    ok: (r, c) => { const a = r(c, ['Stillness', 'Motion']); return a.moving && a.sudden; }},
  {id: 'tension', src: 'word', say: 'Bind, Hold: it builds until it is let go', cores: CORES4,
    ok: (r, c) => r(c, ['Bind', 'Hold']).stored > r(c, ['Hold']).stored + 0.05},
  {id: 'tether', src: 'word', say: 'Bind, Attract: joined, then drawn in', cores: CORES4,
    ok: (r, c) => { const t = r(c, ['Bind', 'Attract']).tags; return t.has('cling') && t.has('pull'); }},
  {id: 'compression', src: 'word', say: 'Contract: small and dense', cores: CORES4,
    ok: (r, c) => r(c, ['Contract']).rho > r(c, []).rho * 1.3},
  {id: 'backdraft', src: 'word', say: 'Fire, Attract, Repel: it rushes in, then blows out', cores: ['fire'],
    ok: (r, c) => r(c, ['Attract', 'Repel']).tags.has('burst') && !r(c, ['Attract']).tags.has('burst') && !r(c, ['Repel']).tags.has('burst')},
  {id: 'explosion', src: 'claim', say: 'Fire, Contract, Hold, Loose: pressure builds, then explodes', cores: ['fire'],
    ok: (r, c) => r(c, ['Contract', 'Hold', 'Loose']).tags.has('burst')},
  {id: 'loose-first', src: 'claim', say: 'Fire, Loose, Contract, Hold: nothing explodes', cores: ['fire'],
    ok: (r, c) => { const a = r(c, ['Loose', 'Contract', 'Hold']); return !a.tags.has('burst') && !a.armed; }},
  {id: 'freeze', src: 'world', say: 'Still water enough and it freezes solid', cores: ['water'],
    ok: (r, c) => r(c, []).body === 'liquid' && r(c, ['Stillness', 'Stillness', 'Stillness']).body === 'solid'},
  {id: 'melt', src: 'world', say: 'Ice with fire in it is no longer solid', cores: ['ice'],
    ok: (r, c) => r(c, []).body === 'solid' && r(c, ['Fire']).body !== 'solid'},
  {id: 'steam', src: 'world', say: 'Enough fire in water turns it to vapour', cores: ['water'],
    ok: (r, c) => r(c, ['Fire', 'Fire']).body === 'gas'},
  {id: 'opposites', src: 'world', say: 'Ice into fire releases more than fire into fire', cores: ['fire'],
    ok: (r, c) => r(c, ['Ice']).released > r(c, ['Fire']).released + 0.1},
  {id: 'spear', src: 'world', say: 'Dense and fast: ice pierces, fire does not', cores: ['ice'],
    ok: (r, c) => r('ice', ['Contract', 'Motion', 'Motion']).tags.has('pierce') && !r('fire', ['Contract', 'Motion', 'Motion']).tags.has('pierce')},
  {id: 'shrapnel', src: 'world', say: 'A solid that bursts throws shards; water does not', cores: ['ice'],
    ok: (r, c) => { const w = ['Contract', 'Hold', 'Contract', 'Loose']; return r('ice', w).tags.has('shards') && !r('water', w).tags.has('shards'); }},
  {id: 'grenade', src: 'world', say: 'Fire, Contract, Hold, Motion: thrown, and goes off on contact', cores: ['fire'],
    ok: (r, c) => { const a = r(c, ['Contract', 'Hold', 'Motion']); return a.moving && a.armed; }},
  {id: 'mine', src: 'world', say: 'The same without Motion waits where you left it', cores: ['fire'],
    ok: (r, c) => { const a = r(c, ['Contract', 'Hold']); return !a.moving && a.armed; }},
  {id: 'conduct', src: 'world', say: 'Lightning in water reaches more bodies than lightning alone', cores: ['lightning'],
    ok: (r, c) => r(c, ['Water']).leaps > r(c, []).leaps},
];
