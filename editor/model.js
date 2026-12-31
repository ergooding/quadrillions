// The model of a unit or building, lit and colored as building.gdshader in the game does it, or nearly.
const ModelView = (() => {
  const VERTEX = `
attribute vec2 uv2; attribute vec2 texcoord_2; attribute vec4 color;
uniform float edge; varying vec3 vNormal2, vAt, vEye; varying vec2 vLight, vKind, vTile; varying vec4 vColor;
void main() {
  vColor = color; vLight = uv; vKind = uv2; vTile = texcoord_2; vAt = position;
  vec4 at = modelViewMatrix * vec4(position, 1.0); vNormal2 = normalize(normalMatrix * normal); vEye = -at.xyz;
  at.xyz += vNormal2 * edge * -at.z; gl_Position = projectionMatrix * at;
}`;
  const FRAGMENT = `
precision highp sampler2DArray;
uniform sampler2DArray skins, lights; uniform vec3 tint, sun; uniform float edge;
varying vec3 vNormal2, vAt, vEye; varying vec2 vLight, vKind, vTile; varying vec4 vColor;
void main() {
  if (edge > 0.0) { gl_FragColor = vec4(0.03, 0.015, 0.02, 1.0); return; }
  vec3 c = vColor.rgb * vColor.rgb * mix(vec3(1.0), tint, vKind.x); float own = 0.0; vec3 painted = vec3(0.0);
  float skin = floor(vColor.a * 255.0 + 0.5);
  if (skin < 250.0) { painted = texture(skins, vec3(vTile, skin)).rgb; own = texture(lights, vec3(vTile, skin)).r; c *= painted * 2.0; } else c *= 0.95;
  c = max(mix(vec3(dot(c, vec3(0.30, 0.55, 0.15))), c, 1.35), vec3(0.0)) * 1.15;
  if (skin == 254.0) { gl_FragColor = vec4(pow(vColor.rgb * vColor.rgb * 0.25, vec3(1.0 / 2.2)), 1.0); return; }
  vec3 n = normalize(vNormal2); if (!gl_FrontFacing) n = -n;
  float rough = vKind.y > 0.8 && vLight.x < 0.5 ? 0.12 : 1.0 - vLight.y;
  float facing = dot(n, sun), lit = step(0.12, facing) * 0.34 + step(0.42, facing) * 0.66;
  vec3 light = vec3(0.35, 0.38, 0.38) + lit * 0.95 * 1.25 + (1.0 - lit) * vec3(0.03, 0.05, 0.14);
  float glint = pow(max(dot(n, normalize(sun + normalize(vEye))), 0.0), mix(160.0, 14.0, rough));
  vec3 o = c * (1.0 - vLight.x) * light + c * vLight.x * 1.15 + painted * own * 0.7 + step(0.5, glint) * step(rough, 0.8) * step(0.01, lit) * 0.34;
  gl_FragColor = vec4(pow(min(o, vec3(1.0)), vec3(1.0 / 2.2)), 1.0);
}`;
  const NAMES = { idle: 'Stand', walk: 'Walk', attack: 'Attack', work: 'Work', guard: 'Shield wall', jab: 'Attack from the wall', train: 'Train', research: 'Research', run: 'Run', batch: 'Goods come in', done: 'Unit comes out', launch: 'Launch', away: 'Rocket away', land: 'Land', fire: 'Shoot' };
  let T, renderer, scene, camera, root, clock, mixer, actions = {}, skins, lights, box, canvas, entity, motions = {}, meshes = [], grafts = {}, on = new Set(), motion = 'idle', paused = false, time = 0, last = 0, isVisible = false, turn = .5, tilt = .42, far = 5, reach = 5, middle, job = 0, cache = new Map();
  const view = { onPins: null, NAMES };

  function image(name) { return new Promise((ok, no) => { const i = new Image(); i.onload = () => ok(i); i.onerror = no; i.src = name; }); }
  async function tiles(name) {
    const i = await image(name), c = document.createElement('canvas'); c.width = i.width; c.height = i.height;
    const g = c.getContext('2d', { willReadFrequently: true }); g.drawImage(i, 0, 0);
    const t = new T.DataArrayTexture(new Uint8Array(g.getImageData(0, 0, i.width, i.height).data.buffer), 128, 128, i.height / 128);
    t.format = T.RGBAFormat; t.wrapS = t.wrapT = T.RepeatWrapping; t.magFilter = T.NearestFilter; t.minFilter = T.NearestMipmapLinearFilter; t.generateMipmaps = true; t.needsUpdate = true; return t;
  }
  async function start(into) {
    T = window.THREE; if (!T) throw Error('three'); box = into; canvas = into.querySelector('canvas');
    renderer = new T.WebGLRenderer({ canvas, antialias: true, alpha: true }); renderer.setPixelRatio(Math.min(devicePixelRatio || 1, 2));
    renderer.outputEncoding = T.LinearEncoding; scene = new T.Scene(); camera = new T.PerspectiveCamera(30, 1, .05, 200); middle = new T.Vector3();
    [skins, lights] = await Promise.all([tiles('skins.png'), tiles('skins_light.png')]);
    const size = () => { const w = box.clientWidth, h = box.clientHeight; if (w && h) { renderer.setSize(w, h, false); camera.aspect = w / h; camera.updateProjectionMatrix(); } };
    view.watch = new ResizeObserver(size); view.watch.observe(box); size(); listen(); requestAnimationFrame(frame);
  }
  const material = (tint, edge) => new T.ShaderMaterial({ vertexShader: VERTEX, fragmentShader: FRAGMENT, side: edge ? T.BackSide : T.DoubleSide,
    uniforms: { skins: { value: skins }, lights: { value: lights }, tint: { value: tint }, edge: { value: edge }, sun: { value: new T.Vector3(.45, .68, .58).normalize() } } });

  let starting = null;
  view.show = async (into, e, told) => {
    const me = ++job; entity = e; clear();
    if (!e?.model) return [];
    await (starting ??= start(into).catch(x => { starting = null; throw x; })); if (me !== job) return [];
    let gltf = cache.get(e.model);
    if (!gltf) {
      const loader = new T.GLTFLoader(); loader.setMeshoptDecoder(window.MeshoptDecoder);
      gltf = await new Promise((ok, no) => loader.load(e.model + '.glb', ok, p => { if (me === job) told(p.loaded); }, no));
      cache.set(e.model, gltf); if (cache.size > 6) { const [old, g] = cache.entries().next().value; cache.delete(old); g.scene.traverse(o => o.geometry?.dispose()); }
      const plain = material(new T.Color(1, 1, 1), 0), dark = material(new T.Color(1, 1, 1), .0022);
      const all = []; gltf.scene.traverse(o => { if (o.isMesh) all.push(o); });
      for (const o of all) { o.material = plain; o.frustumCulled = false; const line = new T.Mesh(o.geometry, dark); line.frustumCulled = false; line.userData.line = true; o.add(line); }
      gltf.paint = [plain, dark];
    }
    if (me !== job) return [];
    const c = new T.Color('#' + e.color).convertSRGBToLinear(); for (const m of gltf.paint) m.uniforms.tint.value = c;
    root = gltf.scene; root.scale.setScalar(e.size || 1); scene.add(root);
    motions = {}; grafts = {}; meshes = []; on = new Set(); actions = {}; mixer = null;
    const poses = root.children.some(o => /^(idle|walk_00)$/.test(o.name));
    if (poses) for (const o of [...root.children].sort((a, b) => a.name < b.name ? -1 : 1)) {
      const g = /^graft([^_]+)_(.+)$/.exec(o.name); if (g) (grafts[g[1]] ??= {})[g[2]] = o; else (motions[o.name.split('_')[0]] ??= []).push(o);
    } else {
      mixer = new T.AnimationMixer(root); for (const a of gltf.animations) actions[a.name] = mixer.clipAction(a);
      const has = n => root.getObjectByName(n); if (has('arm')) for (const n of ['arm', 'diagonal', 'post']) if (has(n)) has(n).visible = false;
      for (const n of ['bridge', 'mast_2', 'mast_3', 'mast_4']) if (has(n)) has(n).visible = false;
    }
    motion = poses ? 'idle' : ''; time = 0; paused = false; levels(); pose(); fit();
    return poses ? ['idle', 'walk', 'attack', 'work', 'guard', 'jab'].filter(m => motions[m]) : ['', ...Object.keys(actions)];
  };
  function clear() { if (root) scene.remove(root); mixer?.stopAllAction(); root = null; motions = {}; grafts = {}; actions = {}; mixer = null; }
  function fit() {
    const b = new T.Box3(), one = new T.Box3(); root.updateMatrixWorld(true);
    root.traverse(o => { if (o.isMesh && !o.userData.line && shown(o)) { o.geometry.boundingBox ?? o.geometry.computeBoundingBox(); b.union(one.copy(o.geometry.boundingBox).applyMatrix4(o.matrixWorld)); } });
    if (b.isEmpty()) return; b.getCenter(middle); reach = b.getSize(new T.Vector3()).length() * 1.95; far = reach;
  }
  const shown = o => { for (; o; o = o.parent) if (!o.visible) return false; return true; };
  // Parts that an upgrade adds: of a unit a graft per pose, of a building <improvement>_<level>.
  view.level = (id, level) => { for (const x of [...on]) if (x.split('/')[0] === id) on.delete(x); if (level) on.add(id + '/' + level); levels(); if (root) { const share = far / reach; pose(); fit(); far = reach * share; } };
  function levels() {
    if (!root || !entity) return;
    for (const c of entity.changes || []) if (!c.graft) root.traverse(o => { const m = o.name?.startsWith(c.id + '_') && /^(\d+)/.exec(o.name.slice(c.id.length + 1)); if (m) { const most = [...on].find(x => x.startsWith(c.id + '/')); o.visible = most ? +most.split('/')[1] >= +m[1] : false; } });
    eye();
  }
  // An eye with guns in its pupil, as scripts/buildings/eye_look.gd sets it up: how far from the middle they stand, with three of them and with each one more, and how deep.
  const RINGS = [.082, .102, .124, .15], STANDS_IN = .108;
  function eye() {
    const find = n => root.getObjectByName(n); if (!find('pupil_3')) return;
    const more = +([...on].find(x => x.startsWith('speed/')) || '/0').split('/')[1], count = 3 + more;
    for (let n = 3; n < 7; n++) find('pupil_' + n).visible = find('iris_' + n).visible = n === count;
    ['gun_1', 'gun_2', 'gun_3', 'speed_1_gun', 'speed_2_gun', 'speed_3_gun'].forEach((n, i) => {
      const at = i / count * 2 * Math.PI; find(n).visible = i < count;
      find(n).position.set(Math.sin(at) * RINGS[more], Math.cos(at) * RINGS[more], find('pupil_3').position.z - STANDS_IN);
    });
  }
  view.play = m => { motion = m; time = 0; paused = false; if (mixer) { mixer.stopAllAction(); if (m) actions[m].reset().play(); } };
  view.pause = p => paused = p ?? !paused; view.isPaused = () => paused; view.motion = () => motion;
  const value = (part, key) => entity.parts.find(p => p.name === part)?.values[key];
  function pose() {
    if (!root || mixer) return; const list = motions[motion] || motions.idle;
    const long = motion === 'walk' ? (entity.stride || 1) / (value('Move', 'speed') || 1) : motion === 'attack' || motion === 'jab' ? (entity.interval || 1) : motion === 'work' ? 1.4 : 4.5;
    const now = list[Math.floor(time / long % 1 * list.length) % list.length]; view.pose = now.name;
    for (const l of Object.values(motions)) for (const o of l) o.visible = o === now;
    for (const g in grafts) for (const p in grafts[g]) grafts[g][p].visible = p === now.name && on.has('graft' + g + '/1');
  }
  function frame(at) {
    requestAnimationFrame(frame); const d = Math.min((at - last) / 1000, .1); last = at;
    if (!isVisible || !root) return; if (!paused) { time += d; mixer?.update(d); } pose();
    camera.position.set(Math.sin(turn) * Math.cos(tilt), Math.sin(tilt), Math.cos(turn) * Math.cos(tilt)).multiplyScalar(far).add(middle); camera.lookAt(middle);
    renderer.render(scene, camera); view.onPins?.(place);
  }
  view.visible = v => { isVisible = v; };
  // Where a spot of the model is on the picture, in pixels.
  const place = at => { const v = new T.Vector3(...at).applyMatrix4(root.matrixWorld).project(camera); return [(v.x + 1) / 2 * box.clientWidth, (1 - v.y) / 2 * box.clientHeight]; };
  view.look = p => { if (Number.isFinite(p?.turn)) { turn = p.turn; tilt = p.tilt; far = reach * p.near; } };
  view.zoom = by => { far = Math.min(Math.max(far * by, reach * .15), reach * 2.5); };
  view.spot = (x, y) => {
    if (!root) return null; const r = canvas.getBoundingClientRect(), ray = new T.Raycaster(); root.updateMatrixWorld(true);
    ray.setFromCamera(new T.Vector2((x - r.left) / r.width * 2 - 1, 1 - (y - r.top) / r.height * 2), camera);
    const list = []; root.traverse(o => { if (o.isMesh && !o.userData.line && shown(o)) list.push(o); });
    const hit = ray.intersectObjects(list, false)[0]; if (!hit) return null;
    let part = hit.object; while (part && !part.name) part = part.parent;
    const at = root.worldToLocal(hit.point.clone()); return { at: [at.x, at.y, at.z].map(v => +v.toFixed(3)), part: part?.name || '', motion, turn: +turn.toFixed(2), tilt: +tilt.toFixed(2), near: +(far / reach).toFixed(2) };
  };
  function listen() {
    const held = new Map(); let moved = 0, apart = 0;
    canvas.onpointerdown = e => { canvas.setPointerCapture(e.pointerId); held.set(e.pointerId, [e.clientX, e.clientY]); moved = 0; apart = 0; };
    canvas.onpointermove = e => {
      const was = held.get(e.pointerId); if (!was) return; const dx = e.clientX - was[0], dy = e.clientY - was[1]; held.set(e.pointerId, [e.clientX, e.clientY]); moved += Math.abs(dx) + Math.abs(dy);
      if (held.size > 1) { const [a, b] = [...held.values()], d = Math.hypot(a[0] - b[0], a[1] - b[1]); if (apart) view.zoom(apart / d); apart = d; return; }
      turn -= dx * .009; tilt = Math.min(Math.max(tilt + dy * .007, -.2), 1.5);
    };
    canvas.onpointerup = canvas.onpointercancel = e => { held.delete(e.pointerId); if (e.type === 'pointerup' && moved < 6) view.onClick?.(e.clientX, e.clientY); };
    canvas.addEventListener('wheel', e => { e.preventDefault(); view.zoom(Math.exp(e.deltaY * .0012)); }, { passive: false });
    canvas.onkeydown = e => { const k = { ArrowLeft: [-.15, 0], ArrowRight: [.15, 0], ArrowUp: [0, .12], ArrowDown: [0, -.12] }[e.key]; if (k) { e.preventDefault(); turn += k[0]; tilt = Math.min(Math.max(tilt + k[1], -.2), 1.5); } else if (e.key === '+') view.zoom(.85); else if (e.key === '-') view.zoom(1.18); };
  }
  return view;
})();
