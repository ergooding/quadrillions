// Shapes the sounds of the game as art/shaper/shapes.json says, with the same code as the page.
//
//     node art/shaper/apply.js            all that are in it
//     node art/shaper/apply.js claw maul  only these sets
//
// It reads the sounds as art/sounds.py made them, so it runs once after that. art/sounds.py calls it.
const fs = require('fs'), path = require('path');
const { shape } = require('./shape.js');
const FOLDER = path.join(__dirname, '..', '..', 'resources', 'sounds');
const FILE = path.join(__dirname, 'shapes.json');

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

// shapes.json: set -> { files, loop, hits, settings, other: { files, loop } }
const shapes = fs.existsSync(FILE) ? JSON.parse(fs.readFileSync(FILE)) : {};
const wanted = process.argv.slice(2);
const jobs = Object.entries(shapes).filter(([stem]) => !wanted.length || wanted.includes(stem));
// Everything is read before anything is written, because one can be mixed into another.
const ready = jobs.map(([stem, s]) => [stem, s, s.files.map(read), s.other ? s.other.files.map(read) : null]);
for (const [stem, s, from, mix] of ready) {
  s.files.forEach((file, i) => write(file, shape(from[i], s.settings, {
    name: stem, number: i + 1, isLoop: s.loop, hits: s.hits, other: mix && mix[i % mix.length], otherIsLoop: s.other && s.other.loop }), s.loop));
  console.log('shaped', stem);
}
