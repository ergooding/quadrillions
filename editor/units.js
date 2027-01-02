// The tabs Units and Feedback: one unit, building or crowd with its model, numbers and sounds, and what
// Evan says about any of it.
{
const $ = id => document.getElementById('u-' + id), { el } = Editor;
const num = v => Number.isFinite(v) ? String(+v.toFixed(3)) : String(v);

// --- What Evan says. One document for each thing said, open until Claude has dealt with it. ---
const KINDS = ['unit', 'model', 'value', 'sound'];
const store = Editor.store('feedback', { isKnown: () => true, loaded: () => { if (Editor.tab === 'units') show(); }, clean: d => ({
  entity: String(d?.entity || ''), kind: KINDS.includes(d?.kind) ? d.kind : 'unit', key: String(d?.key || ''), label: String(d?.label || ''),
  was: d?.was ?? null, value: d?.value ?? null, text: String(d?.text || ''), pin: d?.pin && Array.isArray(d.pin.at) ? d.pin : null,
  state: d?.state === 'done' ? 'done' : 'open', reply: String(d?.reply || ''), at: +d?.at || 0, gone: !!d?.gone }) }), docs = store.docs;
const said = d => !d.gone && (d.text.trim() !== '' || d.value !== null || d.pin);
const about = (entity, kind, key) => Object.entries(docs).filter(([, d]) => d.entity === entity && d.kind === kind && (key === undefined || d.key === key) && !d.gone).sort((a, b) => a[1].at - b[1].at);
function write(entity, kind, key, label, fields) {
  let [id] = about(entity, kind, key).filter(([, d]) => d.state === 'open').pop() || [];
  if (!id) { id = [entity, kind, key.replace(/\W+/g, '-'), Date.now().toString(36)].join('--'); docs[id] = { entity, kind, key, label, was: null, value: null, text: '', pin: null, state: 'open', reply: '', at: 0, gone: false }; }
  Object.assign(docs[id], { gone: false }, fields); if (!said(docs[id])) docs[id].gone = true; store.keep(id); return id;
}
// What was dealt with, with Claude's answer, and a field for what is open.
function talk(entity, kind, key, label, placeholder) {
  const box = el('div', { className: 'talk' }), open = about(entity, kind, key).filter(([, d]) => d.state === 'open').pop()?.[1];
  for (const [, d] of about(entity, kind, key)) if (d.state === 'done' && said(d)) box.append(el('p', { className: 'dim', textContent: 'You: ' + (d.text || label + ' ' + d.value) }), el('p', { textContent: 'Claude: ' + (d.reply || 'Done.') }));
  const area = el('textarea', { value: open?.text || '', placeholder: placeholder || 'What should change?' }); area.setAttribute('aria-label', 'Comment on ' + label);
  area.oninput = () => write(entity, kind, key, label, { text: area.value }); box.append(area); if (open?.reply) box.append(el('p', { textContent: 'Claude: ' + open.reply })); return box;
}
function row(cells, entity, kind, key, label) {
  const r = el('div', { className: 'line' }, ...cells), b = el('button', { className: 'say' }); let box = null;
  const mark = () => { const list = about(entity, kind, key).filter(([, d]) => said(d)), open = list.some(([, d]) => d.state === 'open' && d.text.trim()); b.textContent = open ? 'Commented' : list.some(([, d]) => d.reply) ? 'Answered' : 'Comment'; b.classList.toggle('on', open); };
  b.setAttribute('aria-expanded', false); b.setAttribute('aria-label', 'Comment on ' + label);
  b.onclick = () => { if (box) { box.remove(); box = null; } else { box = talk(entity, kind, key, label); box.addEventListener('input', mark); r.append(box); box.querySelector('textarea').focus(); } b.setAttribute('aria-expanded', !!box); };
  mark(); r.append(b); r.mark = mark; return r;
}

// --- Numbers ---
const LABELS = { max_health: ['Health'], members: ['People in it'], reach: ['Range', 'cells'], full_reach: ['Full damage up to', 'cells'], far_share: ['Share of the damage at the end'], accuracy: ['Chance to hit'], far_accuracy: ['Chance to hit at the end'], strays: ['Lands off by up to', 'cells'], against_medium: ['Against medium armor', '×'], against_heavy: ['Against heavy armor', '×'], close_against_medium: ['Up close, against medium armor', '×'], close_against_heavy: ['Up close, against heavy armor', '×'], least_reach: ['Can’t hit closer than', 'cells'], damage: ['Damage'], interval: ['Time between', 's'],
  splash: ['Splash', 'cells'], splash_edge: ['Share at the edge of the splash'], splash_spent: ['Spent on each it hits'], speed: ['Speed', 'cells/s'], train_time: ['Time to train', 's'], build_time: ['Time to build', 's'], repair_time: ['Time to repair', 's'],
  radius: ['Radius', 'cells'], guard_range: ['Guards', 'cells'], height: ['Height', 'cells'], size: ['Size of the model', '×'], stride: ['Length of a stride', 'cells'], population: ['Supplies it needs'], loudness: ['Loudness', 'dB'], wind_up: ['Winds up for', 's'],
  types: ['Type of damage'], air_time: ['In the air for', 's'], is_retired: ['Not trained any more'], footprint: ['Footprint', 'cells'], per_minute: ['Costs a minute'], arc: ['Sweeps', '°'], holds: ['Holds up at once'], begins: ['Begins with', 'people'], full: ['All there with', 'people'], fades: ['Fades from', 'people'], gone: ['Gone with', 'people'], is_lobbed: ['Flies in an arc'], salvo: ['Shots at once'], cone: ['All of them within', '°'], loot: ['Leaves behind'] };
const DAMAGE = ['Generic', 'Piercing', 'Explosive', 'Slash', 'Pierce', 'Crush'], ARMOR = ['Light', 'Medium', 'Heavy', 'Building'], CATEGORY = ['Civic', 'Military', 'Defensive'];
const nice = t => { t = t.replace(/_/g, ' ').trim(); return t[0].toUpperCase() + t.slice(1); };
function lines(e, part) {   // [key, label, unit, value, hint] for each number of a part
  const out = [];
  for (const [name, v] of Object.entries(part.values)) {
    const bits = name.split(': '), last = bits.pop(), [label, unit = ''] = LABELS[last] || [nice(last)], front = bits.map(b => ({ at_close: 'Up close', push: 'Throws' }[b] || nice(b))).join(', '), full = front ? front + ': ' + label.toLowerCase() : label, hint = part.hints?.[name] || '';
    const add = (key, l, value, u = unit) => out.push({ key: (part.name || 'Basics') + '.' + key, label: l, unit: u, value, hint });
    if (last === 'against' && Array.isArray(v)) v.forEach((x, i) => add(name + '.' + DAMAGE[i], 'Against ' + DAMAGE[i].toLowerCase(), Math.round(x * 100), '% off'));
    else if (last === 'kind') add(name, 'Kind', ARMOR[v] ?? v); else if (last === 'category') add(name, 'Category', CATEGORY[v] ?? v);
    else if (Array.isArray(v)) { if (v.length) add(name, full, v.map(x => typeof x === 'number' ? num(x) : /^[a-z]/.test(x) ? nice(x) : x).join(', ')); }
    else if (v && typeof v === 'object') for (const k in v) add(name + '.' + k, full + ', ' + k, v[k]);
    else add(name, full, v === true ? 'Yes' : v === false ? 'No' : typeof v === 'string' && /_/.test(v) ? nice(v) : v);
  }
  return out;
}
function numberLine(e, l) {
  const name = el('span', { className: 'what' }, l.label), key = l.key; if (l.hint) name.append(el('small', { textContent: l.hint }));
  const mine = () => about(e.id, 'value', key).filter(([, d]) => d.state === 'open').pop()?.[1]?.value ?? null;
  let cell;
  if (typeof l.value === 'number') {
    const field = el('input', { type: 'number', step: 'any', value: mine() ?? num(l.value) }), was = el('span', { className: 'was' }), back = el('button', { textContent: '↺', title: 'Back to ' + num(l.value) });
    field.setAttribute('aria-label', l.label); back.setAttribute('aria-label', l.label + ' back to ' + num(l.value));
    const paint = () => { const m = mine(); cell.classList.toggle('on', m !== null); was.textContent = m !== null ? 'was ' + num(l.value) : l.unit; };
    field.onchange = () => { const v = field.value === '' || isNaN(+field.value) ? l.value : +field.value, same = num(v) === num(l.value); if (same && mine() === null) { field.value = num(l.value); return; } write(e.id, 'value', key, l.label, { value: same ? null : v, was: l.value }); field.value = num(v); paint(); };
    back.onclick = () => { field.value = num(l.value); field.onchange(); };
    cell = el('span', { className: 'number' }, field, was, back); paint();
  } else cell = el('span', { className: 'number plain', textContent: l.value + (l.unit ? ' ' + l.unit : '') });
  return row([name, cell], e.id, 'value', key, l.label);
}

// --- The list ---
const search = () => $('find').value.trim().toLowerCase();
function drawList() {
  const box = $('list'), at = box.parentNode.scrollTop, q = search(); box.textContent = ''; let group = '';
  const count = {}; for (const d of Object.values(docs)) if (said(d) && d.state === 'open') count[d.entity] = (count[d.entity] || 0) + 1;
  for (const e of Editor.entities) {
    if (q && !(e.name + ' ' + e.people + ' ' + e.group + ' ' + e.id).toLowerCase().includes(q)) continue;
    if (e.group !== group) box.append(el('h3', { textContent: group = e.group }));
    const b = el('button', { onclick: () => Editor.pick(e.id) }, e.name); if (count[e.id]) b.append(el('b', { textContent: count[e.id] })); if (e.people) b.append(el('small', { textContent: e.people }));
    b.setAttribute('aria-current', e === Editor.entity); box.append(b);
  }
  if (!box.children.length) box.append(el('p', { className: 'dim', textContent: 'Nothing has that name.' })); box.parentNode.scrollTop = at;
}
// --- One of them ---
let shown = null, isPinning = false;
function show() {
  const e = Editor.entity || (Editor.entity = Editor.entities[0]); document.getElementById('pick').value = e.id; const isNew = shown !== e.id; shown = e.id; drawList(); if (isNew) $('list').querySelector('[aria-current=true]')?.scrollIntoView({ block: 'nearest' });
  $('name').textContent = e.name; $('about').textContent = e.about; $('story').textContent = e.story; $('story').parentNode.hidden = !e.story; $('group').textContent = [e.group === 'Crowds' ? 'Crowd' : { 'Your units': 'Your unit', 'Your old units': 'Your unit, not trained any more', 'Your buildings': 'Your building', Locals: 'Local', 'Their buildings': 'Building' }[e.group], e.people].filter(Boolean).join(', ');
  const facts = [['Health', e.parts[0].values.max_health], ['Damage a second', e.per_second], ['Range', e.parts.find(p => p.name === 'Attack')?.values.reach], ['Speed', e.parts.find(p => p.name === 'Move')?.values.speed], ['Worth in Gun Towers', e.worth || undefined]].filter(f => f[1] !== undefined);
  $('facts').replaceChildren(...facts.map(([k, v]) => el('div', {}, el('b', { textContent: num(Math.round(v * 100) / 100) }), el('span', { textContent: k }))));
  $('note').replaceChildren(talk(e.id, 'unit', '', e.name, 'Anything about the ' + e.name + ' as a whole'));
  $('parts').replaceChildren(...e.parts.map(p => [p, lines(e, p)]).filter(([, l]) => l.length).map(([p, l]) => el('section', {}, el('h3', { textContent: p.name || 'Basics' }), ...(!p.name && e.follows ? [el('p', { className: 'dim', textContent: e.follows })] : []), ...l.map(x => numberLine(e, x)))));
  drawSounds(e); drawPins(e); if (isNew) { $('main').scrollTop = 0; showModel(e); }
}
function drawSounds(e) {
  const list = e.sounds.map(s => {
    const sound = Editor.sounds.find(x => x.id === s.id); if (!sound) return null;
    const others = Editor.entities.filter(o => o !== e && o.group === e.group && o.sounds.some(x => x.id === s.id && x.role === s.role)).length;
    const plays = el('span', { className: 'row' }, ...sound.parts.map(p => el('button', { textContent: { sounds: p.loop ? 'Play' : 'Single', many: 'Many', close: 'When selected', afar: 'From afar' }[p.key], onclick: () => Editor.tabs.sounds.play(s.id, p.key) })));
    const go = el('span', { className: 'row links' }, el('button', { textContent: 'Shape it', onclick: () => Editor.go('sounds', s.id) })); if (sound.stack) go.append(el('button', { textContent: 'Stack it', onclick: () => Editor.go('stack', sound.stack) }));
    return row([el('span', { className: 'what' }, s.role, el('small', { textContent: sound.name + (others ? ', shared with ' + others + (others > 1 ? ' others' : ' other') : '') })), plays, go], e.id, 'sound', s.role + '.' + s.id, s.role + ', ' + sound.name);
  }).filter(Boolean);
  const own = Editor.stacks.find(u => u.id === e.id && u.kind === 'unit'); if (own) list.push(el('p', { className: 'dim' }, 'There is a stack of its parts, not in the game yet. ', el('button', { textContent: 'Open its stack', onclick: () => Editor.go('stack', own.id) })));
  $('sounds').replaceChildren(...list);
}
// --- Its model ---
function showModel(e) {
  const say = t => $('wait').textContent = t; $('stage').hidden = $('views').hidden = !e.model; $('crowd').hidden = !e.crowd; $('pin').hidden = !e.model; pinning(false); $('motions').textContent = $('grafts').textContent = '';
  if (e.crowd) { $('crowd').replaceChildren(el('h3', { textContent: 'Who is in it' }), el('div', { className: 'row' }, ...e.crowd.map(id => Editor.entities.find(x => x.id === id)).filter(Boolean).map(x => el('button', { textContent: x.name, onclick: () => Editor.pick(x.id) })))); ModelView.show(null, null); return; }
  if (!e.model) return; say('Loading the model…');
  ModelView.show($('stage'), e, n => say('Loading the model, ' + (n / 1e6).toFixed(1) + ' MB…')).then(list => {
    if (shown !== e.id) return; say('');
    const press = () => { for (const b of $('motions').children) b.setAttribute('aria-pressed', b.dataset.m === ModelView.motion()); $('pause').textContent = ModelView.isPaused() ? 'Go on' : 'Pause'; }; showModel.press = press;
    $('motions').replaceChildren(...(list.length > 1 ? list : []).map(m => { const b = el('button', { textContent: ModelView.NAMES[m] || (m ? nice(m) : 'Still'), onclick: () => { ModelView.play(m); press(); } }); b.dataset.m = m; return b; })); $('pause').hidden = list.length < 2 && !list.includes('idle'); press();
    $('grafts').replaceChildren(...(e.changes || []).map(c => {
      const id = c.graft ? 'graft' + c.graft : c.id, levels = c.levels || 1, b = el('button', { textContent: c.name, title: c.about }); let on = 0; b.setAttribute('aria-pressed', false);
      b.onclick = () => { on = (on + 1) % (levels + 1); ModelView.level(id, on); b.setAttribute('aria-pressed', !!on); b.textContent = c.name + (levels > 1 && on ? ' ' + 'I'.repeat(on) : ''); }; return b; })); $('upgrades').hidden = !(e.changes || []).length;
  }).catch(() => { if (shown === e.id) say('The model didn’t load. Pick it again to retry.'); });
}
function pinning(on) { isPinning = on; $('pin').setAttribute('aria-pressed', on); $('pin').textContent = on ? 'Click a spot on the model' : 'Comment on a spot'; $('stage').classList.toggle('pinning', on); }
function drawPins(e) {
  const pins = about(e.id, 'model'); $('pins').replaceChildren(...pins.map(([id, d], i) => {
    const area = el('textarea', { value: d.text, placeholder: 'What about this spot?', readOnly: d.state === 'done' }); area.id = 'pin-' + id; area.setAttribute('aria-label', 'Comment on spot ' + (i + 1)); area.oninput = () => { d.text = area.value; store.keep(id); drawList(); };
    return el('div', { className: 'pinned' }, el('button', { textContent: i + 1, title: 'Look at it', onclick: () => { ModelView.play(d.pin.motion); ModelView.pause(true); ModelView.look(d.pin); showModel.press?.(); } }), el('div', {}, area, ...(d.reply ? [el('p', { textContent: 'Claude: ' + d.reply })] : [])), el('button', { textContent: 'Remove', onclick: () => { d.gone = true; store.keep(id); drawPins(e); } }));
  }));
  $('marks').replaceChildren(...pins.map(([id, d], i) => { const b = el('button', { textContent: i + 1, onclick: () => document.getElementById('pin-' + id)?.focus() }); b.at = d.pin.at; b.setAttribute('aria-label', 'Spot ' + (i + 1)); return b; }));
}
ModelView.onPins = place => { for (const b of $('marks').children) { const [x, y] = place(b.at); b.style.transform = `translate(${x}px,${y}px) translate(-50%,-50%)`; } };
ModelView.onClick = (x, y) => {
  if (!isPinning) return; const pin = ModelView.spot(x, y); if (!pin) return; const e = Editor.entity, key = 'spot-' + Date.now().toString(36);
  const id = write(e.id, 'model', key, 'Model' + (pin.motion ? ', ' + ModelView.NAMES[pin.motion].toLowerCase() : pin.part ? ', ' + pin.part.replace(/_/g, ' ') : ''), { pin }); pinning(false); ModelView.pause(true); showModel.press?.(); drawPins(e); document.getElementById('pin-' + id)?.focus();
};
$('pin').onclick = () => pinning(!isPinning); $('pause').onclick = () => { ModelView.pause(); showModel.press?.(); };
$('nearer').onclick = () => ModelView.zoom(.8); $('further').onclick = () => ModelView.zoom(1.25);
$('find').oninput = drawList; $('find').onkeydown = e => { if (e.key === 'Enter') $('list').querySelector('button')?.click(); };
const step = by => { const l = Editor.entities, i = l.indexOf(Editor.entity); Editor.pick(l[(i + by + l.length) % l.length].id); };
$('prev').onclick = () => step(-1); $('next').onclick = () => step(1);
Editor.tabs.units = { show: () => { show(); ModelView.visible(true); }, picked: show, leave: () => { ModelView.visible(false); Editor.tabs.sounds.quiet(); } };

// --- Feedback: all of it in one place ---
const F = id => document.getElementById('f-' + id), nameOf = id => Editor.entities.find(e => e.id === id)?.name || id;
function everything() {
  const all = Object.values(docs).filter(said), item = (what, text, to, reply) => ({ what, text, to, reply });
  const of = d => item(d.label + (d.value !== null ? ': ' + num(+d.was) + ' to ' + num(+d.value) : ''), d.text, () => { Editor.pick(d.entity); Editor.go('units'); }, d.reply), open = {}, done = [];
  for (const d of all.sort((a, b) => a.at - b.at)) if (d.state === 'open') (open[nameOf(d.entity)] ??= []).push(of(d)); else done.push({ ...of(d), what: nameOf(d.entity) + ', ' + of(d).what });
  return { open, done, sounds: Editor.tabs.sounds.changed().map(([id, name, text]) => item(name, text, () => Editor.go('sounds', id))), stacks: Editor.tabs.stack.changed().map(([id, name, text]) => item(name, text, () => Editor.go('stack', id))) };
}
function drawFeedback() {
  const { open, done, sounds, stacks } = everything(), group = (title, list) => list.length ? [el('section', {}, el('h3', { textContent: title }), ...list.map(i => el('div', { className: 'line' }, el('span', { className: 'what' }, i.what, ...(i.text ? [el('small', { textContent: i.text })] : []), ...(i.reply ? [el('small', { textContent: 'Claude: ' + i.reply })] : [])), el('button', { textContent: 'Open', onclick: i.to }))))] : [];
  const parts = [...Object.entries(open).flatMap(([n, l]) => group(n, l)), ...group('Shaped sounds', sounds), ...group('Stacks', stacks), ...group('Done by Claude', done)];
  F('list').replaceChildren(...(parts.length ? parts : [el('p', { textContent: 'Nothing yet. Pick a unit, change a number or press Comment beside anything, and it shows up here.' })]));
}
Editor.changed = () => { const { open, sounds, stacks } = everything(), n = Object.values(open).flat().length + sounds.length + stacks.length; document.getElementById('open').textContent = n ? ' ' + n : ''; if (Editor.tab === 'feedback') drawFeedback(); else if (Editor.tab === 'units') drawList(); };
F('copy').onclick = async () => {
  const text = JSON.stringify({ feedback: Object.values(docs).filter(d => said(d) && d.state === 'open'), shapes: Object.fromEntries(Editor.tabs.sounds.changed().map(([id]) => [id, Editor.tabs.sounds.doc(id)])), stacks: Editor.tabs.stack.changed().map(([id]) => Editor.tabs.stack.doc(id)) }, null, 1);
  try { await navigator.clipboard.writeText(text); F('copy').textContent = 'Copied'; } catch { F('text').hidden = false; F('text').value = text; F('text').select(); F('copy').textContent = 'Copy it from below'; } setTimeout(() => F('copy').textContent = 'Copy all of it as text', 2500);
};
Editor.tabs.feedback = { show: drawFeedback, picked: () => { if (Editor.entity) Editor.go('units'); } };
}
