// What all tabs of the unit editor share: keeping what Evan does, playing sounds, and getting around.
const Editor = (() => {
  const $ = id => document.getElementById(id);
  const el = (tag, props = {}, ...kids) => { const e = Object.assign(document.createElement(tag), props); e.append(...kids); return e; };
  const E = { el, tab: '', tabs: {}, entity: null };

  // --- Keeping it. The database is what Claude reads, and it stays when the page is updated. The copy in
  // the browser is for when it's away. ---
  const stores = {}; let db = null, isReady = false, isSaving = false, timer = 0;
  const say = text => $('saved').textContent = text;
  const plain = x => JSON.parse(JSON.stringify(x));
  E.store = (name, { clean, isKnown, loaded }) => {
    const s = stores[name] = { name, docs: {}, waiting: new Set(), clean, isKnown, loaded };
    s.keep = id => {
      s.docs[id].at = Date.now();
      try { localStorage.setItem('unit-editor-' + name, JSON.stringify(s.docs)); } catch {}
      s.waiting.add(id); clearTimeout(timer); timer = setTimeout(flush, 500); say(db ? 'Saving…' : 'Kept in this browser'); E.changed?.();
    };
    s.recall = () => { try { for (const [id, d] of Object.entries(JSON.parse(localStorage.getItem('unit-editor-' + name) || '{}'))) if (isKnown(id) && !E.isTaken(name, id, d)) s.docs[id] = clean(d, id); } catch {} };
    return s;
  };
  // What Claude has put into the game since: that is where it starts from now, so it isn't a change any more.
  E.taken = {};
  E.isTaken = (name, id, d) => (+d?.at || 0) <= (E.taken[name]?.[id] || 0);
  async function flush() {
    if (isSaving || !db || !isReady) return;
    isSaving = true; let isFine = true;
    for (const s of Object.values(stores)) while (isFine && s.waiting.size) {
      const id = s.waiting.values().next().value; s.waiting.delete(id);
      try { await db.doc(s.name + '/' + id).set(plain(s.docs[id])); }
      catch { s.waiting.add(id); isFine = false; }
    }
    isSaving = false;
    if (isFine) say('Saved'); else { say('Couldn’t save. Trying again…'); setTimeout(flush, 5000); }
  }
  E.connect = async () => {
    try { db = await window.claude?.use?.('db') ?? null; } catch { db = null; }
    if (!db) { say('Kept in this browser only. “Copy all of it as text” under Feedback sends it.'); return; }
    try {
      for (const s of Object.values(stores)) {
        const got = await db.collection(s.name).get(), there = {};
        for (const one of got.docs) {
          const d = one.data(); there[one.id] = +d.at || 0;
          if (s.isKnown(one.id) && !E.isTaken(s.name, one.id, d) && !((s.docs[one.id]?.at || 0) > there[one.id])) s.docs[one.id] = s.clean(d, one.id);
        }
        for (const id in s.docs) if (s.docs[id].at > (there[id] || 0)) s.waiting.add(id);
      }
      isReady = true; say('Saved'); flush(); for (const s of Object.values(stores)) s.loaded(); E.changed?.();
    } catch { say('Couldn’t load what was saved. Trying again…'); setTimeout(E.connect, 5000); }
  };

  // --- Sounds of the game ---
  E.sounds = []; E.partOf = {};
  const wavs = {}, samples = {};
  const wav = name => wavs[name] ??= fetch(name).then(r => { if (!r.ok) throw Error(r.status); return r.arrayBuffer(); }).then(b => {
    const v = new DataView(b); let at = 12;
    while (v.getUint32(at) !== 0x64617461) at += 8 + v.getUint32(at + 4, true);
    return new Int16Array(b.slice(at + 8, at + 8 + v.getUint32(at + 4, true)));
  }).catch(e => { delete wavs[name]; throw e; });
  E.load = stem => {
    const p = E.partOf[stem]; if (!p) return Promise.reject(Error(stem));
    return samples[stem] ??= wav(p.wav).then(all => {
      const out = []; let from = p.from;
      for (const n of p.lengths) { out.push(Float32Array.from(all.subarray(from, from + n), x => x / 32768)); from += n; }
      return out;
    }).catch(e => { delete samples[stem]; throw e; });
  };
  let ctx = null; E.ways = null;
  E.audio = () => {
    if (!ctx) {
      ctx = new AudioContext();
      const out = ctx.createDynamicsCompressor(); out.threshold.value = -3; out.ratio.value = 20; out.attack.value = .001; out.connect(ctx.destination);
      E.ways = { clear: out };
      // As SoundMixer in the game does it: a narrow band, a little overdrive, and a compressor.
      for (const [id, low, high, drive] of [['near', 130, 10000, .1], ['far', 320, 1900, .26]]) {
        const a = ctx.createBiquadFilter(), shaper = ctx.createWaveShaper(), curve = new Float32Array(2049), g = Math.pow(10, drive * 1.5), b = ctx.createBiquadFilter(), c = ctx.createBiquadFilter(), press = ctx.createDynamicsCompressor();
        a.type = 'highpass'; a.frequency.value = low; a.Q.value = 0; b.frequency.value = c.frequency.value = high; b.Q.value = c.Q.value = 0;
        for (let i = 0; i < 2049; i++) curve[i] = Math.atan((i / 1024 - 1) * g) / Math.atan(g); shaper.curve = curve;
        press.threshold.value = -16; press.ratio.value = 4; press.attack.value = .004; press.release.value = .22;
        a.connect(shaper).connect(b).connect(c).connect(press).connect(out); E.ways[id] = a;
      }
    }
    if (ctx.state === 'suspended') ctx.resume();
    return ctx;
  };

  // --- Getting around ---
  // Each tab has show(entity, id) for when it comes up or another entity is picked, and leave().
  E.go = (tab, id) => {
    if (E.tab !== tab) {
      E.tabs[E.tab]?.leave?.(); E.tab = tab;
      for (const b of $('tabs').children) b.setAttribute('aria-selected', b.dataset.tab === tab);
      for (const s of document.querySelectorAll('body>section')) s.hidden = s.id !== tab;
      try { localStorage.setItem('unit-editor-tab', tab); } catch {}
    }
    E.tabs[tab]?.show?.(id);
  };
  E.pick = id => {
    E.entity = E.entities.find(e => e.id === id) || null; $('pick').value = E.entity ? id : '';
    try { localStorage.setItem('unit-editor-entity', E.entity ? id : ''); } catch {}
    E.tabs[E.tab]?.picked?.();
  };
  E.begin = async kept => {
    let game, catalog, stacks;
    try { [game, catalog, stacks] = await Promise.all(['entities.json', 'catalog.json', 'stacks.json'].map(f => fetch(f).then(r => { if (!r.ok) throw Error(f); return r.json(); }))); }
    catch { say('The game’s data didn’t load. Reload the page.'); return; }
    E.entities = game.entities; E.taken = game.taken; E.made = game.made; E.sounds = catalog.sounds; E.stacks = stacks;
    for (const s of E.sounds) for (const p of s.parts) E.partOf[p.stem] = p;
    let group = null;
    for (const e of E.entities) {
      if (group?.label !== e.group) $('pick').append(group = el('optgroup', { label: e.group }));
      group.append(el('option', { value: e.id, textContent: e.name + (e.group === 'Locals' || e.group === 'Their buildings' ? ', ' + e.people : '') }));
    }
    for (const s of Object.values(stores)) s.recall();
    const recall = key => { try { return localStorage.getItem('unit-editor-' + key); } catch { return null; } };
    const hash = location.hash.slice(1), named = E.entities.some(e => e.id === hash), tab = named ? 'units' : E.tabs[hash] ? hash : kept?.tab || recall('tab') || 'units';
    E.entity = E.entities.find(e => e.id === (named ? hash : kept?.entity ?? recall('entity'))) || null; $('pick').value = E.entity?.id || '';
    for (const t of Object.values(E.tabs)) t.begin?.(recall);
    $('tabs').onclick = e => { const t = e.target.closest('button')?.dataset.tab; if (t) E.go(t); };
    $('tabs').onkeydown = e => { const by = { ArrowRight: 1, ArrowLeft: -1 }[e.key]; if (by) { const all = [...$('tabs').children], b = all[(all.indexOf(e.target) + by + all.length) % all.length]; b.focus(); b.click(); } };
    $('pick').onchange = () => E.pick($('pick').value);
    E.go(E.tabs[tab] ? tab : 'units'); E.changed?.(); E.connect();
  };
  return E;
})();
