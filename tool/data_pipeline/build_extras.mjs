// Builds assets/data/extras.json: facts the quizzes and games use beyond the
// country records. Run after build_countries.mjs and build_states.mjs.
//
// Usage (from tool/data_pipeline, after `npm install`):
//   CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" node build_extras.mjs <mledoze countries.json>
//
// Per country: population (World Bank 2024, SP.POP.TOTL; Wikidata for Taiwan
// and Vatican City), area in km² and land neighbours (mledoze), and for
// countries and states alike:
//   flagViews: English Wikipedia views of the "Flag of ..." article in 2025,
//     how well known a flag is; quizzes split flags into easy, medium and hard
//     by it.
//   similar: the flags that look most alike, for hard multiple choice. Flags
//     are drawn at 30x20 in Chrome and compared pixel by pixel, also mirrored
//     (Ireland and Ivory Coast are mirror images in colour).
//   alike: how far the closest of those is, as the mean colour distance per
//     pixel (0 identical, 441 black against white). Facts call two flags
//     easy to mix up only below a threshold.
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

import { chromium } from 'playwright-core';

const here = dirname(fileURLToPath(import.meta.url));
const root = join(here, '..', '..');
const [mledozePath] = process.argv.slice(2);
if (!mledozePath || !process.env.CHROME) {
  console.error('usage: CHROME=<chrome binary> node build_extras.mjs <countries.json>');
  process.exit(1);
}
const ua = { 'User-Agent': 'geo-quiz-data-pipeline/1.0' };
const countries = JSON.parse(readFileSync(join(root, 'assets', 'data', 'countries.json'), 'utf8'));
const states = JSON.parse(readFileSync(join(root, 'assets', 'data', 'states.json'), 'utf8'));
const mledoze = Object.fromEntries(JSON.parse(readFileSync(mledozePath, 'utf8')).map((c) => [c.cca3, c]));
const ids = new Set(countries.map((c) => c.id));

async function sparql(query) {
  const url = `https://query.wikidata.org/sparql?query=${encodeURIComponent(query)}`;
  const res = await fetch(url, { headers: { ...ua, Accept: 'application/sparql-results+json' } });
  if (!res.ok) throw new Error(`Wikidata: HTTP ${res.status}`);
  return (await res.json()).results.bindings;
}

// 1. Population.
const wbRes = await fetch('https://api.worldbank.org/v2/country/all/indicator/SP.POP.TOTL?date=2024&format=json&per_page=400', { headers: ua });
const wb = Object.fromEntries((await wbRes.json())[1].filter((r) => r.value).map((r) => [r.countryiso3code, r.value]));
wb.UNK = wb.XKX; // World Bank uses XKX for Kosovo
const wd = await sparql(`SELECT ?iso ?pop ?date ?title WHERE { ?c wdt:P298 ?iso. ?c p:P1082 ?ps. ?ps ps:P1082 ?pop.
  OPTIONAL { ?ps pq:P585 ?date } OPTIONAL { ?c wdt:P163 ?f. ?a schema:about ?f;
  schema:isPartOf <https://en.wikipedia.org/>; schema:name ?title } }`);
const wdPop = {}, flagTitle = { UNK: 'Flag of Kosovo' };
for (const r of wd) {
  const iso = r.iso.value, date = r.date?.value ?? '0';
  if (!ids.has(iso)) continue;
  if (!wdPop[iso] || date > wdPop[iso].date) wdPop[iso] = { date, pop: Number(r.pop.value) };
  if (r.title) flagTitle[iso] ??= r.title.value;
}
const population = (id) => wb[id] ?? wdPop[id]?.pop;

const wdStates = await sparql(`SELECT ?usps ?title WHERE { ?s wdt:P31 wd:Q35657; wdt:P5086 ?usps; wdt:P163 ?f.
  ?a schema:about ?f; schema:isPartOf <https://en.wikipedia.org/>; schema:name ?title }`);
for (const r of wdStates) flagTitle[r.usps.value] ??= r.title.value;

// 2. Flag article views in 2025.
async function views(title) {
  const article = encodeURIComponent(title.replaceAll(' ', '_'));
  const url = `https://wikimedia.org/api/rest_v1/metrics/pageviews/per-article/en.wikipedia/all-access/user/${article}/monthly/2025010100/2025123100`;
  for (let attempt = 0; attempt < 8; attempt++) {
    const res = await fetch(url, { headers: ua });
    if (res.ok) return (await res.json()).items.reduce((sum, i) => sum + i.views, 0);
    if (res.status !== 429) throw new Error(`pageviews for ${title}: HTTP ${res.status}`);
    const wait = Number(res.headers.get('retry-after')) || 10 * (attempt + 1);
    await new Promise((r) => setTimeout(r, wait * 1000));
  }
  throw new Error(`pageviews for ${title}: rate limited`);
}
// Cached between runs (the API rate-limits), in node_modules so it is not committed.
const cachePath = join(here, 'node_modules', '.flag_views.json');
const flagViews = existsSync(cachePath) ? JSON.parse(readFileSync(cachePath, 'utf8')) : {};
for (const p of [...countries, ...states]) {
  const title = flagTitle[p.id];
  if (!title) throw new Error(`no flag article for ${p.id}`);
  if (flagViews[p.id] != null) continue;
  flagViews[p.id] = await views(title);
  writeFileSync(cachePath, JSON.stringify(flagViews));
  await new Promise((r) => setTimeout(r, 1000));
}

// 3. Look-alike flags.
async function pixels(places) {
  const browser = await chromium.launch({ executablePath: process.env.CHROME });
  const page = await browser.newPage();
  const out = {};
  for (const p of places) {
    const svg = readFileSync(join(root, 'assets', 'flags', p.flag), 'utf8');
    out[p.id] = await page.evaluate(async (src) => {
      const img = new Image();
      img.src = `data:image/svg+xml;base64,${btoa(unescape(encodeURIComponent(src)))}`;
      await img.decode();
      const canvas = new OffscreenCanvas(30, 20);
      const ctx = canvas.getContext('2d');
      ctx.drawImage(img, 0, 0, 30, 20); // stretched: aspect ratio is not what people compare
      return [...ctx.getImageData(0, 0, 30, 20).data];
    }, svg);
  }
  await browser.close();
  return out;
}
function distance(a, b, mirror) {
  let sum = 0;
  for (let y = 0; y < 20; y++) {
    for (let x = 0; x < 30; x++) {
      const i = (y * 30 + x) * 4, j = (y * 30 + (mirror ? 29 - x : x)) * 4;
      sum += Math.hypot(a[i] - b[j], a[i + 1] - b[j + 1], a[i + 2] - b[j + 2]);
    }
  }
  return sum / 600;
}
function similar(places) {
  return pixels(places).then((px) => Object.fromEntries(places.map((p) => {
    const ranked = places.filter((q) => q.id !== p.id)
      .map((q) => [q.id, Math.min(distance(px[p.id], px[q.id], false), distance(px[p.id], px[q.id], true))])
      .sort((x, y) => x[1] - y[1])
      .slice(0, 6);
    return [p.id, { similar: ranked.map(([id]) => id), alike: Math.round(ranked[0][1]) }];
  })));
}
const similarCountries = await similar(countries);
const similarStates = await similar(states);

// 4. Write.
// Land borders through territories count for the country that holds them:
// Brazil and Suriname border France in French Guiana, Spain borders the UK at
// Gibraltar. Hong Kong and Macau are China's own. Western Sahara is disputed,
// so its neighbours are marked and no fact counts their borders.
const territoryOf = { GUF: 'FRA', GIB: 'GBR', HKG: null, MAC: null };
const borders = {};
const disputed = new Set();
for (const c of countries) {
  const m = mledoze[c.id];
  for (const raw of m?.borders ?? []) {
    const b = raw in territoryOf ? territoryOf[raw] : raw;
    if (raw === 'ESH') disputed.add(c.id);
    if (!b || b === c.id || !ids.has(b)) continue;
    (borders[c.id] ??= new Set()).add(b);
    (borders[b] ??= new Set()).add(c.id);
  }
}
const out = { countries: {}, states: {} };
for (const c of countries) {
  const m = mledoze[c.id] ?? mledoze[{ UNK: 'UNK' }[c.id]];
  const pop = population(c.id);
  if (!pop || !m?.area) throw new Error(`missing population or area for ${c.id}`);
  out.countries[c.id] = {
    population: Math.round(pop),
    area: m.area,
    borders: [...(borders[c.id] ?? [])],
    ...(disputed.has(c.id) ? { bordersDisputed: true } : {}),
    flagViews: flagViews[c.id],
    ...similarCountries[c.id],
  };
}
for (const s of states) out.states[s.id] = { flagViews: flagViews[s.id], ...similarStates[s.id] };
writeFileSync(join(root, 'assets', 'data', 'extras.json'), JSON.stringify(out));
console.log(`wrote extras for ${countries.length} countries and ${states.length} states`);
