// Makes the sounds of the game that are stacked, as game_sounds.json says, with the same code as the page.
//
// Don't run it by itself, but python3 art/sounds.py, with the names of sets or without for all.
//
// In game_sounds.json: set -> {
//   from     the recipe in units.json
//   as       close: all of it, for the direct feed. drone: without what its microphone can't make out,
//            the echo and the living throat. many: several of those at once. loop: a march that closes.
//            load: what comes before the shot, up to the moment of it
//            step: one step of one person of a march. steps: several of them
//            unit_step, unit_strike, unit_hit, unit_death: what a unit does, stacked from its materials and
//            moving parts, see resources/materials/CLAUDE.md
//   count    of what a unit does: so many of them at once, for the many of a SoundKind
//   deep     of what a unit does: how much weight is behind it, 0 to 1, for the close of a blow
//   heard    how loud it comes out, in decibels. So a changed recipe doesn't change the balance, which is
//            in the SoundKind and the CrowdLayer
//   files    how many different ones, 5 if left out
//   people   of a march. low, high: how deep a step is, and the highest that is left of it, in hertz
// }
const fs = require('fs'), path = require('path');
const { RATE, build, buildMarch, buildStride, dice, hash, filter } = require('./stack.js');
const { filter: weigh, top } = require('../shaper/shape.js');
const FOLDER = path.join(__dirname, '..', '..', 'resources', 'sounds'), LOOP_SECONDS = 7;
const GAME = require('./game_sounds.json');
const UNITS = Object.fromEntries(require('./units.json').map(u => [u.id, { ...u, parts: Object.fromEntries(
  Object.entries(u.parts).map(([id, p]) => [id, typeof p === 'number' ? { amount: p, pitch: 0 } : p])) }]));

function write(name, x, isLoop) {
  const chunk = (id, body) => { const h = Buffer.alloc(8); h.write(id, 'latin1'); h.writeUInt32LE(body.length, 4); return Buffer.concat([h, body]); };
  const fmt = Buffer.alloc(16); fmt.writeUInt16LE(1, 0); fmt.writeUInt16LE(1, 2); fmt.writeUInt32LE(RATE, 4); fmt.writeUInt32LE(RATE * 2, 8); fmt.writeUInt16LE(2, 12); fmt.writeUInt16LE(16, 14);
  const data = Buffer.alloc(x.length * 2);
  for (let i = 0; i < x.length; i++) data.writeInt16LE(Math.round(Math.max(-1, Math.min(1, x[i])) * 32767), i * 2);
  const parts = [Buffer.from('WAVE', 'latin1'), chunk('fmt ', fmt), chunk('data', data)];
  if (isLoop) {   // all of it repeats
    const s = Buffer.alloc(60); s.writeUInt32LE(31250, 8); s.writeUInt32LE(60, 12); s.writeUInt32LE(1, 28); s.writeUInt32LE(x.length - 1, 48); parts.push(chunk('smpl', s));
  }
  fs.writeFileSync(path.join(FOLDER, name + '.wav'), chunk('RIFF', Buffer.concat(parts)));
}
// The loudest tenth of a second, in decibels, with bass counting less, as in ears (ITU BS.1770).
function heard(x) {
  const y = new Float32Array(x.length + 6400); y.set(x, 3200);
  weigh(y, 'high', 60, 0, 0.5); weigh(y, 'highshelf', 1500, 4);
  let sum = 0, most = 0;
  for (let i = 0; i < y.length; i++) { sum += y[i] * y[i]; if (i >= 3200) sum -= y[i - 3200] * y[i - 3200]; most = Math.max(most, sum); }
  return 10 * Math.log10(most / 3200 + 1e-12);
}
// Rounds off what goes over 0.6, so that nothing goes over 0.95.
const soft = (x, by) => { const peak = top(x); return x.map(v => { const a = Math.abs(v * by); return a <= 0.6 || peak * by <= 0.95 ? v * by : Math.sign(v) * (0.6 + 0.35 * Math.tanh((a - 0.6) / 0.35)); }); };
const mean = list => list.reduce((a, b) => a + b, 0) / list.length;
// Without the silence at its end.
function trim(x, longest) {
  const quiet = top(x) * 0.004; let end = Math.min(x.length, Math.round(longest * RATE));
  while (end > 400 && Math.abs(x[end - 1]) < quiet) end--;
  const y = x.slice(0, end), out = Math.min(Math.round(end * 0.2), 4000); for (let i = 0; i < out; i++) y[end - 1 - i] *= i / out; return y;
}
function gather(make, count, spread, r) {
  const all = []; for (let i = 0; i < count; i++) all.push([make(i), i ? r() * spread : 0, 0.55 + 0.45 * r()]);
  const y = new Float32Array(Math.max(...all.map(([x, at]) => x.length + Math.ceil(at * RATE))));
  for (const [x, at, g] of all) { const from = Math.round(at * RATE); for (let i = 0; i < x.length; i++) y[from + i] += x[i] * g; } return y;
}
// The weight behind a blow: a thud without a note, and what gives way after it.
function deepen(x, amount, long, low, r) {
  const n = Math.ceil(0.9 * long * RATE), y = new Float32Array(Math.max(n, x.length)); y.set(x);
  for (const [lo, hi, decay, g] of [[38, 190, 0.075, 1], [70, 420, 0.03, 0.6]]) {
    let z = new Float32Array(n); for (let i = 0; i < n; i++) z[i] = r() * 2 - 1;
    z = filter(filter(filter(z, 'high', lo * low), 'low', hi * low), 'low', hi * low); const peak = top(z);
    for (let i = 0; i < n; i++) { const t = i / RATE; y[i] += z[i] / peak * g * amount * Math.min(t / 0.002, 1) * Math.exp(-t / (decay * long)); }
  }
  return y;
}
function make(name, how, i) {
  const u = UNITS[how.from]; if (!u) throw Error(name + ' is made from ' + how.from + ', which units.json does not have');
  const r = dice(hash(name) + i), without = (...ids) => ({ ...u, parts: Object.fromEntries(Object.entries(u.parts).filter(([id]) => !ids.includes(id))) });
  const step = n => filter(filter(buildStride({ ...u, id: name }, n, how.low), 'low', how.high), 'low', how.high);
  if (how.as.startsWith('unit_')) {
    // The game plays a blow when it lands, so the swing before it is left out. Of a step a little stays,
    // because the next one comes soon.
    const long = Math.pow(u.size, 0.38), from = Math.floor(({ unit_strike: 0.57, unit_step: 0.13 }[how.as] || 0) * long * RATE);
    const act = n => { const x = build(u, how.as.slice(5), n).all.slice(from); return how.deep ? deepen(x, how.deep, long, Math.pow(u.size, -0.42), dice(hash(name + 'deep') + n)) : x; };
    return trim(how.count ? gather(n => act(i * 10 + n), how.count, 0.3, r) : act(i), 2.2);
  }
  switch (how.as) {
    case 'load': { const x = build(u, 'load', i).all; let end = x.length; while (Math.abs(x[end - 1]) < 0.004) end--; return x.slice(0, end); }   // at its loudest when it ends, so it doesn't fade
    case 'close': return trim(build(u, 'shot', i).all, 2.6);
    case 'drone': return trim(build(without('echo', 'throat'), 'shot', i).all, 0.9);
    case 'many': return trim(gather(n => build(without('echo', 'throat'), 'shot', i * 10 + n).all, 6, 0.24, r), 0.9);
    case 'loop': return buildMarch({ ...u, size: how.people }, 'march', i, null, LOOP_SECONDS).all;
    case 'step': return trim(step(i), 0.4);
    case 'steps': return trim(gather(n => step(i * 10 + n), 6, 0.14, r), 0.5);
  }
  throw Error(name + ' is made as nothing known: ' + how.as);
}
for (const name of process.argv.slice(2).length ? process.argv.slice(2) : Object.keys(GAME)) {
  const how = GAME[name], isLoop = how.as === 'loop', many = isLoop ? 1 : how.files || 5, list = [];
  for (let i = 1; i <= many; i++) list.push(make(name, how, i));
  let by = Math.pow(10, (how.heard - mean(list.map(heard))) / 20), out = [];
  for (let turn = 0; turn < 12; turn++) {
    out = list.map(x => soft(x, by)); const off = how.heard - mean(out.map(heard));
    if (Math.abs(off) < 0.1) break; by *= Math.pow(10, off / 20);
  }
  out.forEach((x, i) => write(isLoop ? name : name + '_' + (i + 1), x, isLoop));
  console.log(name.padEnd(20), 'heard', mean(out.map(heard)).toFixed(1), 'peak', mean(out.map(top)).toFixed(2), 'squeezed', (20 * Math.log10(by * mean(list.map(top)) / mean(out.map(top)))).toFixed(1), 'seconds', mean(out.map(x => x.length / RATE)).toFixed(2));
}
