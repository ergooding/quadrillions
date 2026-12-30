// Shapes one sound. The page and apply.js both use this file, so that what is heard on the page is
// what the game gets. Everything random comes from a seed.
(function (root) {
const RATE = 32000;

// key, name, lowest, highest, unset, unit, what it does
const GROUPS = [
  { id: 'tone', name: 'Tone', open: true, knobs: [
    ['pitch', 'Pitch', -24, 24, 0, 'st', 'Lower is also longer, like a slowed tape'],
    ['bass', 'Bass', -18, 18, 0, 'dB', 'Weight and rumble, around 90 Hz'],
    ['body', 'Body', -15, 15, 0, 'dB', 'Thickness or boxiness, around 250 Hz'],
    ['middle', 'Middle', -15, 15, 0, 'dB', 'Knock and honk, around 900 Hz'],
    ['edge', 'Edge', -15, 15, 0, 'dB', 'Bite and clarity, around 2,800 Hz'],
    ['air', 'Air', -18, 18, 0, 'dB', 'Hiss and sparkle, above 6,500 Hz'],
    ['lowcut', 'Cut below', 20, 1000, 20, 'Hz', 'Everything deeper goes', 'log'],
    ['highcut', 'Cut above', 500, 16000, 16000, 'Hz', 'Everything higher goes', 'log'],
  ] },
  { id: 'time', name: 'Start and end', open: true, once: true, knobs: [
    ['punch', 'Punch', -100, 100, 0, '%', 'How hard the first moment hits'],
    ['attack', 'Soft start', 0, 120, 0, 'ms', 'Fades in instead of hitting'],
    ['tail', 'Tail', -100, 100, 0, '%', 'Left is short and dry, right lets the end ring on'],
  ] },
  { id: 'dirt', name: 'Dirt and space', open: true, knobs: [
    ['drive', 'Overdrive', 0, 100, 0, '%', 'Loud parts flatten and growl'],
    ['grit', 'Grit', 0, 100, 0, '%', 'Rough and digital, like an old game'],
    ['metal', 'Metal', 0, 100, 0, '%', 'Makes the sound itself ring like a plate'],
    ['metalpitch', 'Metal pitch', 100, 2000, 420, 'Hz', 'Large plate to small plate', 'log'],
    ['rough', 'Flutter', 0, 100, 0, '%', 'Loudness shakes quickly'],
    ['roughrate', 'Flutter speed', 4, 90, 28, 'Hz', 'Slow wobble to a buzz', 'log'],
    ['room', 'Room', 0, 100, 0, '%', 'Echo of a space around it'],
    ['roomsize', 'Room size', 5, 100, 35, '%', 'Closet to hangar'],
  ] },
  { id: 'layers', name: 'Add a layer', open: true, once: true, knobs: [
    ['original', 'Original', 0, 100, 100, '%', 'Turn it down to hear only what you add'],
    ['thump', 'Thump', 0, 100, 0, '%', 'A deep hit underneath'],
    ['thumppitch', 'Thump pitch', 28, 220, 60, 'Hz', 'Lower is heavier', 'log'],
    ['thumplength', 'Thump length', 30, 700, 140, 'ms', '', 'log'],
    ['thumpdrop', 'Thump drop', 0, 100, 0, '%', 'The note falls. Much of it sounds like a drum'],
    ['clank', 'Clank', 0, 100, 0, '%', 'Plate on plate'],
    ['clankpitch', 'Clank pitch', 120, 2500, 420, 'Hz', '', 'log'],
    ['clanklength', 'Clank length', 15, 900, 90, 'ms', 'Choked to ringing', 'log'],
    ['crumple', 'Crumple', 0, 100, 0, '%', 'Metal that folds and gives way'],
    ['crumplebits', 'Crumple pieces', 2, 60, 14, '', 'A few snaps to a whole wreck'],
    ['crumplepitch', 'Crumple pitch', 120, 2000, 380, 'Hz', '', 'log'],
    ['crumplelength', 'Crumple length', 60, 1500, 400, 'ms', '', 'log'],
    ['burst', 'Burst', 0, 100, 0, '%', 'A puff of noise: crack, gravel or steam'],
    ['burstcolor', 'Burst color', 100, 9000, 1600, 'Hz', 'Dull to sharp', 'log'],
    ['burstlength', 'Burst length', 3, 900, 40, 'ms', 'Crack to whoosh', 'log'],
  ] },
  { id: 'mix', name: 'Mix in another sound', open: false, knobs: [
    ['other', 'Other sound', 0, 0, '', 'sound', ''],
    ['otherlevel', 'How much', 0, 100, 60, '%', ''],
    ['otherpitch', 'Its pitch', -24, 24, 0, 'st', ''],
  ] },
];
const KNOBS = GROUPS.flatMap(g => g.knobs.map(k => ({
  key: k[0], name: k[1], low: k[2], high: k[3], unset: k[4], unit: k[5], hint: k[6],
  log: k[7] === 'log', once: !!g.once, group: g.id })));
const UNSET = Object.fromEntries(KNOBS.map(k => [k.key, k.unset]));

function hash(text) {
  let h = 2166136261;
  for (let i = 0; i < text.length; i++) h = Math.imul(h ^ text.charCodeAt(i), 16777619);
  return h >>> 0;
}
function dice(seed) {   // mulberry32
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6D2B79F5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
const TAU = Math.PI * 2, gain = db => Math.pow(10, db / 20);
const top = x => { let m = 0; for (let i = 0; i < x.length; i++) { const v = Math.abs(x[i]); if (v > m) m = v; } return m; };
const rms = x => { let s = 0; for (let i = 0; i < x.length; i++) s += x[i] * x[i]; return Math.sqrt(s / Math.max(x.length, 1)); };

// The filters of the Audio EQ Cookbook, in place.
function filter(x, type, f, db, q) {
  f = Math.min(Math.max(f, 10), RATE * 0.49);
  const A = Math.pow(10, (db || 0) / 40), w = TAU * f / RATE, c = Math.cos(w), s = Math.sin(w);
  const al = s / 2 / (q || 0.707), r = 2 * Math.sqrt(A) * al;
  let b0, b1, b2, a0, a1, a2;
  if (type === 'low') { b1 = 1 - c; b0 = b2 = b1 / 2; a0 = 1 + al; a1 = -2 * c; a2 = 1 - al; }
  else if (type === 'high') { b1 = -(1 + c); b0 = b2 = -b1 / 2; a0 = 1 + al; a1 = -2 * c; a2 = 1 - al; }
  else if (type === 'band') { b0 = al; b1 = 0; b2 = -al; a0 = 1 + al; a1 = -2 * c; a2 = 1 - al; }
  else if (type === 'peak') { b0 = 1 + al * A; b1 = -2 * c; b2 = 1 - al * A; a0 = 1 + al / A; a1 = -2 * c; a2 = 1 - al / A; }
  else if (type === 'lowshelf') {
    b0 = A * (A + 1 - (A - 1) * c + r); b1 = 2 * A * (A - 1 - (A + 1) * c); b2 = A * (A + 1 - (A - 1) * c - r);
    a0 = A + 1 + (A - 1) * c + r; a1 = -2 * (A - 1 + (A + 1) * c); a2 = A + 1 + (A - 1) * c - r;
  } else {
    b0 = A * (A + 1 + (A - 1) * c + r); b1 = -2 * A * (A - 1 + (A + 1) * c); b2 = A * (A + 1 + (A - 1) * c - r);
    a0 = A + 1 - (A - 1) * c + r; a1 = 2 * (A - 1 - (A + 1) * c); a2 = A + 1 - (A - 1) * c - r;
  }
  b0 /= a0; b1 /= a0; b2 /= a0; a1 /= a0; a2 /= a0;
  let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
  for (let i = 0; i < x.length; i++) {
    const v = x[i], y = b0 * v + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2;
    x2 = x1; x1 = v; y2 = y1; y1 = y; x[i] = y;
  }
  return x;
}

function repitch(x, semitones, isLoop) {
  if (!semitones) return Float32Array.from(x);
  const step = Math.pow(2, semitones / 12), n = Math.max(1, Math.round(x.length / step));
  let from = Float32Array.from(x);
  if (step > 1) {   // or what is too high folds back down
    if (isLoop) { const twice = new Float32Array(x.length * 2); twice.set(x); twice.set(x, x.length);
      filter(filter(twice, 'low', RATE * 0.45 / step), 'low', RATE * 0.45 / step); from = twice.slice(x.length); }
    else filter(filter(from, 'low', RATE * 0.45 / step), 'low', RATE * 0.45 / step);
  }
  const out = new Float32Array(n), L = from.length;
  const at = i => isLoop ? from[((i % L) + L) % L] : (i < 0 || i >= L ? 0 : from[i]);
  for (let i = 0; i < n; i++) {
    const p = i * L / n, k = Math.floor(p), t = p - k, a = at(k - 1), b = at(k), c = at(k + 1), d = at(k + 2);
    out[i] = b + 0.5 * t * (c - a + t * (2 * a - 5 * b + 4 * c - d + t * (3 * (b - c) + d - a)));
  }
  return out;
}

const onset = x => { const t = top(x) * 0.12; for (let i = 0; i < x.length; i++) if (Math.abs(x[i]) > t) return i; return 0; };
function longer(x, n) { if (x.length >= n) return x; const y = new Float32Array(n); y.set(x); return y; }
function add(into, what, at, share) {
  for (let i = 0, k = Math.round(at); i < what.length && k < into.length; i++, k++) into[k] += what[i] * share;
}
function loud(x) { const m = top(x) || 1; for (let i = 0; i < x.length; i++) x[i] /= m; return x; }
function hiss(n, r) { const x = new Float32Array(n); for (let i = 0; i < n; i++) x[i] = r() * 2 - 1; return x; }

function plate(pitch, ms, r) {
  const d = ms / 1000, n = Math.round(Math.min(d * 5, 2.5) * RATE) + 32, x = new Float32Array(n);
  for (let j = 0; j < 26; j++) {
    const f = pitch * (1 + 8 * r()), share = (0.4 + 0.6 * r()) / (1 + Math.pow(f / 3000, 3));
    const phase = r() * TAU, decay = d * (0.5 + 0.7 * r()) * Math.pow(pitch / f, 0.35);
    if (f > 12000) continue;
    for (let i = 0; i < n; i++) x[i] += Math.sin(TAU * f * i / RATE + phase) * Math.exp(-i / RATE / decay) * share;
  }
  for (let i = 0; i < n; i++) x[i] *= Math.min(i / 12, 1) * Math.min((n - i) / 64, 1);
  return loud(x);
}
function thump(S, r) {
  const d = S.thumplength / 1000, n = Math.round(d * 5 * RATE), x = new Float32Array(n), fall = S.thumpdrop / 100 * 2.5;
  for (const [ratio, share] of [[1, 1], [1.37, 0.6], [1.83, 0.4], [2.6, 0.25]]) {
    const f = S.thumppitch * ratio * (0.94 + 0.12 * r()); let p = r() - 0.5;
    for (let i = 0; i < n; i++) { p += TAU * f * (1 + fall * Math.exp(-i / RATE / 0.03)) / RATE; x[i] += Math.sin(p) * share; }
  }
  for (let i = 0; i < n; i++) x[i] *= Math.min(i / 64, 1) * Math.exp(-i / RATE / d);
  return loud(x);
}
function crumple(S, r) {
  const d = S.crumplelength / 1000, n = Math.round((d + 0.15) * RATE), x = new Float32Array(n);
  for (let j = 0; j < S.crumplebits; j++) {
    const at = Math.min(-Math.log(1 - r() * 0.98) * d * 0.28, d);
    add(x, plate(S.crumplepitch * (0.7 + 1.5 * r()), 6 + 16 * r(), r), at * RATE, (0.25 + 0.6 * r()) * Math.exp(-at / d / 0.5));
  }
  return loud(x);
}
function burst(S, r) {
  const d = S.burstlength / 1000, x = hiss(Math.round(d * 6 * RATE) + 64, r);
  filter(filter(x, 'low', Math.min(S.burstcolor * 1.8, 15000)), 'high', S.burstcolor * 0.45);
  for (let i = 0; i < x.length; i++) x[i] *= Math.min(i / 16, 1) * Math.exp(-i / RATE / d);
  return loud(x);
}

function room(x, S) {
  const size = 0.25 + S.roomsize / 100 * 1.5, wet = new Float32Array(x.length);
  for (const ms of [29.7, 37.1, 41.1, 43.7, 53.3, 61.7]) {
    const D = Math.round(ms * size * RATE / 1000), line = new Float32Array(D); let k = 0, dull = 0;
    const back = Math.pow(10, -3 * D / RATE / (0.25 + S.roomsize / 100 * 2.2));
    for (let i = 0; i < x.length; i++) { const y = line[k]; dull += (y - dull) * 0.45; line[k] = x[i] + dull * back; k = (k + 1) % D; wet[i] += y; }
  }
  for (const ms of [5.3, 1.9]) {
    const D = Math.round(ms * RATE / 1000), line = new Float32Array(D); let k = 0;
    for (let i = 0; i < x.length; i++) { const y = line[k] - 0.6 * wet[i]; line[k] = wet[i] + 0.6 * y; wet[i] = y; k = (k + 1) % D; }
  }
  const share = S.room / 100, even = 0.22 * share * 1.6;
  for (let i = 0; i < x.length; i++) x[i] = x[i] * (1 - share * 0.35) + wet[i] * even;
}

// What goes on over time. A loop runs through it twice and the second round is kept, so it closes.
function flow(x, S, loopLength) {
  if (S.lowcut > UNSET.lowcut) filter(filter(x, 'high', S.lowcut), 'high', S.lowcut);
  if (S.bass) filter(x, 'lowshelf', 130, S.bass);
  if (S.body) filter(x, 'peak', 250, S.body, 0.9);
  if (S.middle) filter(x, 'peak', 900, S.middle, 0.9);
  if (S.edge) filter(x, 'peak', 2800, S.edge, 0.9);
  if (S.air) filter(x, 'highshelf', 6000, S.air);
  if (S.metal) {
    const ring = new Float32Array(x.length);
    for (const ratio of [1, 1.34, 1.83, 2.47, 3.21, 4.6]) {
      const f = S.metalpitch * ratio; if (f > 14000) continue;
      const one = filter(Float32Array.from(x), 'band', f, 0, 26);
      for (let i = 0; i < x.length; i++) ring[i] += one[i] / Math.sqrt(ratio);
    }
    const share = S.metal / 100, even = (rms(x) / (rms(ring) || 1)) * share * 1.3;
    for (let i = 0; i < x.length; i++) x[i] = x[i] * (1 - share * 0.7) + ring[i] * even;
  }
  if (S.rough) {
    const turns = loopLength ? Math.max(1, Math.round(S.roughrate * loopLength / RATE)) * RATE / loopLength : S.roughrate;
    for (let i = 0; i < x.length; i++) x[i] *= 1 - S.rough / 100 * (0.5 - 0.5 * Math.cos(TAU * turns * i / RATE));
  }
  if (S.drive) {
    const g = 1 + Math.pow(S.drive / 100, 2) * 30, m = top(x) || 1, by = Math.tanh(g);
    for (let i = 0; i < x.length; i++) x[i] = Math.tanh(x[i] / m * g) / by * m;
  }
  if (S.grit) {
    const hold = 1 + S.grit / 100 * 11, steps = Math.pow(2, 9 - S.grit / 100 * 6.5), m = top(x) || 1; let kept = 0, next = 0;
    for (let i = 0; i < x.length; i++) { if (i >= next) { kept = Math.round(x[i] / m * steps) / steps * m; next += hold; } x[i] = kept; }
  }
  if (S.room) room(x, S);
  if (S.highcut < UNSET.highcut) filter(filter(x, 'low', S.highcut), 'low', S.highcut);
  return x;
}

// how: name (for the seed), number, isLoop, hits (more than 1 for several blows at once),
// other (samples to mix in, or null)
function shape(source, settings, how) {
  const S = Object.assign({}, UNSET, settings), isLoop = !!how.isLoop;
  if (KNOBS.every(k => S[k.key] === k.unset || (isLoop && k.once))) return Float32Array.from(source);
  const r = dice(hash(how.name) + how.number * 7919);
  let x = repitch(source, S.pitch, isLoop);
  if (S.other && how.other && S.otherlevel) {
    const y = repitch(how.other, S.otherpitch, !!how.otherIsLoop), share = S.otherlevel / 100 * (rms(source) / (rms(how.other) || 1));
    if (isLoop) for (let i = 0; i < x.length; i++) x[i] += y[i % y.length] * share;
    else { const at = Math.max(0, onset(x) - onset(y)); x = longer(x, at + Math.min(y.length, RATE * 3)); add(x, y, at, S.otherlevel / 100); }
  }
  if (isLoop) {
    const n = x.length, twice = new Float32Array(n * 2); twice.set(x); twice.set(x, n);
    x = flow(twice, S, n).slice(n);
    const even = rms(source) / (rms(x) || 1), limit = 0.98 / (top(x) || 1);
    for (let i = 0; i < n; i++) x[i] *= Math.min(even, limit);
    return x;
  }
  const from = onset(x), hits = how.hits || 1;
  if (S.attack) { const n = S.attack * RATE / 1000; for (let i = 0; i < x.length; i++) x[i] *= Math.min(1, Math.max(0, i - from) / n); }
  if (S.punch) { const g = gain(S.punch / 100 * 12) - 1; for (let i = from; i < x.length; i++) x[i] *= 1 + g * Math.exp(-(i - from) / RATE / 0.018); }
  if (S.original !== 100) for (let i = 0; i < x.length; i++) x[i] *= S.original / 100;
  for (const [key, make] of [['thump', thump], ['clank', () => plate(S.clankpitch * (0.9 + 0.2 * r()), S.clanklength, r)], ['crumple', crumple], ['burst', burst]]) {
    if (!S[key]) continue;
    for (let h = 0; h < hits; h++) {
      const y = make(S, r), at = from + (h ? r() * 0.42 * RATE : 0);
      x = longer(x, Math.ceil(at) + y.length);
      add(x, y, at, S[key] / 100 * 0.95 * (h ? 0.4 + 0.5 * r() : 1));
    }
  }
  if (S.room || S.metal) x = longer(x, x.length + Math.round(RATE * Math.max(S.room ? 0.3 + S.roomsize / 100 * 1.8 : 0, S.metal ? 0.3 : 0)));
  x = flow(x, S, 0);
  if (S.tail) {
    const long = Math.max(0.05, (x.length - from) / RATE);
    for (let i = from; i < x.length; i++) {
      const t = (i - from) / RATE;
      x[i] *= S.tail < 0 ? Math.exp(-t / long * Math.pow(-S.tail / 100, 1.5) * 22) : Math.min(Math.exp(t / long * S.tail / 100 * 5), 12);
    }
  }
  const quiet = top(x) * 0.0015; let end = x.length;
  while (end > from + 200 && Math.abs(x[end - 1]) < quiet) end--;
  x = x.slice(0, end);
  const out = Math.min(320, x.length); for (let i = 0; i < out; i++) x[x.length - 1 - i] *= i / out;
  const even = 0.9 / (top(x) || 1); for (let i = 0; i < x.length; i++) x[i] *= even;
  return x;
}

const api = { RATE, GROUPS, KNOBS, UNSET, shape, top, rms, dice, hash, filter };
if (typeof module !== 'undefined' && module.exports) module.exports = api; else root.Shaper = api;
})(typeof globalThis !== 'undefined' ? globalThis : this);
