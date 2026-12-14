// Writes the binary map layout read by lib/core/data/world_map.dart, shared by
// build_geo.mjs (world) and build_states.mjs (United States).
//
// Binary layout, little endian:
//   u32 magic 'GEO2', u32 shapeCount, f32 worldWidth, f32 worldHeight
//   per shape: u8 idLength, id (ASCII), f32 labelX, f32 labelY,
//              f32 capitalX, f32 capitalY (NaN for non-quiz land),
//              f32 mainLeft, mainTop, mainRight, mainBottom (bounds of its largest polygon),
//              then twice (light, detailed):
//              u32 ringCount, per ring: u32 pointCount, pointCount x (f32 x, f32 y)
import { execFileSync } from 'node:child_process';
import { readFileSync, writeFileSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));

/// Natural Earth shapes without an ISO number that belong to a quiz country
/// (the UN view of borders).
export const shapesByName = {
  Kosovo: 'UNK',
  Somaliland: 'SOM',
  'N. Cyprus': 'CYP',
  'Cyprus U.N. Buffer Zone': 'CYP',
  Baikonur: 'KAZ',
};

/// Runs mapshaper on [input] with [extra] commands, then projects; returns GeoJSON features.
export function mapshaper(input, out, proj, ...extra) {
  execFileSync(join(here, 'node_modules', '.bin', 'mapshaper'), [
    '-i', input, ...extra, '-proj', proj, '-o', 'format=geojson', out,
  ], { stdio: 'inherit' });
  return JSON.parse(readFileSync(out, 'utf8')).features;
}

/// [features] and [detailedFeatures] are projected outlines at two levels of
/// detail; [capitalPoints] projected points with properties.id; [idOf] maps a
/// feature to its quiz id; every id in [requiredIds] must get a shape.
export function writeGeoBin({ features, detailedFeatures, capitalPoints, idOf, requiredIds, outPath }) {
  // Scale projected metres to world units: 2000 wide, origin top-left, y down.
  let maxX = 0, maxY = 0;
  for (const f of features) {
    for (const ring of (f.geometry?.coordinates ?? []).flat(f.geometry?.type === 'Polygon' ? 0 : 1)) {
      for (const [x, y] of ring) { maxX = Math.max(maxX, Math.abs(x)); maxY = Math.max(maxY, Math.abs(y)); }
    }
  }
  const scale = 1000 / maxX;
  const halfHeight = maxY * scale;
  const toWorld = ([x, y]) => [x * scale + 1000, halfHeight - y * scale];
  const capitalOf = Object.fromEntries(capitalPoints.map((f) => [f.properties.id, toWorld(f.geometry.coordinates)]));

  // Group polygons by id, project, and compute label point and main bounds.
  function group(list) {
    const shapes = new Map(); // id -> polygons (array of rings)
    for (const f of list) {
      if (!f.geometry) continue;
      const polys = f.geometry.type === 'Polygon' ? [f.geometry.coordinates] : f.geometry.coordinates;
      const polygons = shapes.get(idOf(f)) ?? [];
      for (const poly of polys) polygons.push(poly.map((ring) => ring.map(toWorld)));
      shapes.set(idOf(f), polygons);
    }
    return shapes;
  }
  const shapes = group(features);
  const detailed = group(detailedFeatures);

  function ringArea(ring) {
    let a = 0;
    for (let i = 0, j = ring.length - 1; i < ring.length; j = i++) a += (ring[j][0] + ring[i][0]) * (ring[j][1] - ring[i][1]);
    return Math.abs(a / 2);
  }
  function centroid(ring) {
    let a = 0, cx = 0, cy = 0;
    for (let i = 0, j = ring.length - 1; i < ring.length; j = i++) {
      const f = ring[j][0] * ring[i][1] - ring[i][0] * ring[j][1];
      a += f; cx += (ring[j][0] + ring[i][0]) * f; cy += (ring[j][1] + ring[i][1]) * f;
    }
    if (Math.abs(a) < 1e-9) return ring[0];
    return [cx / (3 * a), cy / (3 * a)];
  }

  const missing = [...requiredIds].filter((id) => !shapes.has(id) || !detailed.has(id));
  if (missing.length) throw new Error(`quiz countries without a shape: ${missing}`);

  // Write the binary.
  const chunks = [];
  const header = Buffer.alloc(16);
  header.write('GEO2', 0, 'ascii');
  header.writeUInt32LE(shapes.size, 4);
  header.writeFloatLE(2000, 8);
  header.writeFloatLE(halfHeight * 2, 12);
  chunks.push(header);
  let points = 0;
  for (const [id, polys] of shapes) {
    const main = polys.reduce((best, p) => (ringArea(p[0]) > ringArea(best[0]) ? p : best));
    const [lx, ly] = centroid(main[0]);
    const xs = main[0].map((p) => p[0]), ys = main[0].map((p) => p[1]);
    const idBytes = Buffer.from(id, 'utf8');
    const meta = Buffer.alloc(1 + idBytes.length + 8 * 4);
    let o = meta.writeUInt8(idBytes.length, 0);
    o += idBytes.copy(meta, o);
    const [cx, cy] = capitalOf[id] ?? [NaN, NaN];
    for (const v of [lx, ly, cx, cy, Math.min(...xs), Math.min(...ys), Math.max(...xs), Math.max(...ys)]) o = meta.writeFloatLE(v, o);
    chunks.push(meta);
    // Shapes missing from the detailed level (none today) reuse the light outline.
    for (const level of [polys, detailed.get(id) ?? polys]) {
      const rings = level.flat();
      const count = Buffer.alloc(4);
      count.writeUInt32LE(rings.length, 0);
      chunks.push(count);
      for (const ring of rings) {
        const buf = Buffer.alloc(4 + ring.length * 8);
        buf.writeUInt32LE(ring.length, 0);
        ring.forEach(([x, y], i) => { buf.writeFloatLE(x, 4 + i * 8); buf.writeFloatLE(y, 8 + i * 8); });
        chunks.push(buf);
        points += ring.length;
      }
    }
  }
  const out = Buffer.concat(chunks);
  writeFileSync(outPath, out);
  console.log(`wrote ${shapes.size} shapes, ${points} points, ${(out.length / 1024).toFixed(0)} KB`);
}
