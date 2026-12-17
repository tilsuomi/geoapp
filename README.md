<p align="center">
  <img src="docs/screenshots/social.png" alt="Geotopia: learn every country" width="100%">
</p>

<p align="center">
  <a href="https://tilsuomi.github.io/geoapp/"><b>▶ Play in your browser</b></a>
  &nbsp;·&nbsp;
  <a href="https://github.com/tilsuomi/geoapp/releases/latest"><b>Download for Mac or Windows</b></a>
</p>

# Geotopia

A free geography game. Learn every country: where it is on the map, its flag, its capital and its shape. A new **Daily Geotopia** of 15 questions, easy to hard, waits every day.

No account, no ads, no tracking. It works offline, and your progress stays on your device.

<p align="center">
  <img src="docs/screenshots/home.png" alt="Home: the Daily, your next quiz, your atlas and the fact of the day" width="100%">
</p>

## What's inside

- **Maps.** Find each country on a real map, or type every country you can name. Play the world or one continent, with borders or borderless.
- **Flags.** Multiple choice or typed, by continent or by family: Nordic crosses, tricolours, the EU, the G20 and more.
- **Capitals.** Type the capital, pick the country, find the capital on the map, or name them all.
- **Shapes.** Name a country from its outline alone, or match outlines to flags.
- **Games.** The Daily, plus Higher or lower: which country has more people? Which is bigger?
- **United States.** All 50 states: map, flags and capitals.
- **Your atlas.** Countries turn green as you learn them, and your mistakes come back to review.

| Find it on the map | Name the flag | The Daily |
|---|---|---|
| ![Find Belarus on a map of Europe](docs/screenshots/map.png) | ![Flag quiz with four options](docs/screenshots/flags.png) | ![Daily Geotopia: 15 questions](docs/screenshots/daily.png) |

## Play it anywhere

| | How |
|---|---|
| **Any computer** | Open **[tilsuomi.github.io/geoapp](https://tilsuomi.github.io/geoapp/)** in Chrome, Edge, Safari or Firefox. In Chrome or Edge you can also install it as an app (the install icon in the address bar). |
| **iPhone and iPad** | Open the link in Safari, tap **Share**, then **Add to Home Screen**. It opens full screen like an app and works offline after the first visit. |
| **Android** | Open the link in Chrome, then **Add to Home screen**. |
| **Mac** | Download `Geotopia-macos.zip` from [the latest release](https://github.com/tilsuomi/geoapp/releases/latest), unzip, and move Geotopia to Applications. The first time, macOS asks you to allow it in System Settings, Privacy & Security, **Open Anyway**. |
| **Windows** | Download `Geotopia-windows.zip` from [the latest release](https://github.com/tilsuomi/geoapp/releases/latest), unzip the whole folder and run `Geotopia.exe`. If SmartScreen appears, choose **More info**, then **Run anyway**. |
| **Updates** | The web app updates itself. The Mac and Windows apps say on Home when a new version is out; download it and replace the old app, and your progress stays. Every version is kept on the [releases page](https://github.com/tilsuomi/geoapp/releases). |

<p align="center">
  <img src="docs/screenshots/phone.png" alt="Geotopia on a phone" width="30%">
  &nbsp;
  <img src="docs/screenshots/phone-map.png" alt="Map quiz on a phone" width="30%">
  &nbsp;
  <img src="docs/screenshots/dark.png" alt="Night mode" width="100%">
</p>

## Privacy

Geotopia collects nothing: no accounts, analytics, ads or cookies. Results and settings are saved only on your device, and **Settings, Your data, Erase all progress** deletes them. Read the full [privacy policy](https://tilsuomi.github.io/geoapp/privacy.html) and [terms](https://tilsuomi.github.io/geoapp/terms.html).

---

## For developers

Built with Flutter for macOS, Windows, iOS and the web. The design system is in `DESIGN.md`, the product brief in `PRODUCT.md`, and the build plan in `docs/PLAN.md`.

### Run

```bash
flutter run -d macos
```

`-d windows` on Windows; an iOS simulator or device from Xcode's device list. `flutter run -d chrome` also works for quick checks.

```bash
flutter test
```

### Data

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

### Credits

- Country data: [mledoze/countries](https://github.com/mledoze/countries), ODbL 1.0. The attribution is in Settings, About Geotopia; derived data stays under ODbL.
- US states: names and capitals from [Wikidata](https://www.wikidata.org) (CC0); outlines from US Census Bureau cartographic boundary files, 1:500,000 (public domain); state flags from Wikimedia Commons (public domain).
- Population: World Bank, SP.POP.TOTL, 2024 (CC BY 4.0); Wikidata for Taiwan and Vatican City. Flag fame: Wikimedia pageviews API (CC0).
- Flags: [hampusborgos/country-flags](https://github.com/hampusborgos/country-flags), from Wikimedia Commons; the repo states national flags are public domain (use can still be restricted by national law).
- Facts of the day: written for the app, each checked against Wikipedia (CC BY-SA 4.0).
- Typefaces: Bungee, Chakra Petch and Rubik (SIL Open Font License 1.1).

### Layout

- `lib/quiz/`: quiz engine (questions, graders, session), with no widget code
- `lib/core/`: country data and the answer matcher
- `lib/features/`: one folder per screen group
- `lib/ui/`: shared widgets
- `lib/app/theme/`: design tokens and motion, which follow `DESIGN.md`

### Releasing

1. Bump `version` in `pubspec.yaml` and `appVersion` in `lib/features/about/about_screen.dart` (a test checks they match).
2. Run `python3 tool/data_pipeline/check_facts.py` from `tool/data_pipeline`.
3. Rewrite `docs/release-notes.md` for the new version. Small updates bump the last number (1.0.3, 1.0.4).
4. Commit and push to main, then tag and release: `git tag v1.0.3 && git push origin v1.0.3 && gh workflow run release.yml --ref main -f tag=v1.0.3`.
5. Build the Mac zip and add it: `flutter build macos --release`, then `ditto -c -k --sequesterRsrc --keepParent build/macos/Build/Products/Release/Geotopia.app Geotopia-macos.zip` and `gh release upload v1.0.3 Geotopia-macos.zip`.

`.github/workflows/release.yml` tests, builds `Geotopia-windows.zip`, attaches it to a GitHub release titled "Geotopia 1.0.3" with `docs/release-notes.md` (including the first-launch steps for unsigned apps), and publishes the web app to https://tilsuomi.github.io/geoapp/. GitHub's Mac machines never became available, so the Mac zip is built locally. Every release is kept. GitHub Pages must be set to deploy from GitHub Actions once (Settings, Pages, Source).

The web app works offline after one visit: `web/offline.js` is a service worker that `tool/web/stamp_offline.py` fills in after the build with the file list and a version, so each release gets its own cache.
