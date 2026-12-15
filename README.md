# Geotopia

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

`build_states.mjs` writes the United States section: `assets/data/states.json`, `assets/flags/us/` and `assets/data/us.bin` (Census 1:500,000 outlines in Albers USA, Alaska and Hawaii inset). It reads `data/us_states.json` (names, capitals, coordinates and flag file names from Wikidata, checked by hand; regions are the four US Census regions) and downloads the flags from Wikimedia Commons; flags already on disk are kept unless `FRESH_FLAGS=1`. Both flag builds inline SVG `<style>` rules, which Flutter's SVG compiler ignores.

```bash
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" node build_extras.mjs <mledoze countries.json>
```

`node build_outlines.mjs <mledoze countries.json>` writes `assets/data/outlines.bin` for the shape quizzes: each country and state in an equal-area projection centred on itself (so nothing is stretched as on the world map), from unsimplified Natural Earth 1:10m and Census 1:500,000 outlines, with detail scaled to the shape's size and far-off territories left out.

`CHROME=... node make_icons.cjs ../../docs/brand/geotopia-logo.png` draws every platform's app icon from the logo.

`build_extras.mjs` writes `assets/data/extras.json`, after the two builds above: population (World Bank 2024; Wikidata for Taiwan and Vatican City), area and land neighbours (mledoze), how well known each flag is (English Wikipedia views of its "Flag of …" article in 2025, for easy and hard flag quizzes) and look-alike flags (every flag drawn at 30 by 20 pixels in Chrome and compared, mirrored too, for hard multiple choice). Page views are cached in `node_modules/.flag_views.json` because the API rate-limits.

Facts of the day live in `assets/data/facts.json`, each with its sources: a Wikipedia article and the words that must appear together in it. `cd tool/data_pipeline && python3 check_facts.py` fetches every source, stores the passage that backs each fact with its link and the date checked, and exits 1 naming any fact its source no longer supports. Run it after adding a fact and before each release.

Hand-curated answer aliases live in `data/aliases.json`. Add only common or official abbreviations there, never ISO codes.

## Credits

- Country data: [mledoze/countries](https://github.com/mledoze/countries), ODbL 1.0. The attribution is in Settings, About Geotopia; derived data stays under ODbL.
- US states: names and capitals from [Wikidata](https://www.wikidata.org) (CC0); outlines from US Census Bureau cartographic boundary files, 1:500,000 (public domain); state flags from Wikimedia Commons (public domain).
- Population: World Bank, SP.POP.TOTL, 2024 (CC BY 4.0); Wikidata for Taiwan and Vatican City. Flag fame: Wikimedia pageviews API (CC0).
- Flags: [hampusborgos/country-flags](https://github.com/hampusborgos/country-flags), from Wikimedia Commons; the repo states national flags are public domain (use can still be restricted by national law).
- Facts of the day: written for the app, each checked against Wikipedia (CC BY-SA 4.0).
- Typefaces: Pixelify Sans, Silkscreen and Rubik (SIL Open Font License 1.1).

## Layout

- `lib/quiz/`: quiz engine (questions, graders, session), with no widget code
- `lib/core/`: country data and the answer matcher
- `lib/features/`: one folder per screen group
- `lib/ui/`: shared widgets
- `lib/app/theme/`: design tokens and motion, which follow `DESIGN.md`

## Releasing

1. Bump `version` in `pubspec.yaml` and `appVersion` in `lib/features/about/about_screen.dart` (a test checks they match).
2. Run `python3 tool/data_pipeline/check_facts.py` from `tool/data_pipeline`.
3. Tag and push: `git tag v0.1.0 && git push origin v0.1.0`.

`.github/workflows/release.yml` then tests, builds `Geotopia-macos.zip` and `Geotopia-windows.zip` on GitHub's Mac and Windows machines, attaches them to a GitHub release with `docs/release-notes.md` (including the first-launch steps for unsigned apps), and publishes the web app to https://tilsuomi.github.io/geoapp/. GitHub Pages must be set to deploy from GitHub Actions once (Settings, Pages, Source).

The web app works offline after one visit: `web/offline.js` is a service worker that `tool/web/stamp_offline.py` fills in after the build with the file list and a version, so each release gets its own cache.
