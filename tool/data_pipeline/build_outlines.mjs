// Builds assets/data/outlines.bin: one outline per country and US state for
// the shape quizzes, each drawn on its own.
//
// Usage (from tool/data_pipeline, after `npm install`, after build_geo.mjs and
// build_states.mjs):
//   node build_outlines.mjs <mledoze countries.json>
//
// Cut out of the world map, a shape carries that map's projection: Equal
// Earth stretches and shears everything far from the equator (Canada,
// Russia, Norway). Here each shape gets a Lambert azimuthal equal-area
// projection centred on its own largest polygon, so it looks as it does on a
// globe turned to face it. Points are kept by Douglas-Peucker with a
// tolerance relative to the shape's size, so a microstate and Russia come out
// equally smooth at the size the quiz draws them.
//
// Sources: Natural Earth 1:10m via world-atlas, unsimplified; US Census
// cartographic boundaries 1:500,000. Binary layout: see geo_bin.mjs (both
// levels hold the same outline at two tolerances; there are no capitals).
import { execFileSync } from 'node:child_process';
import { readFileSync, writeFileSync, mkdtempSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

import { shapesByName, writeGeoBin } from './geo_bin.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const root = join(here, '..', '..');
const [countriesPath] = process.argv.slice(2);
if (!countriesPath) {
  console.error('usage: build_outlines.mjs <countries.json>');
  process.exit(1);
}
const tmp = mkdtempSync(join(tmpdir(), 'outlines-'));
const mapshaperBin = join(here, 'node_modules', '.bin', 'mapshaper');
const geojson = (args, out) => {
  execFileSync(mapshaperBin, [...args, '-o', 'format=geojson', out], { stdio: 'inherit' });
  return JSON.parse(readFileSync(out, 'utf8')).features;
};

// 1. Unprojected outlines, grouped by quiz id: polygons of [lon, lat] rings.
const quizCountries = JSON.parse(readFileSync(join(root, 'assets', 'data', 'countries.json'), 'utf8'));
const states = JSON.parse(readFileSync(join(root, 'assets', 'data', 'states.json'), 'utf8'));
const quizIds = new Set(quizCountries.map((c) => c.id));
const numericToAlpha3 = Object.fromEntries(
  JSON.parse(readFileSync(countriesPath, 'utf8')).filter((c) => c.ccn3).map((c) => [c.ccn3, c.cca3]),
);
const polygonsById = new Map();
function add(id, geometry) {
  if (!id || !geometry) return;
  const polys = geometry.type === 'Polygon' ? [geometry.coordinates] : geometry.coordinates;
  polygonsById.set(id, [...(polygonsById.get(id) ?? []), ...polys]);
}
for (const f of geojson(['-i', join(here, 'node_modules', 'world-atlas', 'countries-10m.json'), '-target', 'countries'], join(tmp, 'world.json'))) {
  const id = numericToAlpha3[f.id] ?? shapesByName[f.properties.name];
  if (quizIds.has(id)) add(id, f.geometry);
}
// world-atlas has no usable Vatican outline (see build_geo.mjs): a small square.
const [vLon, vLat, d] = [12.4534, 41.9029, 0.004];
add('VAT', { type: 'Polygon', coordinates: [[[vLon - d, vLat - d], [vLon + d, vLat - d], [vLon + d, vLat + d], [vLon - d, vLat + d], [vLon - d, vLat - d]]] });

const census = await fetch('https://www2.census.gov/geo/tiger/GENZ2024/shp/cb_2024_us_state_500k.zip', {
  headers: { 'User-Agent': 'geo-quiz-data-pipeline/1.0' },
});
if (!census.ok) throw new Error(`Census download: HTTP ${census.status}`);
writeFileSync(join(tmp, 'states.zip'), Buffer.from(await census.arrayBuffer()));
const stateIdByName = Object.fromEntries(states.map((s) => [s.name, s.id]));
for (const f of geojson(['-i', join(tmp, 'states.zip')], join(tmp, 'states.json'))) add(stateIdByName[f.properties.NAME], f.geometry);

const missing = [...quizIds, ...states.map((s) => s.id)].filter((id) => !polygonsById.has(id));
if (missing.length) throw new Error(`no outline for ${missing}`);

// 2. Project each place around its own centre.
const rad = Math.PI / 180;
const wrap = (dLon) => ((dLon + 540) % 360) - 180;
function planarArea(ring) {
  let a = 0;
  for (let i = 0, j = ring.length - 1; i < ring.length; j = i++) a += (ring[j][0] + ring[i][0]) * (ring[j][1] - ring[i][1]);
  return Math.abs(a / 2);
}
function centreOf(polygons) {
  // The largest polygon's mean point; longitudes unwrapped around its first
  // point, so a ring across the antimeridian (Chukotka, Fiji) averages right.
  const main = polygons.reduce((a, b) => (planarArea(b[0]) > planarArea(a[0]) ? b : a))[0];
  const lon0 = main[0][0];
  let x = 0, y = 0;
  for (const [lon, lat] of main) { x += lon0 + wrap(lon - lon0); y += lat; }
  return [x / main.length, y / main.length];
}
function laea([lon0, lat0]) {
  const s0 = Math.sin(lat0 * rad), c0 = Math.cos(lat0 * rad);
  return ([lon, lat]) => {
    const l = wrap(lon - lon0) * rad, p = lat * rad;
    const k = Math.sqrt(2 / (1 + s0 * Math.sin(p) + c0 * Math.cos(p) * Math.cos(l)));
    return [6371 * k * Math.cos(p) * Math.sin(l), 6371 * k * (c0 * Math.sin(p) - s0 * Math.cos(p) * Math.cos(l))];
  };
}

// 3. Simplify relative to size: Douglas-Peucker at [fraction] of the main
//    polygon's longest side; rings smaller than the tolerance are dropped.
function douglasPeucker(pts, eps) {
  if (pts.length < 3) return pts;
  const keep = new Uint8Array(pts.length);
  keep[0] = keep[pts.length - 1] = 1;
  const stack = [[0, pts.length - 1]];
  while (stack.length) {
    const [a, b] = stack.pop();
    const [ax, ay] = pts[a], [bx, by] = pts[b];
    const dx = bx - ax, dy = by - ay, len = Math.hypot(dx, dy) || 1e-12;
    let worst = -1, at = -1;
    for (let i = a + 1; i < b; i++) {
      const dist = Math.abs(dy * (pts[i][0] - ax) - dx * (pts[i][1] - ay)) / len;
      if (dist > worst) { worst = dist; at = i; }
    }
    if (worst > eps) { keep[at] = 1; stack.push([a, at], [at, b]); }
  }
  return pts.filter((_, i) => keep[i]);
}
function bboxSide(ring) {
  const xs = ring.map((p) => p[0]), ys = ring.map((p) => p[1]);
  return Math.max(Math.max(...xs) - Math.min(...xs), Math.max(...ys) - Math.min(...ys));
}
function bbox(ring) {
  const xs = ring.map((p) => p[0]), ys = ring.map((p) => p[1]);
  return [Math.min(...xs), Math.min(...ys), Math.max(...xs), Math.max(...ys)];
}
function simplified(id, fraction) {
  const project = laea(centreOf(polygonsById.get(id)));
  const all = polygonsById.get(id).map((poly) => poly.map((ring) => ring.map(project)));
  const main = all.reduce((a, b) => (planarArea(b[0]) > planarArea(a[0]) ? b : a));
  // Keep land within one main-polygon width of it: all of Japan's or
  // Indonesia's islands, Alaska and Hawaii; not French Guiana for France.
  const [l, t, r, b] = bbox(main[0]);
  const reach = Math.max(r - l, b - t);
  const polys = all.filter((poly) => {
    const [pl, pt, pr, pb] = bbox(poly[0]);
    return pr >= l - reach && pl <= r + reach && pb >= t - reach && pt <= b + reach;
  });
  const eps = bboxSide(main[0]) * fraction;
  const out = [];
  for (const poly of polys) {
    const rings = poly
      .filter((ring) => ring === main[0] || bboxSide(ring) > eps * 2)
      .map((ring) => {
        // Split closed rings in two so the endpoints are not fixed corners.
        const half = Math.floor(ring.length / 2);
        const r = [...douglasPeucker(ring.slice(0, half + 1), eps), ...douglasPeucker(ring.slice(half), eps).slice(1)];
        return r.length >= 4 ? r : null;
      })
      .filter(Boolean);
    if (rings.length) out.push(rings);
  }
  return { type: 'Feature', properties: { id }, geometry: { type: 'MultiPolygon', coordinates: out } };
}

// 1/1000 of the shape's width: under a pixel at the quiz's largest outline
// (280 points wide) on a 3x screen.
const ids = [...polygonsById.keys()];
writeGeoBin({
  features: ids.map((id) => simplified(id, 1 / 150)),
  detailedFeatures: ids.map((id) => simplified(id, 1 / 1000)),
  capitalPoints: [],
  idOf: (f) => f.properties.id,
  requiredIds: new Set(ids),
  outPath: join(root, 'assets', 'data', 'outlines.bin'),
});
