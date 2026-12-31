// Builds sounds out of the several things that happen in them. The page (index.html) and make.js both
// use this file, so that what is heard on the page is what the game gets. For units:
// what a unit sounds like comes from what it is made of. Every part knows three things: how it
// sounds while it moves, when it lands on something, and when it breaks. A step, a blow, a hit and a
// death are only different orders of those, so a part that is added once is heard in all of them.
(function (root) {
const RATE = 32000, TAU = Math.PI * 2;
const dice = seed => { let a = seed >>> 0; return () => { a = (a + 0x6D2B79F5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; };
const hash = s => { let h = 2166136261; for (let i = 0; i < s.length; i++) h = Math.imul(h ^ s.charCodeAt(i), 16777619); return h >>> 0; };
const buf = d => new Float32Array(Math.max(32, Math.round(d * RATE)));
function filter(x, type, f, q = 0.707) {
  f = Math.min(Math.max(f, 15), 15000);
  const w = TAU * f / RATE, c = Math.cos(w), al = Math.sin(w) / 2 / q, a0 = 1 + al; let b0, b1, b2;
  if (type === 'low') { b1 = 1 - c; b0 = b2 = b1 / 2; } else if (type === 'high') { b1 = -(1 + c); b0 = b2 = -b1 / 2; } else { b0 = al; b1 = 0; b2 = -al; }
  let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
  for (let i = 0; i < x.length; i++) { const v = x[i], y = (b0 * v + b1 * x1 + b2 * x2 + 2 * c * y1 - (1 - al) * y2) / a0; x2 = x1; x1 = v; y2 = y1; y1 = y; x[i] = y; }
  return x;
}
const even = (x, to = 1) => { let s = 0; for (const v of x) s += v * v; const g = to / (Math.sqrt(s / x.length) || 1); for (let i = 0; i < x.length; i++) x[i] *= g; return x; };
const noise = (r, d, lo, hi) => { const x = buf(d); for (let i = 0; i < x.length; i++) x[i] = r() * 2 - 1; return even(filter(filter(x, 'high', lo), 'low', hi)); };
const each = (x, fn) => { for (let i = 0; i < x.length; i++) x[i] *= fn(i / RATE, i / x.length); return x; };
const decay = (a, d) => t => Math.min(t / a, 1) * Math.exp(-Math.max(t - a, 0) / d);
const swell = (_, p) => Math.sin(Math.PI * p);
const put = (into, x, at, g = 1) => { for (let i = 0, k = Math.max(0, Math.round(at * RATE)); i < x.length && k < into.length; i++, k++) into[k] += x[i] * g; };
const between = (r, a, b) => a + (b - a) * r();
// Plates and beams: many notes that don't belong together, so that nothing rings like a bell.
function body(r, f, d, count, spread, bright) {
  const x = buf(d * 5);
  for (let j = 0; j < count; j++) {
    const g = f * (1 + spread * r()), share = (0.4 + 0.6 * r()) / (1 + Math.pow(g / bright, 2)), p = r() * TAU, dd = d * (0.5 + 0.7 * r()) * Math.pow(f / g, 0.4);
    for (let i = 0; i < x.length; i++) x[i] += Math.sin(TAU * g * i / RATE + p) * Math.exp(-i / RATE / dd) * share;
  }
  const m = 1.6 / Math.sqrt(count); return each(x, t => m * Math.min(t / 0.0006, 1));
}
const thud = (r, lo, hi, d) => each(noise(r, d * 6, lo, hi), decay(0.0015, d));
function bubble(r, f, d) { const x = buf(d), up = between(r, 1.6, 2.5); let p = 0; for (let i = 0; i < x.length; i++) { const t = i / x.length; p += TAU * f * (1 + (up - 1) * t) / RATE; x[i] = Math.sin(p) * Math.sin(Math.PI * Math.pow(t, 0.6)) ** 2; } return x; }
function wet(r, d, lo, hi, slow) { const g = even(filter(filter(noise(r, d, 1, 400), 'low', slow), 'high', slow / 5)); const x = noise(r, d, lo, hi); for (let i = 0; i < x.length; i++) x[i] *= Math.min(Math.abs(g[i]) ** 1.4, 3); return x; }
function motor(d, pitch, bend, saw) {   // bend: from 0..1 of the time to a share of the pitch
  const x = buf(d); let p = 0;
  for (let i = 0; i < x.length; i++) { p += TAU * pitch * bend(i / x.length) / RATE; x[i] = (Math.sin(p) + 0.6 * Math.sin(2 * p) + saw * Math.sin(3 * p + 0.8 * Math.sin(p)) + saw * 0.6 * Math.sin(5 * p)) * (0.75 + 0.25 * Math.sin(p / 3)); }
  return x;
}
function throat(r, d, pitch, bend, lo, hi) {
  const x = buf(d); let p = 0, j = 0;
  for (let i = 0; i < x.length; i++) { if (i % 260 === 0) j = (r() - 0.5) * 0.16; p = (p + pitch * bend(i / x.length) * (1 + j) / RATE) % 1; x[i] = 2 * p - 1 + (r() - 0.5) * 0.5; }
  const a = filter(Float32Array.from(x), 'band', lo, 2.5), b = filter(Float32Array.from(x), 'band', hi, 4); for (let i = 0; i < x.length; i++) x[i] = a[i] * 1.4 + b[i] * 0.7; return x;
}

// k: how high it is, which falls with size. l: how long, which grows with it. f: how hard, 0 to 1.
// Each returns samples and may be longer than d.
const PARTS = {
  metal: { level: 1, name: 'Metal', kind: 'material', about: 'Plates that clank and give way',
    move(r, d, f, k) { const x = buf(d + 0.1); for (let i = 0, n = 2 + Math.round(4 * f); i < n; i++) put(x, body(r, between(r, 420, 900) * k, 0.012, 10, 5, 1800), between(r, 0.05, 0.9) * d, between(r, 0.1, 0.32)); return x; },
    land(r, f, k, l) { const x = buf(0.7 * l + 0.2); put(x, body(r, between(r, 190, 270) * k, (0.03 + 0.045 * f) * l, 24, 8, 1500 + 1800 * f), 0, 1); put(x, thud(r, 60 * k, 320 * k, 0.035 * l), 0, 0.5);
      if (f > 0.7) for (let i = 0; i < 9; i++) put(x, body(r, between(r, 280, 800) * k, 0.012, 9, 5, 2400), 0.01 + -Math.log(1 - r() * 0.95) * 0.07 * l, between(r, 0.2, 0.55)); return x; },
    crack(r, d, k, l) { const x = buf(d + 0.6 * l); for (let i = 0; i < 16; i++) { const a = r() ** 1.5; put(x, body(r, between(r, 170, 700) * k, between(r, 0.012, 0.06) * l, 14, 6, 2200), a * d, between(r, 0.3, 0.9) * (1 - a * 0.5)); } return x; } },
  wood: { level: 5, name: 'Wood', kind: 'material', about: 'Beams that creak, knock and splinter',
    move(r, d, f, k) { const x = buf(d); let at = 0, gap = between(r, 0.011, 0.017) / Math.sqrt(k); while (at < d) { const p = at / d; put(x, body(r, 420 * k, 0.005, 5, 3, 1600), at, Math.sin(Math.PI * p) * between(r, 0.25, 0.5)); gap *= between(r, 0.86, 1.13); gap = Math.min(Math.max(gap, 0.006), 0.03 / k); at += gap; } return x; },
    land(r, f, k, l) { const x = buf(0.4 * l); put(x, body(r, between(r, 150, 200) * k, 0.028 * l, 9, 4, 1000 + 700 * f), 0, 1.1); put(x, thud(r, 300 * k, 1700, 0.004), 0, 0.5 * f); put(x, body(r, between(r, 240, 330) * k, 0.016 * l, 7, 4, 1100), between(r, 0.03, 0.06), 0.5); return x; },
    crack(r, d, k, l) { const x = buf(d + 0.3 * l); for (let i = 0; i < 26; i++) { const a = r() ** 1.4; put(x, body(r, between(r, 260, 900) * k, 0.008, 8, 5, 2600), a * d, between(r, 0.3, 1.1) * (1 - a * 0.6)); } put(x, PARTS.wood.move(r, d * 0.6, 1, k), 0, 1.1); return x; } },
  cloth: { level: -1, name: 'Cloth', kind: 'material', about: 'Sails and robes that flap, rustle and tear',
    move(r, d, f, k) { const rate = between(r, 11, 16) * Math.sqrt(k), x = noise(r, d, 180 * k, (900 + 900 * f) * Math.sqrt(k)); return each(x, (t, p) => Math.sin(Math.PI * p) * (0.35 + 0.65 * Math.abs(Math.sin(Math.PI * rate * t)) ** 3) * 0.8); },
    land(r, f, k, l) { const x = buf(0.4 * l); put(x, thud(r, 90 * k, 700 * k, 0.03 * l), 0, 0.8); put(x, each(noise(r, 0.16 * l, 400, 2000), decay(0.012, 0.03 * l)), 0.02, 0.45); return x; },
    crack(r, d, k) { const x = noise(r, d, 500 * k, 3600), rate = between(r, 60, 80); return each(x, (t, p) => (0.35 + 0.65 * (Math.sin(TAU * rate * (1 + p) * t) > 0)) * Math.min(t / 0.02, 1) * (1 - p) ** 1.4 * 0.85); } },
  clay: { level: -4, name: 'Clay / flesh', kind: 'material', about: 'Putty meat that squelches and slaps',
    move(r, d, f, k) { const x = each(wet(r, d, 170 * k, 1000 * k + 200, 26), (t, p) => Math.sin(Math.PI * p) * 0.75); for (let i = 0; i < 4; i++) put(x, bubble(r, between(r, 190, 420) * k, 0.07), between(r, 0.1, 0.8) * d, 0.4); return x; },
    land(r, f, k, l) { const x = buf(0.6 * l + 0.1); put(x, thud(r, 55 * k, 420 * k, 0.045 * l), 0, 0.95); put(x, each(wet(r, 0.4 * l, 300 * k, 1500, 40), decay(0.012, 0.06 * l)), 0, 0.5 + 0.4 * f); for (let i = 0; i < 5; i++) put(x, bubble(r, between(r, 200, 560) * k, 0.055 * l), between(r, 0.015, 0.2) * l, between(r, 0.25, 0.5)); return x; },
    crack(r, d, k, l) { const x = buf(d + 0.4 * l); put(x, PARTS.clay.land(r, 1, k, l), 0, 1); put(x, each(wet(r, d, 130 * k, 950, 20), decay(0.05, d * 0.4)), 0.03, 1); for (let i = 0; i < 12; i++) put(x, bubble(r, between(r, 120, 420) * k, 0.09), r() * d, between(r, 0.25, 0.6)); return x; } },
  bone: { level: 8, name: 'Bone and claws', kind: 'material', about: 'Claws that tap, spikes that crunch',
    move(r, d, f, k) { const x = buf(d); for (let i = 0; i < 3; i++) put(x, body(r, between(r, 500, 800) * k, 0.004, 5, 2, 1600), between(r, 0.3, 0.95) * d, 0.25); return x; },
    land(r, f, k, l) { const x = buf(0.35 * l); for (let i = 0, n = 3 + Math.round(6 * f); i < n; i++) put(x, body(r, between(r, 380, 800) * k, 0.007 * l, 6, 2.5, 1500 + 1300 * f), i * between(r, 0.006, 0.013) * l, between(r, 0.4, 0.8)); return x; },
    crack(r, d, k, l) { const x = buf(d + 0.2 * l); for (let i = 0; i < 14; i++) put(x, body(r, between(r, 300, 1000) * k, 0.008 * l, 7, 3, 2200), r() ** 2 * d, between(r, 0.4, 1)); return x; } },
  servo: { level: 1, name: 'Servos', kind: 'moving part', about: 'Motors that whirr with every movement',
    move(r, d, f, k) { const p = between(r, 122, 136) * k * 1.15, x = motor(d, p, t => 1 + (0.3 + 0.5 * f) * Math.sin(Math.PI * t), 0.35 + 0.25 * f); return each(filter(filter(x, 'low', 700 + 700 * f), 'high', 70), (t, q) => swell(t, q) ** 0.6 * 0.75); },
    land(r, f, k, l) { const x = buf(0.2 * l); put(x, each(filter(motor(0.16 * l, 118 * k, t => 1.2 - 0.6 * t, 0.4), 'low', 900), decay(0.004, 0.045 * l)), 0, 0.5); return x; },
    crack(r, d, k) { const x = motor(d * 1.2, 230 * k, t => Math.max(0.12, 1.25 - 1.2 * t ** 0.7), 0.8); return each(filter(x, 'low', 1500), (t, p) => (1 - p) * (0.6 + 0.4 * (Math.sin(TAU * 17 * t * (1 - p * 0.6)) > -0.3)) * 0.8); } },
  piston: { level: -2, name: 'Pistons', kind: 'moving part', about: 'Rods that hiss out and thump home',
    move(r, d, f, k) { const x = each(noise(r, d, 700, 2300 + 1900 * f), (t, p) => Math.min(p / 0.12, 1) * (1 - p) ** 0.7 * 0.62); put(x, each(noise(r, d, 90 * k, 340 * k), swell), 0, 0.3); return x; },
    land(r, f, k, l) { const x = buf(0.6 * l); put(x, thud(r, 45 * k, 210 * k, 0.05 * l), 0, 1.1); put(x, body(r, 230 * k, 0.014 * l, 10, 3, 1100), 0, 0.6); put(x, each(noise(r, 0.42 * l, 900, 2400 + 2200 * f), decay(0.02, 0.075 * l)), 0.035 * l, 0.42); return x; },
    crack(r, d) { const x = noise(r, d * 1.3, 800, 5200), rate = between(r, 22, 30); return each(x, (t, p) => Math.min(t / 0.008, 1) * (1 - p) ** 1.6 * (0.72 + 0.28 * Math.sin(TAU * rate * t * (1 - 0.6 * p))) * 0.85); } },
  gears: { level: 11, name: 'Gears', kind: 'moving part', about: 'Teeth and ratchets that tick over',
    move(r, d, f, k) { const x = buf(d + 0.05), n = Math.max(3, Math.round(d * between(r, 20, 26))); for (let i = 0; i < n; i++) put(x, body(r, (i % 2 ? 620 : 520) * k, 0.008, 7, 3, 1700), (i + between(r, -0.12, 0.12)) / n * d, 0.32 + 0.12 * r()); return x; },
    land(r, f, k, l) { const x = buf(0.3 * l); put(x, body(r, 420 * k, 0.014 * l, 12, 4, 1900), 0, 0.8); put(x, body(r, 560 * k, 0.01 * l, 9, 4, 1900), 0.045 * l, 0.5); return x; },
    crack(r, d, k) { const x = buf(d + 0.2); let at = 0, gap = 0.018; while (at < d) { put(x, body(r, between(r, 420, 1100) * k, 0.014, 8, 3, 2600), at, between(r, 0.3, 0.8) * (1 - at / d * 0.6)); at += gap; gap *= between(r, 1.02, 1.22); } return x; } },
  hose: { level: 0, name: 'Hoses', kind: 'moving part', about: 'Goo that gurgles through tubes',
    move(r, d, f, k) { const x = buf(d + 0.1); for (let i = 0, n = Math.round(4 + d * 20); i < n; i++) put(x, bubble(r, between(r, 130, 330) * k, between(r, 0.04, 0.09)), r() * d, between(r, 0.3, 0.7)); return filter(x, 'band', 330 * k, 0.6); },
    land(r, f, k, l) { const x = buf(0.4 * l); for (let i = 0; i < 7; i++) put(x, bubble(r, between(r, 140, 380) * k, 0.06), 0.03 + r() * 0.24 * l, between(r, 0.3, 0.6)); return x; },
    crack(r, d, k) { const x = each(wet(r, d, 300, 2200, 34), (t, p) => (1 - p) ** 1.5 * Math.min(t / 0.01, 1) * 0.9); put(x, PARTS.hose.move(r, d * 0.9, 1, k), 0.05, 1); return x; } },
  maw: { level: 1, name: 'Mouths', kind: 'moving part', about: 'Breath, growls and a last groan',
    move(r, d, f, k) { if (f < 0.6) return each(noise(r, d, 260 * k, 900 * k), (t, p) => swell(t, p) * 0.4); return each(throat(r, d, 92 * k, p => 0.8 + 0.5 * p, 420 * k, 1000 * k), (t, p) => Math.min(p * 3, 1) * Math.min((1 - p) * 8, 1) * 1.7); },
    land(r, f, k, l) { return each(throat(r, 0.28 * l, 105 * k, p => 1.25 - 0.5 * p, 480 * k, 1050 * k), decay(0.01, 0.07 * l)).map(v => v * 1.7 * f); },
    crack(r, d, k) { const x = throat(r, d * 1.2, 100 * k, p => 1.35 - 0.85 * p, 450 * k, 980 * k); return each(x, (t, p) => Math.min(t / 0.04, 1) * (1 - p) ** 0.8 * (0.75 + 0.25 * Math.sin(TAU * 9 * t)) * 1.7); } },
};
const ORDER = Object.keys(PARTS);

// What each part does when: [what, when, how long, how hard]. Times are for size 1.
const ACTIONS = {
  step: { name: 'Step', loud: 0.30, high: 1500, plan: [['move', 0, 0.24, 0.35], ['land', 0.23, 0, 0.5]] },
  strike: { name: 'Blow', loud: 0.62, high: 15000, plan: [['move', 0, 0.42, 0.8], ['move', 0.46, 0.13, 1], ['land', 0.57, 0, 1]] },
  hit: { name: 'Gets shot', loud: 0.36, high: 6000, plan: [['land', 0, 0, 0.65]] },
  death: { name: 'Dies', loud: 0.62, high: 15000, plan: [['crack', 0, 0.75, 1], ['land', 0.5, 0, 0.9], ['land', 0.72, 0, 0.6]] },
};
// How much of a part a hit reaches: a shot doesn't start a motor.
const REACHED = { servo: 0.15, piston: 0.35, gears: 0.4, hose: 0.6, maw: 0.7, cloth: 0.8 };

// unit: { size, parts: { id: { amount 0..100, pitch in semitones } } }. Returns { all, lanes, length }.
function build(unit, action, number, only) {
  const A = ACTIONS[action], s = unit.size, long = Math.pow(s, 0.38), k = Math.pow(s, -0.42), lanes = {};
  const used = ORDER.filter(id => (unit.parts[id]?.amount || 0) > 0 && (!only || only === id));
  let n = 0;
  for (const id of used) {
    const p = unit.parts[id], own = k * Math.pow(2, (p.pitch || 0) / 12), g = Math.pow(p.amount / 100, 1.5) * (action === 'hit' ? REACHED[id] ?? 1 : 1);
    const r = dice(hash(id + action) + number * 7919), notes = [];
    for (const [what, at, d, f] of A.plan) {
      // Not everything in a body moves at the same moment, or it would be one lump.
      const late = what === 'land' ? r() * 0.012 * long : r() * 0.05 * long;
      const x = what === 'land' ? PARTS[id].land(r, f, own, long) : PARTS[id][what](r, d * long, f, own, long);
      notes.push([x, at * long + late, what === 'move' ? 0.55 + 0.35 * f : 0.7 + 0.5 * f]); n = Math.max(n, Math.ceil((at * long + late) * RATE) + x.length);
    }
    lanes[id] = { notes, g: g * Math.pow(10, PARTS[id].level / 20) };
  }
  n = Math.max(n, 64); const all = new Float32Array(n);
  let sum = 0; for (const id of ORDER) sum += Math.pow((unit.parts[id]?.amount || 0) / 100, 3);
  // More parts are louder, but only a little: six of them shouldn't drown everybody else.
  const share = A.loud * Math.pow(s, 0.22) / Math.pow(Math.max(sum, 0.05), 0.36);
  for (const id in lanes) {
    const x = new Float32Array(n); for (const [y, at, g] of lanes[id].notes) put(x, y, at, g);
    if (A.high < 9000) { const top = id === 'piston' ? A.high * 1.7 : A.high; filter(filter(x, 'low', top), 'low', top); }
    const out = Math.min(n, 1200); for (let i = 0; i < out; i++) x[n - 1 - i] *= i / out;
    for (let i = 0; i < n; i++) { x[i] *= lanes[id].g * share; all[i] += x[i]; }
    lanes[id] = x;
  }
  for (let i = 0; i < n; i++) all[i] = Math.tanh(all[i] * 1.15) * 0.95;
  return { all, lanes, length: n / RATE };
}

// --- Guns: a shot is a mechanism, an explosion, a barrel, what flies out and the country around it. ---
// Each returns [[samples, when], ...] for one shot. big: seconds that everything takes longer.
const tail = (r, d, lo, hi, a) => each(noise(r, d, lo, hi), (t, p) => Math.min(t / a, 1) * Math.exp(-t / (d / 5)) * (1 - p));
// Seconds for size 1 in which a machine fills up before it shoots. For the Grinder that is the wind_up
// in its data file.
const FILL = 0.674;
// Two motors that don't quite agree, dull enough not to squeak.
function whirr(r, d, pitch, bend, loud) {
  const x = motor(d, pitch, bend, 0.5), y = motor(d, pitch * 1.034, bend, 0.7), air = noise(r, d, 300, 1300);
  for (let i = 0; i < x.length; i++) x[i] = x[i] * 0.6 + y[i] * 0.5 + air[i] * 0.12;
  return each(filter(filter(x, 'low', 1000), 'high', 80), loud);
}
// A lump of wet meat hits something flat: the slap, its weight, what squeezes out, and how it peels off.
function splat(r, k, h) {
  return [[each(noise(r, 0.12, 380 * k, 2100), decay(0.0008, 0.011)), 0, 1.1 * h], [each(noise(r, 0.2, 75 * k, 330 * k), decay(0.002, 0.03)), 0, 1.2 * h],
    [each(wet(r, 0.16, 260 * k, 1300, 70), decay(0.006, 0.035)), 0.006, 0.9 * h], [bubble(r, between(r, 170, 260) * k, 0.045), 0.045, 0.6 * h]];
}
const GUN = {
  lock: { level: 7, name: 'Mechanism', kind: 'the machine', about: 'The hammer falls, the bolt runs back and home',
    shot: (r, k, l) => [[body(r, 900 * k, 0.005, 8, 4, 3200), 0], [body(r, 520 * k, 0.012 * l, 12, 5, 2400), between(r, 0.045, 0.06) * l], [body(r, 380 * k, 0.016 * l, 14, 5, 2200), between(r, 0.1, 0.125) * l]],
    load: (r, k, l) => [[body(r, 480 * k, 0.014 * l, 12, 5, 2400), 0], [each(noise(r, 0.12 * l, 500 * k, 2400), swell), 0.04 * l, 0.35], [body(r, 330 * k, 0.022 * l, 16, 6, 2300), 0.2 * l], [body(r, 560 * k, 0.012, 10, 5, 2600), 0.42 * l], [body(r, 300 * k, 0.03 * l, 18, 6, 2200), 0.55 * l]] },
  crack: { level: 3, name: 'Crack', kind: 'the shot', about: 'The bullet breaks the air, sharp and dry',
    shot: (r, k) => [[each(noise(r, 0.05, 1500, 11000), decay(0.0002, 0.0035)), 0.002, 1.5], [each(noise(r, 0.05, 2200 * Math.sqrt(k), 7000), decay(0.0003, 0.007)), 0.004, 0.6]] },
  blast: { level: 0, name: 'Blast', kind: 'the shot', about: 'Gas tears out of the muzzle',
    shot: (r, k, l) => [[each(noise(r, 0.35 * l, 170 * k, 2300), decay(0.0008, 0.024 * l)), 0.003, 1.2], [each(noise(r, 0.4 * l, 260 * k, 1100), decay(0.006, 0.055 * l)), 0.008, 0.5]] },
  boom: { level: 0, name: 'Boom', kind: 'the shot', about: 'The weight that is felt in the chest',
    shot: (r, k, l) => [[each(noise(r, 0.9 * l, 34 * k, 125 * k), decay(0.003, 0.085 * l)), 0.004, 1.3], [thud(r, 70 * k, 260 * k, 0.03 * l), 0.003, 0.6]] },
  barrel: { level: 6, name: 'Barrel', kind: 'the machine', about: 'Iron that shakes, too thick to ring',
    shot: (r, k, l) => [[body(r, 210 * k, 0.04 * l, 26, 7, 2000), 0.004], [PARTS.metal.move(r, 0.16 * l, 0.6, k), 0.03 * l, 0.6]] },
  recoil: { level: 2, name: 'Recoil', kind: 'the machine', about: 'A piston takes the kick and hisses back',
    shot: (r, k, l) => [[thud(r, 80 * k, 380 * k, 0.03 * l), 0.022 * l, 0.8], [each(noise(r, 0.3 * l, 800, 3300), (t, p) => swell(t, p) * (1 - p)), 0.06 * l, 0.45]],
    load: (r, k, l) => [[each(noise(r, 0.4 * l, 700, 3000), (t, p) => swell(t, p) * (1 - p)), 0.1 * l, 0.5]] },
  casing: { level: 11, name: 'Casings', kind: 'the machine', about: 'Empty shells that drop and roll',
    shot: (r, k, l) => { const f = between(r, 1500, 2100) * Math.sqrt(k), out = []; let at = between(r, 0.26, 0.4) * l, gap = 0.1 * l, g = 0.8; for (let i = 0; i < 6; i++) { out.push([body(r, f * between(r, 0.95, 1.05), 0.011, 7, 1.6, 4200), at, g]); at += gap; gap *= 0.66; g *= 0.68; } return out; } },
  throat: { level: -4, name: 'Living throat', kind: 'the machine', about: 'Flesh that gulps the next round down',
    shot: (r, k, l) => [[PARTS.clay.land(r, 0.6, k, l), 0.02, 0.5], [each(wet(r, 0.3 * l, 160 * k, 1000, 24), swell), 0.16 * l, 0.8], [bubble(r, 190 * k, 0.12 * l), 0.24 * l, 0.7]],
    load: (r, k, l) => [[each(wet(r, 0.6 * l, 160 * k, 1000, 20), swell), 0.05 * l, 0.9], [bubble(r, 160 * k, 0.16 * l), 0.35 * l, 0.8]] },
  mill: { level: 9, name: 'Meat mill', kind: 'the machine', about: 'Teeth that crunch faster and faster, until it is let go',
    shot: (r, k, l) => [[PARTS.bone.crack(r, 0.09 * l, k * 0.8, l), 0.004, 0.8], [PARTS.gears.move(r, 0.2 * l, 0.6, k * 0.8), 0.1 * l, 0.35]],
    load: (r, k, l) => { const d = FILL * l, out = []; for (let t = 0.02, gap = 0.1; t < d * 0.93; t += gap * between(r, 0.7, 1.3), gap = Math.max(gap * 0.88, 0.035)) out.push([body(r, between(r, 260, 620) * k, 0.011, 9, 4, 1700), t, 0.3 + 0.4 * t / d], [PARTS.bone.crack(r, 0.05, k * 0.7, 0.8), t + 0.01, 0.2 + 0.45 * t / d]); return out; } },
  whir: { level: 9, name: 'Whirring', kind: 'the machine', about: 'A motor that labors up to speed, and runs down after the shot',
    shot: (r, k, l) => [[whirr(r, 0.5 * l, 118 * k, p => 1.45 - 1.05 * Math.sqrt(p), (t, p) => (1 - p) ** 1.5), 0.03, 0.7]],
    load: (r, k, l) => [[whirr(r, FILL * l, 118 * k, p => 0.5 + 0.95 * p ** 0.7 + 0.03 * Math.sin(p * 40), (t, p) => Math.min(t / 0.08, 1) * (0.55 + 0.45 * p) * Math.min((1 - p) / 0.05, 1)), 0, 1]] },
  viscera: { level: 3, name: 'Viscera', kind: 'what flies out', about: 'Meat that churns, swells and is spat out',
    shot: (r, k, l) => { const out = [[each(wet(r, 0.4 * l, 170 * k, 1500, 60), decay(0.002, 0.07 * l)), 0, 1.7], [PARTS.clay.land(r, 1, k * 0.8, l), 0, 1.3], [PARTS.clay.crack(r, 0.3 * l, k, l), 0.02, 0.8]];
      for (let i = 0; i < 9; i++) out.push([PARTS.clay.land(r, between(r, 0.3, 0.7), k * between(r, 1.1, 2), 0.5), between(r, 0.14, 0.42) * l, between(r, 0.15, 0.4)]); return out; },
    load: (r, k, l) => { const d = FILL * l, out = [[each(wet(r, d, 130 * k, 900, 22), (t, p) => (0.3 + 0.9 * p * p) * Math.min((1 - p) / 0.04, 1)), 0, 0.8]];
      for (let i = 0; i < 26; i++) { const p = Math.sqrt(r()) * 0.88; out.push([bubble(r, between(r, 110, 230) * k * (1 + 1.3 * p), between(r, 0.05, 0.12)), p * d, between(r, 0.3, 0.6) * (0.6 + 0.8 * p)]); }
      for (const p of [0.1, 0.36, 0.56, 0.71, 0.82, 0.9]) out.push([PARTS.clay.land(r, 0.5 + p / 2, k * (0.8 + p * 0.5), 0.6), p * d, 0.35 + 0.6 * p]);   // each lump that is stuffed in
      return out; } },
  slap: { level: 5, name: 'Thrown meat', kind: 'what flies out', about: 'Lumps of ground beef that slap against a wall and bounce',
    shot: (r, k, l) => { const out = [];
      for (const [at, g] of [[0.05, 1], [0.12, 0.45], [0.2, 0.35]]) for (let n = 0, t = at * l * between(r, 0.9, 1.1), gap = between(r, 0.17, 0.21), h = g; n < 5 && t < 0.86; n++, t += gap, gap *= 0.68, h *= 0.74) out.push(...splat(r, k * between(r, 0.9, 1.15) * (1 + 0.12 * n), h).map(([x, late, y]) => [x, t + late, y]));
      return out; } },
  echo: { level: 1, name: 'Echo', kind: 'around it', about: 'The shot comes back from hills and walls',
    shot: (r, k, l) => { const out = [[tail(r, 1.5 * Math.sqrt(l), 90, 850, 0.05), 0.05, 0.45]]; for (const at of [0.11, 0.19, 0.31, 0.46]) out.push([each(noise(r, 0.25, 160, 1500 - at * 1900), decay(0.006, 0.028)), at * between(r, 0.9, 1.1) * Math.sqrt(l), 0.55 * Math.exp(-at * 3)]); return out; } },
};
const SHOTS = { shot: { name: 'Shot', loud: 0.8, at: [0] }, burst: { name: 'Burst', loud: 0.72, at: [0, 0.17, 0.34, 0.51, 0.68] }, load: { name: 'Load', loud: 0.4, at: [0] } };

// --- Marches: everybody has feet, gear and a pace of their own. Nobody is recorded twice. ---
const MARCH = {
  order: { silent: true, level: 0, name: 'In step', kind: 'the people', about: 'Left is a crowd, right a parade' },
  feet: { level: 1, name: 'Feet', kind: 'the people', about: 'Heels and soles, one person at a time', note: (r, k) => { const x = buf(0.16); put(x, thud(r, 70 * k, 330 * k, 0.018), 0, 1); put(x, thud(r, 160 * k, 700, 0.01), between(r, 0.035, 0.055), 0.45); return x; }, high: 900 },
  ground: { level: 6, name: 'Ground', kind: 'the people', about: 'Dirt and gravel under each of them', note: (r, k) => { const x = buf(0.2); for (let i = 0; i < 7; i++) put(x, each(noise(r, 0.02, 350 * k, 1700), decay(0.001, 0.004)), 0.01 + r() * 0.11, between(r, 0.2, 0.7)); put(x, each(noise(r, 0.14, 250, 1100), swell), 0.01, 0.25); return x; }, high: 1700 },
  gear: { level: 12, name: 'Metal gear', kind: 'what they carry', about: 'Plates and buckles that knock, dulled by cloth', share: 0.6, note: (r, k) => { const x = buf(0.25); for (let i = 0, n = 2 + Math.floor(r() * 3); i < n; i++) put(x, body(r, between(r, 380, 900) * k, 0.012, 9, 4, 1400), r() * 0.12, between(r, 0.3, 0.8)); return x; }, high: 1800 },
  shafts: { level: 11, name: 'Wood', kind: 'what they carry', about: 'Spears, stocks and shields that tap', share: 0.35, note: (r, k) => body(r, between(r, 260, 480) * k, 0.014, 7, 3, 1100), high: 1600 },
  cloth: { level: -6, name: 'Cloth and leather', kind: 'what they carry', about: 'Coats that swish and straps that creak', note: (r, k) => { const x = each(noise(r, 0.26, 300 * k, 1500), swell); if (r() < 0.3) put(x, PARTS.wood.move(r, 0.12, 0.5, 1.4 * k), 0.05, 0.4); return x; }, high: 1700 },
  breath: { level: -1, name: 'Breath and grunts', kind: 'the people', about: 'Lungs at work, now and then a voice', share: 0.18, note: (r, k) => r() < 0.75 ? each(noise(r, 0.3, 350 * k, 1300), swell).map(v => v * 0.5) : each(throat(r, 0.2, between(r, 95, 150), p => 1.1 - 0.3 * p, 500, 1100), swell).map(v => v * 1.3), high: 1800 },
  hooves: { level: 8, name: 'Hooves', kind: 'among them', about: 'Riders between the ranks', share: 0.3, note: (r, k) => { const x = buf(0.3); for (const at of [0, 0.075, 0.16]) put(x, body(r, between(r, 170, 260) * k, 0.012, 6, 3, 900), at + r() * 0.012, between(r, 0.6, 1)); return x; }, high: 1200 },
  engine: { level: 2, name: 'Engines', kind: 'among them', about: 'Boilers that chuff and wheels that grind', high: 1300,
    bed(r, d, pace, k) { const x = each(noise(r, d, 45, 190), () => 0.3); for (let t = 0; t < d; t += pace / 2) { put(x, each(noise(r, 0.2, 180, 1100), decay(0.012, 0.035)), t + r() * 0.015, between(r, 0.5, 0.8)); put(x, body(r, 230 * k, 0.012, 8, 3, 900), t + pace * 0.22, 0.3); } return x; } },
  drum: { level: 2, name: 'Drum', kind: 'among them', about: 'Skin and hall, far back in the column', high: 700,
    bed(r, d, pace) { const x = buf(d); for (let i = 0, t = 0; t < d; i++, t += pace) { put(x, each(noise(r, 0.4, 60, 170), decay(0.003, 0.07)), t, i % 4 ? 0.7 : 1.2); if (i % 4 === 3) put(x, each(noise(r, 0.25, 90, 260), decay(0.003, 0.04)), t + pace / 2, 0.6); } return x; } },
};
const PACES = { march: { name: 'March', loud: 0.42, pace: 0.56, long: 4.6 }, charge: { name: 'Charge', loud: 0.6, pace: 0.34, long: 4.0 } };

const SETS = {
  unit: { parts: PARTS, actions: ACTIONS, low: 0.4, high: 5, size: 'Size' },
  gun: { parts: GUN, actions: SHOTS, low: 0.4, high: 5, size: 'Caliber' },
  march: { parts: MARCH, actions: PACES, low: 3, high: 120, size: 'How many' },
};
const amount = (u, id) => u.parts[id]?.amount || 0;
function finish(u, set, lanes, n, loud, isLoop) {
  let sum = 0; for (const id in set) if (!set[id].silent) sum += Math.pow(amount(u, id) / 100, 3);
  const share = loud / Math.pow(Math.max(sum, 0.05), 0.33), all = new Float32Array(n);
  for (const id in lanes) {
    const x = lanes[id], g = share * Math.pow(amount(u, id) / 100, 1.5) * Math.pow(10, set[id].level / 20), out = isLoop ? 0 : Math.min(n, 1600);
    for (let i = 0; i < out; i++) x[n - 1 - i] *= i / out;
    for (let i = 0; i < n; i++) { x[i] *= g; all[i] += x[i]; }
  }
  for (let i = 0; i < n; i++) all[i] = Math.tanh(all[i] * 1.15) * 0.95;
  return { all, lanes, length: n / RATE };
}
function buildGun(u, action, number, only) {
  const A = SHOTS[action], k = Math.pow(u.size, -0.5), l = Math.pow(u.size, 0.45), lanes = {}, r0 = dice(number * 97 + 5);
  // rhythm: a gun that fires more than one barrel, and what is pumped by hand after it, if anything, in seconds.
  const own_time = action === 'shot' && u.rhythm, pump = own_time && own_time.pump;
  const starts = own_time ? own_time.shots : A.at.map((t, i) => t * Math.sqrt(l) + (i ? (r0() - 0.5) * 0.012 : 0)), notes = []; let n = 64;
  for (const id in GUN) {
    if (!amount(u, id) || only && only !== id) continue;
    const r = dice(hash(id + action) + number * 7919), own = k * Math.pow(2, (u.parts[id].pitch || 0) / 12), make = GUN[id][action === 'load' ? 'load' : 'shot'];
    lanes[id] = null;
    const when = !own_time ? starts : id === 'casing' && pump ? [pump[0] - 0.2 * l] : id === 'echo' || id === 'throat' ? [starts[starts.length - 1]] : starts;
    if (pump && id === 'lock') {
      for (const [i, at] of pump.entries()) for (const [x, t, g] of [[body(r, (i ? 300 : 420) * own, 0.02 * l, 16, 6, 2600), 0, 1.1], [body(r, 640 * own, 0.009, 9, 5, 3000), 0.012, 0.6], [each(noise(r, 0.07, 600, 2600), swell), i ? -0.06 : 0.02, 0.35]]) { notes.push([id, x, at + t, g]); n = Math.max(n, Math.ceil((at + t) * RATE) + x.length); }
      continue;
    }
    if (make) for (const at of when) for (const [x, t, g = 1] of make(r, own, l)) { notes.push([id, x, at + t, g * between(r, 0.88, 1.1)]); n = Math.max(n, Math.ceil((at + t) * RATE) + x.length); }
  }
  for (const id in lanes) lanes[id] = new Float32Array(n); for (const [id, x, at, g] of notes) put(lanes[id], x, at, g);
  return finish(u, GUN, lanes, n, A.loud * Math.pow(u.size, 0.12));
}
// With loop, in seconds, it closes: everybody takes a whole number of steps in it, and what goes over
// the end comes in at the beginning.
function buildMarch(u, action, number, only, loop) {
  const A = loop ? { ...PACES[action], long: loop, pace: loop / (4 * Math.round(loop / PACES[action].pace / 4)) } : PACES[action], n = Math.round(A.long * RATE), lanes = {}, people = Math.max(1, Math.round(u.size)), heard = Math.min(people, 45);
  const order = amount(u, 'order') / 100, who = dice(number * 31 + 7), one = [];
  for (let i = 0; i < heard; i++) one.push({ late: (who() - 0.5) * A.pace * (1 - order) * 1.0 + (who() - 0.5) * 0.05, pace: A.pace * (1 + (who() - 0.5) * 0.16 * (1 - order)), near: 0.35 + 0.65 * who() ** 2, high: 0.85 + 0.3 * who() });
  if (loop) for (const p of one) { p.pace = loop / Math.round(loop / p.pace); p.late = (p.late + loop) % p.pace; }
  const place = (into, x, at, g) => { if (!loop) return put(into, x, at, g); for (let i = 0, k = Math.round((at + loop) * RATE); i < x.length; i++, k++) into[k % n] += x[i] * g; };
  for (const id in MARCH) {
    const P = MARCH[id]; if (P.silent || !amount(u, id) || only && only !== id) continue;
    const r = dice(hash(id + action) + number * 7919), own = Math.pow(2, (u.parts[id].pitch || 0) / 12), x = new Float32Array(n); lanes[id] = x;
    if (P.bed && loop) {   // the end goes over into the beginning, on the same beat
      const over = Math.round(A.pace * RATE), y = P.bed(r, loop + A.pace, A.pace, own);
      for (let i = 0; i < n; i++) x[i] = i < over ? y[i] * Math.sin(Math.PI / 2 * i / over) + y[n + i] * Math.cos(Math.PI / 2 * i / over) : y[i];
    } else if (P.bed) put(x, P.bed(r, A.long, A.pace, own), 0);
    else {
      const kept = []; for (let i = 0; i < 14; i++) kept.push(P.note(r, own * between(r, 0.88, 1.14)));
      const g = 1 / Math.pow(heard * (P.share || 1) + 1, 0.42);
      for (const p of one) for (let t = p.late; t < A.long; t += p.pace) if (r() < (P.share || 1)) place(x, kept[Math.floor(r() * 14)], t + (r() - 0.5) * 0.018, t < 0 ? 0 : g * p.near * between(r, 0.6, 1.2) * 1.7);
    }
    const high = P.high * (action === 'charge' ? 1.3 : 1);
    if (loop) { const twice = new Float32Array(n * 2); twice.set(x); twice.set(x, n); x.set(filter(filter(twice, 'low', high), 'low', high * 1.5).subarray(n)); continue; }
    filter(filter(x, 'low', high), 'low', high * 1.5);
    for (let i = 0, m = 0.12 * RATE; i < m; i++) x[i] *= i / m; for (let i = 0, m = 0.5 * RATE; i < m; i++) x[n - 1 - i] *= i / m;
  }
  return finish(u, MARCH, lanes, n, A.loud * Math.pow(people / 20, 0.12), !!loop);
}
// One step of one person out of a march. Not everything is heard in each.
function buildStride(u, number, low = 1) {
  const x = buf(0.42), r = dice(hash('stride' + u.id) + number * 7919);
  for (const id of ['feet', 'ground', 'gear', 'shafts', 'cloth', 'breath']) {
    const P = MARCH[id], share = { feet: 1, ground: 1, breath: number % 4 ? 0 : 1 }[id] ?? P.share ?? 0.6;
    if (r() > share || !share) continue;
    const y = P.note(r, low * Math.pow(2, (u.parts[id]?.pitch || 0) / 12)), late = id === 'feet' ? 0 : r() * 0.03;
    put(x, filter(y, 'low', P.high), late, Math.pow(amount(u, id) / 100, 1.5) * Math.pow(10, P.level / 20));
  }
  return x;
}
const buildAny = (u, action, number, only) => u.kind === 'gun' ? buildGun(u, action, number, only) : u.kind === 'march' ? buildMarch(u, action, number, only) : build(u, action, number, only);
const api = { RATE, SETS, build: buildAny, buildMarch, buildStride, dice, hash, filter };
if (typeof module !== 'undefined' && module.exports) module.exports = api; else root.Stack = api;
})(typeof globalThis !== 'undefined' ? globalThis : this);
