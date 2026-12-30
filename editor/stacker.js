// The tab Stacker: units, guns and marches, built from the several things that happen in them.
{
const { RATE, SETS, build } = Stack, $ = id => document.getElementById('t-' + id), { el } = Editor;
const COLORS = { metal: '#b9c7d2', wood: '#d3944f', cloth: '#ef6a5c', clay: '#e6a794', bone: '#f0e4c0', servo: '#6fe3d2', piston: '#93b9ff', gears: '#e6c548', hose: '#a5dd62', maw: '#ff86a8',
  lock: '#b9c7d2', crack: '#fff3b0', blast: '#ff9d57', boom: '#ef6a5c', barrel: '#93b9ff', recoil: '#6fe3d2', casing: '#e6c548', throat: '#e6a794', echo: '#c3a5e8',
  order: '#f3e7d6', feet: '#ef6a5c', ground: '#d3944f', gear: '#b9c7d2', shafts: '#e6c548', breath: '#ff86a8', hooves: '#a5dd62', engine: '#93b9ff', drum: '#ff9d57' };
let PARTS = SETS.unit.parts, ORDER = Object.keys(PARTS), ACTIONS = SETS.unit.actions;
function use(kind) { PARTS = SETS[kind].parts; const kinds = Object.values(PARTS).map(p => p.kind); ORDER = Object.keys(PARTS).sort((a, b) => kinds.indexOf(PARTS[a].kind) - kinds.indexOf(PARTS[b].kind)); ACTIONS = SETS[kind].actions; }
const copy = x => JSON.parse(JSON.stringify(x)), num = (v, a, b, or) => Number.isFinite(+v) ? Math.min(Math.max(+v, a), b) : or;
let examples = {}, now = null, act = 'step', many = 1, ear = 'clear', which = 'mine', only = null, undo = [], redo = [], loop = 0, live = [], shown = null;

function clean(d, id) {
  const kind = Object.hasOwn(SETS, String(d?.kind)) ? d.kind : 'unit', S = SETS[kind], parts = {}; for (const p in S.parts) { const q = d?.parts?.[p]; parts[p] = { amount: Math.round(num(typeof q === 'number' ? q : q?.amount, 0, 100, 0)), pitch: Math.round(num(q?.pitch, -12, 12, 0)) }; }
  return { id, kind, name: String(d?.name || 'Unnamed').slice(0, 60), who: String(d?.who || '').slice(0, 90), size: num(d?.size, S.low, S.high, 1), parts, note: String(d?.note || ''), at: +d?.at || 0, gone: !!d?.gone };
}
const store = Editor.store('stacks', { clean, isKnown: () => true, loaded: () => { drawList(); if (now) show(units[now.id].gone ? Object.keys(examples)[0] : now.id); } }), units = store.docs;
const keep = (id = now.id) => store.keep(id);
// --- Listening ---
let ctx = null; const audio = () => { ctx = Editor.audio(); };
const made = new Map();   // the sounds of the unit as it is, a few of each so that no two are alike
function sound(a, i) {
  const key = a + i + only; let m = made.get(key);
  if (!m) { m = build(now, a, i, only); made.set(key, m); } return m;
}
async function gameSound(stem, i) { const all = await Editor.load(stem); return buffer(all[i % all.length]); }   // today's
function buffer(x) { const b = ctx.createBuffer(1, x.length, RATE); b.copyToChannel(x, 0); return b; }
function out(b, at, gain, side) {
  const s = ctx.createBufferSource(), g = ctx.createGain(), p = ctx.createStereoPanner(); s.buffer = b; s.playbackRate.value = 1 + (Math.random() - .5) * .12; g.gain.value = gain; p.pan.value = side;
  s.connect(g).connect(p).connect(Editor.ways[ear]); s.start(ctx.currentTime + at); live.push([s, g]); s.onended = () => live = live.filter(l => l[0] !== s);
}
let turn = 0;
async function play(a, at = 0) {
  audio(); act = a; turn++;
  const stem = now.id in examples ? examples[now.id].game?.[a] : null;
  if (which === 'game' && !stem) { $('hint').textContent = now.id in examples && examples[now.id].game ? 'The game has no sound for this one.' : 'This one isn’t in the game.'; draw(); return; }
  const spread = a === 'step' ? .5 : 1.3, amounts = now.kind === 'march' ? 1 : many;
  $('hint').textContent = which === 'game' ? '' : ACTIONS[a].name + (only ? ', only ' + PARTS[only].name.toLowerCase() : '') + (amounts > 1 ? ', ' + amounts + ' of them' : '');
  for (let n = 0; n < amounts; n++) {
    const i = (turn + n) % 4, when = at + (n ? Math.random() * spread : .01), gain = (n ? .35 + .5 * Math.random() : 1) * (amounts > 5 ? .6 : 1), side = n ? Math.random() * 1.4 - .7 : 0;
    if (which === 'game') { const mine = turn; try { const b = await gameSound(stem, i); if (mine > turn - 6) out(b, when, gain * ({ step: .35, hit: .5, march: 1, charge: 1 }[a] || .8), side); } catch { $('hint').textContent = 'That sound didn’t load. Try again.'; } }
    else out(buffer(sound(a, i).all), when, gain, side);
  }
  draw();
}
function stop() { clearTimeout(loop); loop = 0; for (const [s, g] of live) { g.gain.setTargetAtTime(0, ctx.currentTime, .015); try { s.stop(ctx.currentTime + .1); } catch {} } live = []; press(); }
const pace = () => 520 * Math.pow(now.size, .38);
function walk() { play('step'); loop = setTimeout(walk, pace() * (.97 + Math.random() * .06)); press(); }
function scene() {
  const p = pace(), list = [['step', p], ['step', p], ['step', p], ['step', p * 1.3], ['strike', p * 2.6], ['strike', p * 3], ['hit', p * .8], ['hit', p * .6], ['hit', p * 1.6], ['death', 0]]; let i = 0;
  const next = () => { play(list[i][0]); const wait = list[i][1]; i++; loop = i < list.length ? setTimeout(next, wait) : 0; if (!loop) scene.on = false; press(); };
  scene.on = true; next();
}
function press() {
  $('walk').setAttribute('aria-pressed', !!loop && !scene.on); $('walk').textContent = loop && !scene.on ? 'Stop' : 'Walk'; $('scene').setAttribute('aria-pressed', !!scene.on && !!loop); $('scene').textContent = scene.on && loop ? 'Stop' : 'All of it';
  for (const [id, v] of [['many', String(many)], ['ear', ear], ['which', which]]) for (const b of $(id).children) b.setAttribute('aria-pressed', b.dataset.v === v);
  $('undo').disabled = !undo.length; $('redo').disabled = !redo.length;
  $('walk').hidden = $('scene').hidden = now.kind !== 'unit'; $('many').hidden = now.kind === 'march';
  const ex = examples[now.id]; $('reset').hidden = !ex; $('remove').hidden = !!ex; $('reset').disabled = !!ex && same(now, ex);
}
const same = (a, b) => a.size === b.size && Object.keys(a.parts).every(p => a.parts[p].amount === b.parts[p].amount && a.parts[p].pitch === b.parts[p].pitch);
// --- One lane for each part, all on the same clock ---
let rows = {};
function draw() {
  if (!now) return; const all = build === null ? null : (made.get('lanes' + act) ?? (made.set('lanes' + act, build(now, act, 1)), made.get('lanes' + act)));
  for (const p of ORDER) {
    const c = rows[p].canvas, w = c.clientWidth, h = c.clientHeight, d = devicePixelRatio || 1; if (!w) continue;
    c.width = Math.round(w * d); c.height = Math.round(h * d); const g = c.getContext('2d'), x = all.lanes[p]; g.scale(d, d); if (!x) continue;
    g.fillStyle = COLORS[p]; g.globalAlpha = only && only !== p ? .25 : 1;
    for (let q = 0; q < w; q += 3) { let m = 0; const to = Math.min(Math.floor((q + 3) / w * x.length), x.length); for (let i = Math.floor(q / w * x.length); i < to; i++) { const v = Math.abs(x[i]); if (v > m) m = v; } const t = Math.min(Math.max(1, Math.pow(m, .6) * h), h - 2); g.fillRect(q, (h - t) / 2, 2, t); }
  }
}
function edit(fn, done, again) {
  edit.before ??= copy(now); fn(now); made.clear(); fill(); clearTimeout(edit.t); edit.t = setTimeout(draw, 60);
  if (!done) return;
  if (!same(edit.before, now)) { undo.push(edit.before); redo = []; if (undo.length > 200) undo.shift(); keep(); }
  edit.before = null; if (again !== false && !loop) { live.length && stop(); play(act); } press();
}
function travel(from, to) { const was = from.pop(); if (!was) return; const u = units[was.id]; to.push(copy(u)); u.size = was.size; u.parts = was.parts; made.clear(); keep(was.id); show(was.id); play(act); }
function buildRows() {
  let kind = '', first = true; $('parts').textContent = ''; rows = {};
  $('one').replaceChildren(...Object.keys(ACTIONS).map(a => { const b = el('button', { textContent: ACTIONS[a].name }); b.dataset.a = a; return b; }));
  for (const p of ORDER) {
    const P = PARTS[p];
    if (P.kind !== kind) { kind = P.kind; $('parts').append(el('h3', { textContent: { material: 'What it is made of', 'moving part': 'What moves in it' }[kind] || kind[0].toUpperCase() + kind.slice(1) })); if (first) $('parts').append(el('div', { className: 'part heads' }, ...['Part', 'How much', '', 'Deeper or higher', 'When it is heard', ''].map(t => el('span', { textContent: t })))); first = false; }
    const r = el('div', { className: 'part' }); r.style.setProperty('--c', COLORS[p]);
    const range = el('input', { type: 'range', min: 0, max: 100, id: 'a-' + p }), n = el('input', { type: 'number', min: 0, max: 100, id: 'tn-' + p }), pitch = el('input', { type: 'range', min: -12, max: 12, id: 'p-' + p, className: 'pitch', title: 'Deeper or higher. Double-click to reset.' }), canvas = el('canvas'), solo = el('button', { textContent: 'Only', className: 'only', title: 'Hear only this part' });
    n.setAttribute('aria-label', P.name + ' as a number'); pitch.setAttribute('aria-label', P.name + ', deeper or higher'); solo.setAttribute('aria-label', 'Hear only ' + P.name);
    range.oninput = () => edit(u => u.parts[p].amount = +range.value); range.onchange = () => edit(u => u.parts[p].amount = +range.value, true);
    n.onchange = () => edit(u => u.parts[p].amount = Math.round(num(n.value || NaN, 0, 100, u.parts[p].amount)), true);
    pitch.oninput = () => edit(u => u.parts[p].pitch = +pitch.value); pitch.onchange = () => edit(u => u.parts[p].pitch = +pitch.value, true); pitch.ondblclick = () => edit(u => u.parts[p].pitch = 0, true);
    solo.onclick = () => { only = only === p ? null : p; made.clear(); fill(); which = 'mine'; press(); if (!loop) play(act); };
    if (P.silent) pitch.style.visibility = canvas.style.visibility = solo.style.visibility = 'hidden';
    r.append(el('label', { htmlFor: 'a-' + p }, el('b', { textContent: P.name }), el('small', { textContent: P.about })), range, n, pitch, canvas, solo); $('parts').append(r); rows[p] = { r, range, n, pitch, canvas, solo };
  }
}
function fill() {
  for (const p of ORDER) { const R = rows[p], v = now.parts[p]; R.range.value = v.amount; R.range.style.setProperty('--v', v.amount + '%'); if (document.activeElement !== R.n || +R.n.value !== v.amount) R.n.value = v.amount; R.pitch.value = v.pitch; R.r.classList.toggle('off', !v.amount); R.solo.disabled = !v.amount && only !== p; R.solo.setAttribute('aria-pressed', only === p); }
  const S = SETS[now.kind], z = now.size, pos = Math.log(z / S.low) / Math.log(S.high / S.low) * 1000; $('size').value = pos; $('size').style.setProperty('--v', pos / 10 + '%'); $('sizename').textContent = S.size;
  $('sizetext').textContent = now.kind === 'march' ? Math.round(z) + ' people, each with a pace of their own.' : z.toFixed(1) + (now.kind === 'gun' ? (z < 1 ? ', for one pair of hands' : z < 2.5 ? ', on a tower' : ', artillery') : z < .9 ? ', smaller than a person' : z < 1.7 ? ', about a person or a brute' : z < 3 ? ', a giant' : ', as large as a building') + '. Larger is deeper, slower and louder.';
}
function drawList() {
  const box = $('list'); box.textContent = '';
  for (const [kind, title] of [['unit', 'Units'], ['gun', 'Guns'], ['march', 'Marches']]) for (const u of (box.append(el('h3', { textContent: title })), Object.values(units))) if (!u.gone && u.kind === kind) { const b = el('button', { onclick: () => { stop(); show(u.id); play(act); } }, u.name, el('small', { textContent: u.who })); b.setAttribute('aria-current', u === now); box.append(b); }
}
function show(id) {
  const kind = now?.kind; if (now?.id !== id) only = null; now = units[id]; if (now.kind !== kind) { use(now.kind); buildRows(); act = Object.keys(ACTIONS)[0]; } made.clear(); $('name').value = now.name; $('name').readOnly = id in examples; $('who').textContent = now.who; if (document.activeElement !== $('note')) $('note').value = now.note;
  fill(); press(); drawList(); draw(); try { localStorage.setItem('unit-editor-stack', id); } catch {}
}
$('acts').onclick = e => { const a = e.target.dataset?.a; if (a) { stop(); play(a); } };
$('walk').onclick = () => { const on = loop && !scene.on; if (loop) stop(); scene.on = false; if (!on) walk(); }; $('scene').onclick = () => { const on = loop && scene.on; if (loop) stop(); scene.on = false; if (!on) scene(); press(); };
$('many').onclick = e => { if (e.target.dataset.v) { many = +e.target.dataset.v; press(); if (!loop) play(act); } };
$('ear').onclick = e => { if (e.target.dataset.v) { ear = e.target.dataset.v; press(); if (!loop) play(act); } };
$('which').onclick = e => { if (e.target.dataset.v) { which = e.target.dataset.v; press(); if (!loop) play(act); } };
const toSize = v => { const S = SETS[now.kind], z = S.low * Math.pow(S.high / S.low, v / 1000); return now.kind === 'march' ? Math.round(z) : Math.round(z * 10) / 10; };
$('size').oninput = () => edit(u => u.size = toSize(+$('size').value)); $('size').onchange = () => edit(u => u.size = toSize(+$('size').value), true);
$('undo').onclick = () => travel(undo, redo); $('redo').onclick = () => travel(redo, undo);
$('reset').onclick = () => edit(u => { u.size = examples[u.id].size; u.parts = copy(examples[u.id].parts); }, true);
$('new').onclick = () => { stop(); const id = 'own-' + Date.now().toString(36); units[id] = clean({ ...copy(now), name: now.name + ' 2', who: 'Made by you', note: '' }, id); show(id); keep(); $('name').focus(); $('name').select(); };
$('remove').onclick = () => { if ($('remove').textContent === 'Remove') { $('remove').textContent = 'Really remove?'; setTimeout(() => $('remove').textContent = 'Remove', 3000); return; } $('remove').textContent = 'Remove'; now.gone = true; keep(); undo = undo.filter(u => u.id !== now.id); redo = redo.filter(u => u.id !== now.id); show(Object.keys(examples)[0]); };
$('name').oninput = () => { now.name = $('name').value || 'Unnamed'; keep(); drawList(); }; $('note').oninput = () => { now.note = $('note').value; keep(); };
addEventListener('keydown', e => { if (Editor.tab !== 'stack') return; const typing = e.target.tagName === 'TEXTAREA' || e.target.tagName === 'INPUT' && e.target.type !== 'range';
  if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'z' && !typing) { e.preventDefault(); e.shiftKey ? travel(redo, undo) : travel(undo, redo); } else if (e.key === ' ' && !typing && !e.ctrlKey) { if (e.target.tagName === 'BUTTON') e.target.blur(); e.preventDefault(); if (!e.repeat) loop ? stop() : play(act); } });
addEventListener('keyup', e => { if (e.key === ' ' && e.target.tagName === 'BUTTON') e.preventDefault(); });
const watch = new ResizeObserver(draw); watch.observe($('parts'));

const isChanged = u => { const e = examples[u.id]; return !u.gone && (!e || !same(u, e) || !!u.note); };
Editor.tabs.stack = {
  begin: recall => { for (const u of Editor.stacks) { examples[u.id] = { ...clean(u, u.id), game: u.game }; units[u.id] ??= clean(u, u.id); } const at = recall('stack'); show(units[at] && !units[at].gone ? at : 'gun-tower'); },
  show: id => { if (id && units[id]) { stop(); show(id); play(Object.keys(ACTIONS)[0]); } else draw(); $('list').querySelector('[aria-current=true]')?.scrollIntoView({ block: 'nearest' }); },
  picked: () => { const e = Editor.entity; if (!e) return; const id = examples[e.id] ? e.id : e.sounds.map(s => Editor.sounds.find(x => x.id === s.id)?.stack).find(Boolean); if (id) { stop(); show(id); play(act); } else $('hint').textContent = 'Nothing is stacked for the ' + e.name + ' yet. Pick one that is close, and press “New one from this”.'; },
  leave: stop, changed: () => Object.values(units).filter(isChanged).map(u => [u.id, u.name, u.note]), doc: id => units[id],
};
}
