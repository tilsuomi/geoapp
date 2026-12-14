// Builds assets/data/countries.json and assets/flags/*.svg from upstream sources.
//
// Usage (from the project root):
//   node tool/data_pipeline/build_countries.mjs <mledoze countries.json> <country-flags repo dir> <ne_10m_populated_places_simple.geojson>
//
// Sources:
//   https://github.com/mledoze/countries (ODbL: attribution required in the app)
//   https://github.com/hampusborgos/country-flags (Wikipedia-derived SVGs at true aspect ratios)
//   https://github.com/nvkelso/natural-earth-vector geojson/ne_10m_populated_places_simple.geojson
//     (public domain; capital coordinates)
import { readFileSync, writeFileSync, mkdirSync, copyFileSync, rmSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

import { inlineStylesIn } from './inline_svg_styles.mjs';

const [countriesPath, flagsRepo, placesPath] = process.argv.slice(2);
if (!countriesPath || !flagsRepo || !placesPath) {
  console.error('usage: build_countries.mjs <countries.json> <country-flags dir> <populated places geojson>');
  process.exit(1);
}

const root = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
const aliases = JSON.parse(readFileSync(join(root, 'data', 'aliases.json'), 'utf8'));
const capitalData = JSON.parse(readFileSync(join(root, 'data', 'capitals.json'), 'utf8'));
const places = JSON.parse(readFileSync(placesPath, 'utf8')).features.map((f) => f.properties);
const plain = (s) => s.normalize('NFD').replace(/[^A-Za-z]/g, '').toLowerCase();

// [lat, lon] of a country's first capital, from Natural Earth or data/capitals.json.
function capitalAt(c) {
  const extra = capitalData[c.cca3] ?? {};
  if (extra.at) return extra.at;
  const name = plain(extra.ne ?? c.capital[0]);
  const hit = places.find(
    (p) => (p.adm0_a3 === c.cca3 || p.iso_a2 === c.cca2) && [p.name, p.nameascii, p.namealt ?? ''].some((n) => plain(n) === name),
  );
  if (!hit) throw new Error(`no coordinates for the capital of ${c.cca3} (${c.capital[0]}); add it to data/capitals.json`);
  return [hit.latitude, hit.longitude];
}

// UN members plus observers and partially recognized states.
const extraStates = { PSE: 'observer', VAT: 'observer', UNK: 'partial', TWN: 'partial' };

function continentOf(c) {
  if (c.region === 'Americas') return c.subregion === 'South America' ? 'South America' : 'North America';
  return c.region; // Africa, Asia, Europe, Oceania
}

const upstream = JSON.parse(readFileSync(countriesPath, 'utf8'));
const flagsOut = join(root, 'assets', 'flags');
rmSync(flagsOut, { recursive: true, force: true });
mkdirSync(flagsOut, { recursive: true });

const countries = upstream
  .filter((c) => c.unMember || c.cca3 in extraStates)
  .map((c) => {
    const flag = `${c.cca2.toLowerCase()}.svg`;
    copyFileSync(join(flagsRepo, 'svg', flag), join(flagsOut, flag));
    const names = [c.name.common, c.name.official, ...(aliases[c.cca3] ?? [])];
    return {
      id: c.cca3,
      name: c.name.common,
      aliases: [...new Set(names)],
      continent: continentOf(c),
      subregion: c.subregion,
      capitals: c.capital,
      capitalAliases: [...new Set([
        ...c.capital,
        ...c.capital.filter((n) => n.endsWith(' City')).map((n) => n.slice(0, -5)),
        ...(capitalData[c.cca3]?.aliases ?? []),
      ])],
      capitalAt: capitalAt(c),
      landlocked: c.landlocked,
      status: extraStates[c.cca3] ?? 'member',
      flag,
    };
  })
  .sort((a, b) => a.name.localeCompare(b.name));

const unknownCapitalKeys = Object.keys(capitalData).filter((k) => !k.startsWith('_') && !countries.some((c) => c.id === k));
if (unknownCapitalKeys.length) throw new Error(`capitals.json has unknown ids: ${unknownCapitalKeys}`);
const unknownAliasKeys = Object.keys(aliases).filter((k) => !k.startsWith('_') && !countries.some((c) => c.id === k));
if (unknownAliasKeys.length) throw new Error(`aliases.json has unknown ids: ${unknownAliasKeys}`);

inlineStylesIn(flagsOut);

mkdirSync(join(root, 'assets', 'data'), { recursive: true });
writeFileSync(join(root, 'assets', 'data', 'countries.json'), JSON.stringify(countries, null, 1));
console.log(`wrote ${countries.length} countries and flags`);
