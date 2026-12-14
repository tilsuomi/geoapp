// Builds the United States section: assets/data/states.json (same shape as
// countries.json), assets/flags/us/*.svg and assets/data/us.bin.
//
// Usage (from tool/data_pipeline, after `npm install`):
//   node build_states.mjs
//
// Sources:
//   data/us_states.json: names, capitals, capital coordinates and flag file
//     names from Wikidata (CC0), checked by hand; regions are the US Census
//     Bureau's four. Regenerate the Wikidata part with this query:
//       SELECT ?state ?stateLabel ?usps ?fips ?capitalLabel ?coord ?flag WHERE {
//         ?state wdt:P31 wd:Q35657; wdt:P5086 ?usps; wdt:P5087 ?fips; wdt:P36 ?capital.
//         ?capital wdt:P625 ?coord. OPTIONAL { ?state wdt:P41 ?flag }
//         SERVICE wikibase:label { bd:serviceParam wikibase:language "en". } }
//   Flags: Wikimedia Commons, downloaded here by file name.
//   Outlines: US Census Bureau cartographic boundaries via the us-atlas
//     package (public domain), Albers USA projection (Alaska and Hawaii inset).
import { existsSync, readFileSync, writeFileSync, mkdirSync, mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

import { mapshaper, writeGeoBin } from './geo_bin.mjs';
import { inlineStylesIn } from './inline_svg_styles.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const root = join(here, '..', '..');
const { states } = JSON.parse(readFileSync(join(root, 'data', 'us_states.json'), 'utf8'));

// Extra accepted answers. Postal codes are left out on purpose: typing "TX"
// for a flag would make the quiz trivial.
const nameAliases = { WA: ['Washington State'] };
const capitalAliases = { UT: ['Salt Lake'] };

// 1. Flags. Files already there are kept; FRESH_FLAGS=1 downloads all again.
const flagsOut = join(root, 'assets', 'flags', 'us');
if (process.env.FRESH_FLAGS) rmSync(flagsOut, { recursive: true, force: true });
mkdirSync(flagsOut, { recursive: true });
for (const s of states) {
  if (existsSync(join(flagsOut, `${s.id.toLowerCase()}.svg`))) continue;
  const url = `https://commons.wikimedia.org/wiki/Special:FilePath/${encodeURIComponent(s.flagFile)}`;
  // Commons rate-limits bursts: pause between files and back off on 429.
  let res;
  for (let attempt = 0; attempt < 5; attempt++) {
    res = await fetch(url, { headers: { 'User-Agent': 'geo-quiz-data-pipeline/1.0' } });
    if (res.status !== 429) break;
    await new Promise((r) => setTimeout(r, 5000 * (attempt + 1)));
  }
  if (!res.ok) throw new Error(`flag of ${s.id}: HTTP ${res.status}`);
  await new Promise((r) => setTimeout(r, 1000));
  writeFileSync(join(flagsOut, `${s.id.toLowerCase()}.svg`), Buffer.from(await res.arrayBuffer()));
}

inlineStylesIn(flagsOut);

// 2. State records, shaped like countries.json so the quiz screens take either.
writeFileSync(join(root, 'assets', 'data', 'states.json'), JSON.stringify(states.map((s) => ({
  id: s.id,
  name: s.name,
  aliases: [s.name, ...(nameAliases[s.id] ?? [])],
  continent: s.region,
  subregion: s.region,
  capitals: [s.capital],
  capitalAliases: [s.capital, ...(capitalAliases[s.id] ?? [])],
  capitalAt: s.capitalAt,
  landlocked: false,
  status: 'member',
  flag: `us/${s.id.toLowerCase()}.svg`,
})), null, 1));

// 3. Outlines and capital points, Albers USA.
const tmp = mkdtempSync(join(tmpdir(), 'us-'));
// US Census Bureau cartographic boundaries at 1:500,000 (public domain).
// Albers USA drops what lies outside its frames: the far Aleutians and the
// Northwestern Hawaiian Islands.
const census = 'https://www2.census.gov/geo/tiger/GENZ2024/shp/cb_2024_us_state_500k.zip';
const source = join(tmp, 'states_500k.zip');
const zip = await fetch(census, { headers: { 'User-Agent': 'geo-quiz-data-pipeline/1.0' } });
if (!zip.ok) throw new Error(`Census download: HTTP ${zip.status}`);
writeFileSync(source, Buffer.from(await zip.arrayBuffer()));
// By name: DC and the territories are left out.
const filter = ['-filter', `${JSON.stringify(states.map((s) => s.name))}.includes(NAME)`];
const features = mapshaper(source, join(tmp, 'light.json'), 'albersusa', ...filter, '-simplify', '6%', 'keep-shapes');
const detailedFeatures = mapshaper(source, join(tmp, 'detailed.json'), 'albersusa', ...filter, '-simplify', '30%', 'keep-shapes');
writeFileSync(join(tmp, 'capitals.json'), JSON.stringify({
  type: 'FeatureCollection',
  features: states.map((s) => ({
    type: 'Feature', properties: { id: s.id },
    geometry: { type: 'Point', coordinates: [s.capitalAt[1], s.capitalAt[0]] },
  })),
}));
const capitalPoints = mapshaper(join(tmp, 'capitals.json'), join(tmp, 'capitals-projected.json'), 'albersusa');
const byName = Object.fromEntries(states.map((s) => [s.name, s.id]));
writeGeoBin({
  features,
  detailedFeatures,
  capitalPoints,
  idOf: (f) => byName[f.properties.NAME],
  requiredIds: new Set(states.map((s) => s.id)),
  outPath: join(root, 'assets', 'data', 'us.bin'),
});
console.log(`wrote ${states.length} states and flags`);
