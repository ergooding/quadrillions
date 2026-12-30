// Makes the game's models small enough for a web page, a third of their size:
//   node editor/pack_models.mjs <out folder> <name>...
// Nothing that one sees is left out. build.py runs it for models that changed.
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
import { NodeIO, Logger } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { meshopt } from '@gltf-transform/functions';
import { MeshoptEncoder, MeshoptDecoder } from 'meshoptimizer';

const MODELS = path.join(path.dirname(fileURLToPath(import.meta.url)), '..', 'resources', 'models');
await MeshoptEncoder.ready; await MeshoptDecoder.ready;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({ 'meshopt.encoder': MeshoptEncoder, 'meshopt.decoder': MeshoptDecoder });
const [out, ...names] = process.argv.slice(2);
for (const name of names) {
  const model = await io.read(path.join(MODELS, name + '.glb'));
  model.setLogger(new Logger(Logger.Verbosity.ERROR));
  const seen = new Set();
  for (const mesh of model.getRoot().listMeshes()) for (const part of mesh.listPrimitives()) {
    // The spot on a tile of 128 pixels. A quarter of a pixel is fine enough.
    const spots = part.getAttribute('TEXCOORD_2');
    if (!spots || seen.has(spots)) continue;
    seen.add(spots); const list = spots.getArray();
    for (let i = 0; i < list.length; i++) list[i] = Math.round(list[i] * 512) / 512;
  }
  await model.transform(meshopt({ encoder: MeshoptEncoder, level: 'medium', quantizePosition: 13, quantizeTexcoord: 8, quantizeNormal: 8 }));
  const data = await io.writeBinary(model);
  fs.writeFileSync(path.join(out, name + '.glb'), data);
  console.log(name, (data.length / 1e6).toFixed(1) + ' MB');
}
