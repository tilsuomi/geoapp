// Builds assets/data/world.bin: country outlines, simplified and pre-projected
// (Equal Earth, cut at the antimeridian by mapshaper), so the app does no
// projection math at runtime.
//
// Usage (from tool/data_pipeline, after `npm install`):
//   node build_geo.mjs <mledoze countries.json>
//
// Source: Natural Earth 1:10m admin 0 via the world-atlas package (public domain).
//
// Two levels of detail per shape: a light outline for the world view and a
// detailed one the app switches to when zoomed in (a continent quiz), so
// coasts stay smooth up close without slowing the world view.
//
// Binary layout, little endian:
//   u32 magic 'GEO2', u32 shapeCount, f32 worldWidth, f32 worldHeight
//   per shape: u8 idLength, id (ASCII), f32 labelX, f32 labelY,
//              f32 capitalX, f32 capitalY (NaN for non-quiz land),
//              f32 mainLeft, mainTop, mainRight, mainBottom (bounds of its largest polygon),
//              then twice (light, detailed):
//              u32 ringCount, per ring: u32 pointCount, pointCount x (f32 x, f32 y)
import { execFileSync } from 'node:child_process';
import { readFileSync, writeFileSync, mkdtempSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const root = join(here, '..', '..');
const [countriesPath] = process.argv.slice(2);
if (!countriesPath) {
  console.error('usage: build_geo.mjs <countries.json>');
  process.exit(1);
}

// 1. Project and simplify. keep-shapes stops microstates and small islands from vanishing.
const tmp = mkdtempSync(join(tmpdir(), 'geo-'));
function mapshaper(input, out, ...extra) {
  execFileSync(join(here, 'node_modules', '.bin', 'mapshaper'), [
    '-i', input, ...extra, '-proj', '+proj=eqearth', '-o', 'format=geojson', out,
  ], { stdio: 'inherit' });
  return JSON.parse(readFileSync(out, 'utf8')).features;
}
// world-atlas stitches shapes across the antimeridian (Russia, Fiji); cut them
// at ±180° first, or they smear across the whole projected map.
const raw = join(tmp, 'raw.json');
execFileSync(join(here, 'node_modules', '.bin', 'mapshaper'), [
  '-i', join(here, 'node_modules', 'world-atlas', 'countries-10m.json'),
  '-target', 'countries', '-filter', "name !== 'Antarctica'", '-o', 'format=geojson', raw,
], { stdio: 'inherit' });
const rawCollection = JSON.parse(readFileSync(raw, 'utf8'));
for (const f of rawCollection.features) if (f.geometry) f.geometry = cutAntimeridian(f.geometry);
writeFileSync(raw, JSON.stringify(rawCollection));
// Share of Natural Earth 1:10m points kept (Visvalingam): about 26k and 141k points.
const LIGHT = '4%', DETAILED = '25%';
const features = mapshaper(raw, join(tmp, 'countries.json'), '-simplify', LIGHT, 'keep-shapes');
const detailedFeatures = mapshaper(raw, join(tmp, 'countries-detailed.json'), '-simplify', DETAILED, 'keep-shapes');
// shortcut: world-atlas gives Vatican no usable outline (its only arc is shared
// with San Marino), so it becomes a small square inside Rome. Microstates are
// tapped through a circle target, so the exact outline never shows.
const [lon, lat, d] = [12.4534, 41.9029, 0.004];
writeFileSync(join(tmp, 'vatican.json'), JSON.stringify({
  type: 'Feature', id: '336', properties: { name: 'Vatican' },
  geometry: { type: 'Polygon', coordinates: [[[lon - d, lat - d], [lon + d, lat - d], [lon + d, lat + d], [lon - d, lat + d], [lon - d, lat - d]]] },
}));
const vatican = mapshaper(join(tmp, 'vatican.json'), join(tmp, 'vatican-projected.json'));
features.push(...vatican);
detailedFeatures.push(...vatican);

function cutAntimeridian(geometry) {
  const polys = geometry.type === 'Polygon' ? [geometry.coordinates] : geometry.coordinates;
  const out = [];
  for (const poly of polys) {
    // Unwrap longitudes so each ring is continuous (179 -> 181, not 179 -> -179).
    const rings = poly.map((ring) => {
      const r = [ring[0].slice()];
      for (let i = 1; i < ring.length; i++) {
        let lon = ring[i][0];
        while (lon - r[i - 1][0] > 180) lon -= 360;
        while (lon - r[i - 1][0] < -180) lon += 360;
        r.push([lon, ring[i][1]]);
      }
      return r;
    });
    const lons = rings[0].map((p) => p[0]);
    const edge = Math.max(...lons) > 180 ? 180 : Math.min(...lons) < -180 ? -180 : null;
    if (edge === null) { out.push(rings); continue; }
    const shift = edge === 180 ? -360 : 360;
    const west = rings.map((r) => clipRing(r, (p) => p[0] <= edge, edge)).filter((r) => r.length > 3);
    const east = rings.map((r) => clipRing(r, (p) => p[0] >= edge, edge)).filter((r) => r.length > 3)
      .map((r) => r.map(([lon, lat]) => [lon + (edge === 180 ? shift : 0), lat]));
    const westShifted = west.map((r) => r.map(([lon, lat]) => [lon + (edge === -180 ? shift : 0), lat]));
    if (westShifted.length) out.push(westShifted);
    if (east.length) out.push(east);
  }
  return { type: 'MultiPolygon', coordinates: out };
}

// Sutherland-Hodgman against the vertical line lon = edge; keeps the side where keep(p).
function clipRing(ring, keep, edge) {
  const pts = ring.slice(0, -1);
  const res = [];
  const cross = (a, b) => [edge, a[1] + ((b[1] - a[1]) * (edge - a[0])) / (b[0] - a[0])];
  for (let i = 0; i < pts.length; i++) {
    const cur = pts[i], prev = pts[(i + pts.length - 1) % pts.length];
    if (keep(cur)) {
      if (!keep(prev)) res.push(cross(prev, cur));
      res.push(cur);
    } else if (keep(prev)) res.push(cross(prev, cur));
  }
  if (res.length) res.push(res[0]);
  return res;
}

// 2. Map each shape to a quiz id (ISO alpha-3). Unmatched shapes stay on the
//    map as muted, non-quiz land.
const numericToAlpha3 = Object.fromEntries(
  JSON.parse(readFileSync(countriesPath, 'utf8')).filter((c) => c.ccn3).map((c) => [c.ccn3, c.cca3]),
);
const quizCountries = JSON.parse(readFileSync(join(root, 'assets', 'data', 'countries.json'), 'utf8'));
const quizIds = new Set(quizCountries.map((c) => c.id));
// Shapes without an ISO number that belong to a quiz country (UN view of borders).
const byName = {
  Kosovo: 'UNK',
  Somaliland: 'SOM',
  'N. Cyprus': 'CYP',
  'Cyprus U.N. Buffer Zone': 'CYP',
  Baikonur: 'KAZ',
};
// Capitals go through the same projection as the outlines.
writeFileSync(join(tmp, 'capitals.json'), JSON.stringify({
  type: 'FeatureCollection',
  features: quizCountries.map((c) => ({
    type: 'Feature', properties: { id: c.id },
    geometry: { type: 'Point', coordinates: [c.capitalAt[1], c.capitalAt[0]] },
  })),
}));
const capitalPoints = mapshaper(join(tmp, 'capitals.json'), join(tmp, 'capitals-projected.json'));

// 3. Scale projected metres to world units: 2000 wide, origin top-left, y down.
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

// 4. Group polygons by id, project, and compute label point and main bounds.
const idOf = (f) => {
  const alpha3 = numericToAlpha3[f.id] ?? byName[f.properties.name];
  return quizIds.has(alpha3) ? alpha3 : `x:${f.properties.name}`;
};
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

const missing = [...quizIds].filter((id) => !shapes.has(id) || !detailed.has(id));
if (missing.length) throw new Error(`quiz countries without a shape: ${missing}`);

// 5. Write the binary.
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
writeFileSync(join(root, 'assets', 'data', 'world.bin'), out);
console.log(`wrote ${shapes.size} shapes, ${points} points, ${(out.length / 1024).toFixed(0)} KB`);
