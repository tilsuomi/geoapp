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
// Binary layout: see geo_bin.mjs.
import { execFileSync } from 'node:child_process';
import { readFileSync, writeFileSync, mkdtempSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

import { mapshaper as project, writeGeoBin } from './geo_bin.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const root = join(here, '..', '..');
const [countriesPath] = process.argv.slice(2);
if (!countriesPath) {
  console.error('usage: build_geo.mjs <countries.json>');
  process.exit(1);
}

// 1. Project and simplify. keep-shapes stops microstates and small islands from vanishing.
const tmp = mkdtempSync(join(tmpdir(), 'geo-'));
const mapshaper = (input, out, ...extra) => project(input, out, '+proj=eqearth', ...extra);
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

const idOf = (f) => {
  const alpha3 = numericToAlpha3[f.id] ?? byName[f.properties.name];
  return quizIds.has(alpha3) ? alpha3 : `x:${f.properties.name}`;
};
writeGeoBin({
  features,
  detailedFeatures,
  capitalPoints,
  idOf,
  requiredIds: quizIds,
  outPath: join(root, 'assets', 'data', 'world.bin'),
});
