# Geography

A geography learning and quiz app for iOS, macOS and Windows, built with Flutter.

Current state: Phase 1 of the build plan (`docs/PLAN.md`). The flags quiz (multiple choice and typed, filterable by continent) and a study grid are in. Maps and capitals come next.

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

Hand-curated answer aliases live in `data/aliases.json`. Add only common or official abbreviations there, never ISO codes.

## Credits

- Country data: [mledoze/countries](https://github.com/mledoze/countries), ODbL. Attribution must appear in the app's About screen before release.
- Flags: [hampusborgos/country-flags](https://github.com/hampusborgos/country-flags), derived from Wikimedia Commons. Confirm the licence of each flag before release.

## Layout

- `lib/quiz/`: quiz engine (questions, graders, session), with no widget code
- `lib/core/`: country data and the answer matcher
- `lib/features/`: one folder per screen group
- `lib/ui/`: shared widgets
- `lib/app/theme/`: design tokens and motion, which follow `DESIGN.md`
