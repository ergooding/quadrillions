// Shapes the sounds of the game as the files in art/shaper/rounds/ say, with the same code as the page.
//
// Don't run it by itself, but python3 art/sounds.py, with the names of sets or without for all. That
// makes the sounds anew and then calls this. Files that are shaped already would be shaped twice.
const fs = require('fs'), path = require('path');
const { shape, filter, top, dice, hash, RATE } = require('./shape.js');
const FOLDER = path.join(__dirname, '..', '..', 'resources', 'sounds');
const ROUNDS = path.join(__dirname, 'rounds');

function read(name) {
  const b = fs.readFileSync(path.join(FOLDER, name + '.wav'));
  let at = 12;
  while (b.toString('latin1', at, at + 4) !== 'data') at += 8 + b.readUInt32LE(at + 4);
  const n = b.readUInt32LE(at + 4) / 2, x = new Float32Array(n);
  for (let i = 0; i < n; i++) x[i] = b.readInt16LE(at + 8 + i * 2) / 32768;
  return x;
}
function write(name, x, isLoop) {
  const chunk = (id, body) => { const h = Buffer.alloc(8); h.write(id, 'latin1'); h.writeUInt32LE(body.length, 4); return Buffer.concat([h, body]); };
  const fmt = Buffer.alloc(16); fmt.writeUInt16LE(1, 0); fmt.writeUInt16LE(1, 2); fmt.writeUInt32LE(32000, 4); fmt.writeUInt32LE(64000, 8); fmt.writeUInt16LE(2, 12); fmt.writeUInt16LE(16, 14);
  const data = Buffer.alloc(x.length * 2);
  for (let i = 0; i < x.length; i++) data.writeInt16LE(Math.max(-32768, Math.min(32767, Math.round(x[i] * 32768))), i * 2);
  const parts = [Buffer.from('WAVE', 'latin1'), chunk('fmt ', fmt), chunk('data', data)];
  if (isLoop) {   // all of it repeats
    const s = Buffer.alloc(60); s.writeUInt32LE(31250, 8); s.writeUInt32LE(60, 12); s.writeUInt32LE(1, 28); s.writeUInt32LE(x.length - 1, 48); parts.push(chunk('smpl', s));
  }
  fs.writeFileSync(path.join(FOLDER, name + '.wav'), chunk('RIFF', Buffer.concat(parts)));
}

// The loudest tenth of a second, in decibels, with bass counting less, as in ears (ITU BS.1770).
function heard(x) {
  const y = new Float32Array(x.length + 6400); y.set(x, 3200);
  filter(y, 'high', 60, 0, 0.5); filter(y, 'highshelf', 1500, 4);
  let sum = 0, most = 0;
  for (let i = 0; i < y.length; i++) { sum += y[i] * y[i]; if (i >= 3200) sum -= y[i - 3200] * y[i - 3200]; most = Math.max(most, sum); }
  return 10 * Math.log10(most / 3200 + 1e-12);
}
// Rounds off what goes over 0.6, so that nothing goes over 0.95.
const soft = (x, by) => { const peak = top(x); return x.map(v => { const a = Math.abs(v * by); return a <= 0.6 || peak * by <= 0.95 ? v * by : Math.sign(v) * (0.6 + 0.35 * Math.tanh((a - 0.6) / 0.35)); }); };
const mean = list => list.reduce((a, b) => a + b, 0) / list.length;

// A loudspeaker with a loose wire: the note wavers, and now and then it cuts out for a moment.
function loose(x, share, seed) {
  const r = dice(seed), y = new Float32Array(x.length), deep = 0.0011 * share, slow = 3 + 2 * r(), quick = 11 + 5 * r();
  for (let i = 0; i < x.length; i++) {
    const t = i / RATE, p = i - RATE * deep * (1 + 0.7 * Math.sin(6.283 * slow * t) + 0.3 * Math.sin(6.283 * quick * t)), k = Math.floor(p);
    if (k >= 0 && k + 1 < x.length) y[i] = x[k] + (x[k + 1] - x[k]) * (p - k);
  }
  for (let at = 0.05 + 0.1 * r(); at < x.length / RATE; at += 0.05 + 0.3 * r() / share) {
    const from = Math.round(at * RATE), long = Math.round((0.006 + 0.016 * r()) * RATE), rest = 0.1 + 0.2 * r();
    for (let i = 0; i < long && from + i < y.length; i++) y[from + i] *= 1 - (1 - rest) * Math.min(1, i / 40, (long - i) / 40);
    at += long / RATE;
  }
  return y;
}

// rounds/01.json and so on, one for each page that Evan worked on. Each goes over the files as the one
// before it left them, because that is what its page was made from. In it: set -> {
//   files, loop, hits   as in the catalog of the page
//   settings            what Evan set on the page, or what was chosen to follow a note of Evan's
//   other               { files, loop }: what settings.other mixes in, as it was before the round
//   base                instead of its own files, start from those of this set, already shaped
//   change              settings that replace some of Evan's, because of a note
//   then                settings for a second round over the result
//   beats               [[seconds, decibels], ...]: play it so many times, each a little different
//   loose               from 0 to 1: how much of a loose wire the loudspeaker has, for alerts
//   volume              decibels by which it is louder than before the round
//   raised              part of the makeup in the sound's data, which is the sum of all rounds: the
//                       files are so many decibels quieter than before, to leave room for sharp peaks. With it, a sound is as loud as it was.
//                       0 for the close versions of guns, which play without it
// }
const wanted = process.argv.slice(2);
const isWanted = stem => !wanted.length || wanted.includes(stem);
function apply(shapes) {
  const start = {}, made = {};
  // Everything is read before anything is written, because one can be mixed into another.
  for (const s of Object.values(shapes)) for (const file of [...s.files, ...(s.other ? s.other.files : [])]) start[file] = start[file] || read(file);

  function make(stem) {
    if (made[stem]) return made[stem];
    const s = shapes[stem], from = s.base ? make(s.base) : s.files.map(f => start[f]);
    const round = (x, settings, number, k) => shape(x, settings, { name: stem, number, isLoop: s.loop, hits: s.hits,
      other: s.other && start[s.other.files[k % s.other.files.length]], otherIsLoop: s.other && s.other.loop });
    return made[stem] = s.files.map((_, i) => {
      const one = (k, number) => {
        let x = round(from[k % from.length], { ...s.settings, ...s.change }, number, k);
        if (s.loose) x = loose(x, s.loose, hash(stem) + number);
        if (s.then) x = round(x, s.then, number + 50, k);
        return x;
      };
      if (!s.beats) return one(i, i + 1);
      const hits = s.beats.map(([, db], b) => one(i + b, i + 1 + 10 * b).map(v => v * Math.pow(10, db / 20)));
      const all = new Float32Array(Math.max(...hits.map((x, b) => Math.round(s.beats[b][0] * RATE) + x.length)));
      hits.forEach((x, b) => { const at = Math.round(s.beats[b][0] * RATE); for (let k = 0; k < x.length; k++) all[at + k] += x[k]; });
      return all;
    });
  }

  for (const stem of Object.keys(shapes).filter(isWanted)) {
    const s = shapes[stem], result = make(stem);
    if (s.loop) { s.files.forEach((file, i) => write(file, result[i].map(v => v * Math.pow(10, ((s.volume || 0) - (s.raised || 0)) / 20)), true)); continue; }
    const level = mean(s.files.map(f => heard(start[f]))) + (s.volume || 0) - (s.raised || 0);
    const peaks = result.map((x, i) => {
      let y = x, by = 1;
      for (let k = 0; k < 6; k++) { by *= Math.pow(10, (level - heard(y)) / 20); y = soft(x, by); }
      write(s.files[i], y, false);
      return top(x) * by;
    });
    const over = 20 * Math.log10(Math.max(...peaks) / 0.95);
    console.log('shaped', stem.padEnd(16), over > 0 ? 'its peaks are rounded off by ' + over.toFixed(1) + ' dB' : '', over > 3 ? 'TOO LOUD, raise it' : '');
  }
}

for (const file of fs.readdirSync(ROUNDS).filter(f => f.endsWith('.json')).sort()) apply(JSON.parse(fs.readFileSync(path.join(ROUNDS, file))));
