// Builds assets/data/countries.json and assets/flags/*.svg from upstream sources.
//
// Usage (from the project root):
//   node tool/data_pipeline/build_countries.mjs <mledoze countries.json> <country-flags repo dir>
//
// Sources:
//   https://github.com/mledoze/countries (ODbL: attribution required in the app)
//   https://github.com/hampusborgos/country-flags (Wikipedia-derived SVGs at true aspect ratios)
import { readFileSync, writeFileSync, mkdirSync, copyFileSync, rmSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const [countriesPath, flagsRepo] = process.argv.slice(2);
if (!countriesPath || !flagsRepo) {
  console.error('usage: build_countries.mjs <countries.json> <country-flags dir>');
  process.exit(1);
}

const root = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
const aliases = JSON.parse(readFileSync(join(root, 'data', 'aliases.json'), 'utf8'));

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
      landlocked: c.landlocked,
      status: extraStates[c.cca3] ?? 'member',
      flag,
    };
  })
  .sort((a, b) => a.name.localeCompare(b.name));

const unknownAliasKeys = Object.keys(aliases).filter((k) => !k.startsWith('_') && !countries.some((c) => c.id === k));
if (unknownAliasKeys.length) throw new Error(`aliases.json has unknown ids: ${unknownAliasKeys}`);

mkdirSync(join(root, 'assets', 'data'), { recursive: true });
writeFileSync(join(root, 'assets', 'data', 'countries.json'), JSON.stringify(countries, null, 1));
console.log(`wrote ${countries.length} countries and flags`);
