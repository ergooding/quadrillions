// The tab Sounds: every sound of the game, with sliders that shape it.
{
const { GROUPS, UNSET, RATE, shape, top: peak } = Shaper;
const $ = id => document.getElementById('s-' + id);
const VOLUME = { key: 'volume', name: 'Volume', low: -24, high: 12, unset: 0, unit: 'dB', hint: 'How loud it is in the game, compared to now' };
const ALL = { volume: 0, ...UNSET };
const KNOBS = Object.fromEntries([VOLUME, ...Shaper.KNOBS].map(k => [k.key, k]));
let sounds = [], byId = {}, now = null, part = 0, which = 'mine', ear = 'clear', repeating = false;
let undo = [], redo = [], playing = null, timer = 0, made = null;
const { el } = Editor;

// --- What was changed ---
const blank = () => ({ linked: true, parts: {}, mark: '', note: '' });
const doc = id => docs[id] ??= blank();
const slot = () => doc(now.id).linked ? 'all' : now.parts[part].key;
const settings = (id, key) => { const d = doc(id); return d.parts[d.linked ? 'all' : key] || {}; };
const isChanged = id => Object.entries(doc(id).parts).some(([k, p]) => (doc(id).linked ? k === 'all' : k !== 'all') && Object.keys(p).length);
function clean(d) {
  const out = blank(); if (!d || typeof d !== 'object') return out;
  out.linked = d.linked !== false; out.mark = ['fine', 'later'].includes(d.mark) ? d.mark : ''; out.note = String(d.note || '');
  out.at = +d.at || 0;
  for (const p of ['all', 'sounds', 'many', 'close', 'afar']) for (const [k, v] of Object.entries(d.parts?.[p] || {})) {
    if (!(k in ALL)) continue;
    const good = k === 'other' ? String(v) : Math.min(Math.max(+v || 0, KNOBS[k].low), KNOBS[k].high);
    if (good !== ALL[k]) (out.parts[p] ??= {})[k] = good;
  }
  return out;
}

// --- Keeping it ---
const store = Editor.store('shapes', { clean, isKnown: id => !!byId[id], loaded: () => { drawList(); if (now) show(now.id); } }), docs = store.docs;
const keep = id => store.keep(id);

// --- Samples ---
const load = Editor.load;
async function make() {
  const s = now, p = s.parts[part], S = { ...settings(s.id, p.key) }, turn = make.turn = (make.turn || 0) + 1;
  try {
    const from = await load(p.stem), o = S.other && byId[S.other] ? byId[S.other].parts[0] : null, mix = o ? await load(o.stem) : null;
    if (turn !== make.turn) return;
    const mine = from.map((x, i) => shape(x, S, { name: p.stem, number: i + 1, isLoop: p.loop, hits: p.hits, other: mix && mix[i % mix.length], otherIsLoop: o?.loop }));
    made = { old: from, mine, volume: S.volume || 0, p };
    draw();
    if (playing?.loop) start();
  } catch { $('hint').textContent = 'This sound didn’t load. Check your connection and pick it again.'; }
}

// --- Listening ---
function stop() {
  clearTimeout(timer); timer = 0;
  if (playing) { const p = playing; playing = null; p.gain.gain.setTargetAtTime(0, Editor.audio().currentTime, .012); p.src.stop(Editor.audio().currentTime + .08); }
  buttons();
}
// As SoundVoices adds it: files that are shaped can be quieter than others.
const makeup = p => (p.key === 'close' && !now.blow || p.key === 'afar') ? 0 : now.makeup;
function start() {
  if (!made) return;
  const ctx = Editor.audio();
  const list = made[which], p = made.p, i = start.last = list.length > 1 ? (start.last + 1 + Math.floor(Math.random() * (list.length - 1)) || 0) % list.length : 0;
  const x = list[i], b = ctx.createBuffer(1, x.length, RATE); b.copyToChannel(x, 0);
  const src = ctx.createBufferSource(), gain = ctx.createGain(); src.buffer = b; src.loop = p.loop;
  if (!p.loop && repeating) src.playbackRate.value = 1 + (Math.random() * 2 - 1) * now.variety;
  gain.gain.value = Math.pow(10, ((which === 'mine' ? made.volume : 0) + makeup(p) - 8) / 20) * (p.loop ? 1.6 : 1);
  src.connect(gain).connect(Editor.ways[p.key === 'close' || p.key === 'afar' ? 'clear' : ear]);
  const old = playing;
  if (old) { old.gain.gain.setTargetAtTime(0, Editor.audio().currentTime, .012); old.src.stop(Editor.audio().currentTime + .08); }
  const at = old?.loop && p.loop ? ((Editor.audio().currentTime - old.at) % b.duration) : 0;
  src.start(0, at); const me = playing = { src, gain, loop: p.loop, at: Editor.audio().currentTime - at, i, length: b.duration };
  src.onended = () => { if (playing === me) { playing = null; buttons(); draw(); } };
  clearTimeout(timer); timer = 0;
  if (repeating && !p.loop) timer = setTimeout(start, 350 + b.duration * 350 + Math.random() * 500);
  buttons(); draw();
}
const toggle = () => (playing?.loop || timer) ? stop() : start();
function buttons() {
  $('play').textContent = playing?.loop || timer ? 'Stop' : 'Play';
  $('repeat').setAttribute('aria-pressed', repeating); $('repeat').hidden = !!now?.parts[part].loop;
  for (const [id, v] of [['which', which], ['ear', ear]]) for (const b of $(id).children) b.setAttribute('aria-pressed', b.dataset.v === v);
  for (const b of $('ear').children) b.disabled = ['close', 'afar'].includes(now?.parts[part].key) && b.dataset.v !== 'clear';
  $('undo').disabled = !undo.length; $('redo').disabled = !redo.length; $('reset').disabled = !now || !isChanged(now.id);
}

// --- The picture: the original behind, yours in front, on the same scale ---
function draw() {
  const c = $('wave'), w = c.clientWidth, h = c.clientHeight, d = devicePixelRatio || 1; if (!w || !made) return;
  if (c.width !== Math.round(w * d)) c.width = Math.round(w * d); if (c.height !== Math.round(h * d)) c.height = Math.round(h * d);
  const g = c.getContext('2d'), css = getComputedStyle(document.documentElement); g.setTransform(d, 0, 0, d, 0, 0); g.clearRect(0, 0, w, h);
  const i = playing ? playing.i : 0, a = made.old[i], b = made.mine[i], most = Math.max(a.length, b.length), up = Math.pow(10, made.volume / 20);
  const bars = (x, color, share) => { g.fillStyle = color; for (let p = 0; p < w; p += 3) {
    const from = Math.floor(p / w * most), to = Math.min(Math.floor((p + 3) / w * most), x.length); let m = 0;
    for (let k = from; k < to; k++) { const v = Math.abs(x[k]); if (v > m) m = v; }
    if (from < x.length) { const t = Math.max(1, Math.min(m * share, 1) * (h - 24)); g.fillRect(p, (h - t) / 2, 2, t); } } };
  bars(a, css.getPropertyValue('--old'), which === 'old' ? 1 : 1); bars(b, css.getPropertyValue(which === 'mine' ? '--ink' : '--line'), up);
  if (which === 'old') bars(a, css.getPropertyValue('--ink'), 1);
  g.fillStyle = css.getPropertyValue('--dim'); g.font = '13px Saira,sans-serif'; g.textAlign = 'right'; g.fillText((most / RATE).toFixed(2) + ' s', w - 8, h - 8);
  if (playing) { const t = (Editor.audio().currentTime - playing.at) * playing.src.playbackRate.value, x = (t % (most / RATE)) / (most / RATE) * w;
    g.fillStyle = css.getPropertyValue('--hot'); g.fillRect(x, 0, 2, h); cancelAnimationFrame(draw.f); draw.f = requestAnimationFrame(draw); }
}
new ResizeObserver(draw).observe($('wave'));

// --- Sliders ---
const toPos = (k, v) => k.log ? Math.log(v / k.low) / Math.log(k.high / k.low) * 1000 : (v - k.low) / (k.high - k.low) * 1000;
const fromPos = (k, p) => { const v = k.log ? k.low * Math.pow(k.high / k.low, p / 1000) : k.low + p / 1000 * (k.high - k.low);
  return k.unit === 'dB' || k.unit === 'st' ? Math.round(v * 2) / 2 : v >= 1000 ? Math.round(v / 10) * 10 : Math.round(v); };
const rows = {};
// What a layer is like only matters once there is some of it.
const NEEDS = { metalpitch: 'metal', roughrate: 'rough', roomsize: 'room', thumppitch: 'thump', thumplength: 'thump', thumpdrop: 'thump', clankpitch: 'clank', clanklength: 'clank',
  crumplebits: 'crumple', crumplepitch: 'crumple', crumplelength: 'crumple', burstcolor: 'burst', burstlength: 'burst', otherlevel: 'other', otherpitch: 'other' };
function change(key, value, isDone) {
  const d = doc(now.id), k = slot(), before = change.before ??= JSON.stringify(d.parts), p = d.parts[k] ??= {};
  if (value === ALL[key]) delete p[key]; else p[key] = value;
  if (which !== 'mine') { which = 'mine'; }
  fill(); clearTimeout(change.t); change.t = setTimeout(make, 40);
  if (!isDone) return;
  change.before = null;
  if (before !== JSON.stringify(d.parts)) { undo.push([now.id, before, d.linked]); redo = []; if (undo.length > 300) undo.shift(); if (d.mark === 'fine') d.mark = ''; keep(now.id); drawList(); }
  clearTimeout(change.t); make().then(() => { if (!playing?.loop && !timer) start(); }); buttons();
}
function buildDesk() {
  const add = (box, k) => {
    const row = el('div', { className: 'knob' }), label = el('label', { textContent: k.name, htmlFor: 'k-' + k.key }); row.append(label);
    const hint = () => $('hint').textContent = k.hint ? k.name + ': ' + k.hint + '.' : '';
    row.onpointerenter = hint; row.onfocusin = hint;
    if (k.unit === 'sound') {
      const pick = el('select', { id: 'k-' + k.key }, el('option', { value: '', textContent: 'None' }));
      for (const s of sounds) pick.append(el('option', { value: s.id, textContent: s.name + (s.who ? ' (' + s.who.split(',')[0] + ')' : '') }));
      pick.onchange = () => change(k.key, pick.value, true); row.append(pick); rows[k.key] = { row, pick, k };
    } else {
      const range = el('input', { type: 'range', min: 0, max: 1000, step: 1, id: 'k-' + k.key });
      const num = el('input', { type: 'number', id: 'n-' + k.key, step: k.unit === 'dB' || k.unit === 'st' ? .5 : 1 }); num.setAttribute('aria-label', k.name + ' as a number');
      const back = el('button', { textContent: '↺', title: 'Reset ' + k.name.toLowerCase() }); back.setAttribute('aria-label', 'Reset ' + k.name.toLowerCase());
      range.oninput = () => { let v = fromPos(k, +range.value); if (Math.abs(+range.value - toPos(k, k.unset)) < 8) v = k.unset; change(k.key, v, false); };
      range.onchange = () => change(k.key, settings(now.id, now.parts[part].key)[k.key] ?? k.unset, true);
      range.ondblclick = back.onclick = () => change(k.key, k.unset, true);
      num.onchange = () => { if (num.value === '' || isNaN(+num.value)) return fill(); change(k.key, Math.min(Math.max(+num.value, k.low), k.high), true); };
      num.onfocus = () => num.select();
      row.append(range, num, el('span', { textContent: k.unit }), back); rows[k.key] = { row, range, num, k };
    }
    box.append(row);
  };
  for (const g of GROUPS) {
    const box = el('section', {}, el('h3', { textContent: g.name })); box.dataset.once = g.once ? 1 : '';
    if (g.id === 'tone') add(box, VOLUME);
    for (const k of g.knobs) add(box, KNOBS[k[0]]);
    $('desk').append(box);
  }
}
function fill() {
  const S = { ...ALL, ...settings(now.id, now.parts[part].key) };
  for (const key in rows) {
    const { row, range, num, pick, k } = rows[key], v = S[key];
    row.classList.toggle('on', v !== ALL[key]); row.classList.toggle('off', !!NEEDS[key] && !S[NEEDS[key]]);
    if (pick) { if (pick !== document.activeElement || pick.value !== v) pick.value = v; continue; }
    const p = toPos(k, v), z = toPos(k, k.unset); if (document.activeElement !== range || Math.abs(+range.value - p) > 12) range.value = p;
    range.style.setProperty('--from', 'calc(' + Math.min(p, z) / 10 + '% / (1 - ' + Math.max(Math.abs(p - z) / 1000, 0) + '))'); range.style.setProperty('--long', Math.abs(p - z) / 10 + '%');
    if (Math.abs(p - z) >= 999) range.style.setProperty('--from', '0');
    if (document.activeElement !== num || +num.value !== v) num.value = v;
  }
}

// --- Getting around ---
const all = () => { const q = $('find').value.trim().toLowerCase(); return sounds.filter(s => !q || (s.name + ' ' + s.who + ' ' + s.group + ' ' + s.id).toLowerCase().includes(q)); };
// What the unit in the list at the top makes, first, and all sounds below it.
const own = () => (Editor.entity?.sounds || []).filter(o => byId[o.id]);
const shown = () => { const first = [...new Set(own().map(o => byId[o.id]))].filter(s => all().includes(s)); return [...first, ...all().filter(s => !first.includes(s))]; };
function drawList() {
  const box = $('list'), at = box.parentNode.scrollTop; box.textContent = ''; let group = '';
  const found = all(), roles = {}; for (const o of own()) roles[o.id] = roles[o.id] ? roles[o.id] + ', ' + o.role.toLowerCase() : o.role;
  const mine = found.filter(s => roles[s.id]);
  for (const [i, s] of [...mine, ...found].entries()) {
    const name = i < mine.length ? Editor.entity.name : s.group;
    if (name !== group) box.append(el('h3', { textContent: group = name, className: i < mine.length ? 'mine' : '' }));
    const d = doc(s.id), state = isChanged(s.id) ? ['Changed', ''] : d.mark === 'fine' ? ['Fine', 'fine'] : d.note ? ['Note', ''] : null;
    const b = el('button', { onclick: () => { show(s.id); start.soon = true; } }, s.name);
    if (d.mark === 'later') b.append(el('b', { textContent: 'Come back', className: 'later' })); else if (state) b.append(el('b', { textContent: state[0], className: state[1] }));
    const who = i < mine.length ? roles[s.id] : s.who; if (who) b.append(el('small', { textContent: who }));
    b.dataset.id = s.id; b.setAttribute('aria-current', s === now); box.append(b);
  }
  if (!found.length) box.append(el('p', { className: 'dim', textContent: 'Nothing has that name. Try a unit, such as “Mauler”.', style: 'padding:12px 8px' }));
  box.parentNode.scrollTop = at;
  const changed = sounds.filter(s => isChanged(s.id)).length, fine = sounds.filter(s => !isChanged(s.id) && doc(s.id).mark === 'fine').length;
  $('count').textContent = `${changed} changed, ${fine} fine, ${sounds.length - changed - fine} untouched`;
}
function show(id, keepPart) {
  const other = !now || now.id !== id; if (other) { stop(); part = 0; made = null; start.last = 0; }
  now = byId[id]; if (part >= now.parts.length) part = 0;
  const d = doc(id), p = now.parts[part];
  $('name').textContent = now.name; $('who').textContent = now.who || 'A signal for the player';
  $('partrow').hidden = now.parts.length < 2; $('partrow').style.display = now.parts.length < 2 ? 'none' : '';
  $('parts').replaceChildren(...now.parts.map((q, i) => { const b = el('button', { textContent: q.title, onclick: () => { part = i; made = null; stop(); show(id); make().then(start); } }); b.setAttribute('aria-pressed', i === part); return b; }));
  $('linked').checked = d.linked; if (document.activeElement !== $('note')) $('note').value = d.note;
  for (const m of ['fine', 'later']) $(m).setAttribute('aria-pressed', d.mark === m);
  for (const s of $('desk').children) s.style.display = s.dataset.once && p.loop ? 'none' : '';
  $('hint').textContent = p.loop ? 'This one goes on for as long as it is there, so it has no start and no layers.' : p.key === 'many' ? 'Heard in place of single ones when a lot of it happens at once.' : p.key === 'close' ? 'Heard without the drone, when a unit is selected.' : p.key === 'afar' ? 'Heard when a unit is selected, for what happens far away from it. The game takes everything high out of it.' : '';
  fill(); buttons(); for (const b of $('list').querySelectorAll('button')) b.setAttribute('aria-current', b.dataset.id === id);
  if (other) { $('list').querySelector('[aria-current=true]')?.scrollIntoView({ block: 'nearest' }); try { localStorage.setItem('unit-editor-sound', id); } catch {} }
  return make();
}
function go(by) { const l = shown().length ? shown() : sounds, i = l.indexOf(now); show(l[(i + by + l.length) % l.length].id).then(start); }
function travel(from, to) {
  const e = from.pop(); if (!e) return; const d = doc(e[0]);
  to.push([e[0], JSON.stringify(d.parts), d.linked]); d.parts = JSON.parse(e[1]); d.linked = e[2]; keep(e[0]); drawList(); show(e[0]).then(start);
}
$('list').addEventListener('click', e => { if (e.target.closest('button')) make().then(start); });
$('find').oninput = drawList;
$('find').onkeydown = e => { if (e.key === 'Enter' && shown()[0]) show(shown()[0].id).then(start); };
$('play').onclick = $('wave').onclick = toggle;
$('repeat').onclick = () => { repeating = !repeating; repeating ? start() : stop(); };
$('which').onclick = e => { if (e.target.dataset.v) { which = e.target.dataset.v; start(); } };
$('ear').onclick = e => { if (e.target.dataset.v) { ear = e.target.dataset.v; start(); } };
$('prev').onclick = () => go(-1); $('next').onclick = () => go(1);
$('undo').onclick = () => travel(undo, redo); $('redo').onclick = () => travel(redo, undo);
$('reset').onclick = () => { const d = doc(now.id); undo.push([now.id, JSON.stringify(d.parts), d.linked]); redo = []; d.parts = {}; keep(now.id); drawList(); show(now.id).then(start); };
$('linked').onchange = () => {
  const d = doc(now.id); undo.push([now.id, JSON.stringify(d.parts), d.linked]); redo = [];
  if ($('linked').checked) d.parts = { all: { ...d.parts[now.parts[part].key] } };
  else { const all = d.parts.all || {}; d.parts = Object.fromEntries(now.parts.map(p => [p.key, { ...all }])); }
  d.linked = $('linked').checked; keep(now.id); drawList(); show(now.id);
};
for (const m of ['fine', 'later']) $(m).onclick = () => { const d = doc(now.id); d.mark = d.mark === m ? '' : m; keep(now.id); drawList(); show(now.id); };
$('note').oninput = () => { doc(now.id).note = $('note').value; keep(now.id); clearTimeout(drawList.t); drawList.t = setTimeout(drawList, 400); };
addEventListener('keydown', e => {
  if (Editor.tab !== 'sounds') return;
  const typing = /^(TEXTAREA|SELECT)$/.test(e.target.tagName) || e.target.tagName === 'INPUT' && /number|search/.test(e.target.type);
  if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'z' && !typing) { e.preventDefault(); e.shiftKey ? travel(redo, undo) : travel(undo, redo); return; }
  if (typing || e.ctrlKey || e.metaKey || e.altKey || !now) return;
  if (e.key === ' ') { if (e.target.tagName === 'BUTTON') e.target.blur(); e.preventDefault(); if (!e.repeat) toggle(); }
  else if (e.key.toLowerCase() === 'o') { which = which === 'mine' ? 'old' : 'mine'; start(); }
  else if (e.key.toLowerCase() === 'n') go(1); else if (e.key.toLowerCase() === 'p') go(-1);
});
addEventListener('keyup', e => { if (e.key === ' ' && e.target.tagName === 'BUTTON') e.preventDefault(); });

Editor.tabs.sounds = {
  begin: recall => { sounds = Editor.sounds; for (const s of sounds) byId[s.id] = s; buildDesk(); show(byId[recall('sound')] ? recall('sound') : sounds[0].id); },
  show: id => { if (id) show(id).then(start); drawList(); $('list').querySelector('[aria-current=true]')?.scrollIntoView({ block: 'nearest' }); draw(); },
  picked: () => { $('find').value = ''; drawList(); $('list').parentNode.scrollTop = 0; const first = own()[0]; if (first) show(first.id).then(start); },
  leave: stop, quiet: stop,
  // For the other tabs: play a version of a sound, as Evan has it.
  play: (id, key) => { const was = ear; ear = 'near'; which = 'mine'; part = Math.max(byId[id].parts.findIndex(p => p.key === key), 0); const again = playing?.loop && now?.id === id; stop(); if (again) return; now = null; const keep = part; show(id); part = keep; show(id).then(start).finally(() => { ear = was; buttons(); }); },
  changed: () => sounds.filter(s => isChanged(s.id) || doc(s.id).note).map(s => [s.id, s.name, doc(s.id).note]), doc,
};
}
