# Geography

A geography learning and quiz app for iOS, macOS and Windows, built with Flutter.

Current state: Phase 4 of the build plan (`docs/PLAN.md`). In: flags quiz (multiple choice and typed, by continent) with a study grid; find-on-map and name-them-all map quizzes for the world or any continent; capitals (type the capital, pick the country, find the capital dot on the map, name every capital in a region). Phase 5 in progress: quiz history and best scores saved on device, Stats tab, cartographic visual pass, curated flag groups (EU, G20, Nordic cross, tricolours, crescent, Union Jack, pan-African and pan-Arab colours, landlocked), and a results map of missed countries. Next: dark-mode check on device, the reference-video UI ideas, more visual detail.

## Run

```bash
flutter run -d macos
```

`-d windows` on Windows; an iOS simulator or device from Xcode's device list. `flutter run -d chrome` also works for quick checks.

```bash
flutter test
```

## Data

`assets/` is generated and committed. To rebuild it:

```bash
node tool/data_pipeline/build_countries.mjs <path to mledoze countries.json> <path to hampusborgos/country-flags checkout>
```

```bash
cd tool/data_pipeline && npm install && node build_geo.mjs <path to mledoze countries.json>
```

`build_geo.mjs` writes `assets/data/world.bin`: Natural Earth 1:10m borders (via the world-atlas package, public domain), cut at the antimeridian, Equal Earth projected and simplified to two levels of detail: 4% of the points for the world view and 25% for zoomed-in maps (the app switches by zoom and skips countries off screen). Run `build_countries.mjs` first; the map build checks every quiz country has a shape.

```bash
cd tool/data_pipeline && npm install && node build_states.mjs
```

`build_states.mjs` writes the United States section: `assets/data/states.json`, `assets/flags/us/` and `assets/data/us.bin` (Albers USA, Alaska and Hawaii inset). It reads `data/us_states.json` (names, capitals, coordinates and flag file names from Wikidata, checked by hand; regions are the four US Census regions) and downloads the flags from Wikimedia Commons. Both flag builds inline SVG `<style>` rules, which Flutter's SVG compiler ignores.

Hand-curated answer aliases live in `data/aliases.json`. Add only common or official abbreviations there, never ISO codes.

## Credits

- Country data: [mledoze/countries](https://github.com/mledoze/countries), ODbL. Attribution must appear in the app's About screen before release.
- US states: names and capitals from [Wikidata](https://www.wikidata.org) (CC0); outlines from US Census Bureau cartographic boundaries via [us-atlas](https://github.com/topojson/us-atlas) (public domain); state flags from Wikimedia Commons (mostly public domain; confirm each before release).
- Flags: [hampusborgos/country-flags](https://github.com/hampusborgos/country-flags), derived from Wikimedia Commons. Confirm the licence of each flag before release.

## Layout

- `lib/quiz/`: quiz engine (questions, graders, session), with no widget code
- `lib/core/`: country data and the answer matcher
- `lib/features/`: one folder per screen group
- `lib/ui/`: shared widgets
- `lib/app/theme/`: design tokens and motion, which follow `DESIGN.md`
