# Geography Quiz App: Build Plan

## Context

The working directory is empty, so this is a greenfield build. The goal is one app for learning geography and quizzing yourself on it. It covers map quizzes, capitals and flags, with a deferred mode where you draw a flag and an AI grades it. It ships to Windows, iOS and macOS. It must feel Apple-grade: disciplined typography, smooth 60/120 Hz motion. This plan picks the stack and fixes the data and architecture decisions. It orders the work so each phase ships something usable.

---

## 0. Skills and plugins to add

Already installed: ponytail (scope discipline), caveman (terse output), apple-design (HIG review), impeccable (design system, critique, motion review agents).

| Add | Gap it fills | Overlap | Confidence |
|---|---|---|---|
| **Dart and Flutter MCP server** (ships in the Dart SDK 3.9+, run with `dart mcp-server`, register in `.mcp.json`) | Flutter tooling: analyzer errors, hot reload, widget-tree inspection, runtime errors, pub.dev search | None | High: an official Dart team tool |
| **Context7 MCP** (Upstash) | Current package API docs (go_router, drift, vector_graphics). Flutter APIs change faster than model training. | None | High that it exists. Medium on its Flutter coverage. |
| **claude-api skill** (already built in here; nothing to install) | Model choice, vision input and prompt caching for the Phase 7 AI grader | None | High |

Install commands (run on your own machine, from the project folder; requires Flutter installed so `dart --version` reports 3.9+):

```bash
claude mcp add --transport stdio --scope project dart -- dart mcp-server
```

```bash
claude mcp add --transport http --scope project context7 https://mcp.context7.com/mcp
```

`--scope project` writes `.mcp.json` into the repo, which is shared via git. Use `--scope user` to keep it local to you. Check with `claude mcp list`.

Not recommended:
- **frontend-design** (Anthropic plugin): overlaps almost fully with impeccable.
- Any "Flutter skill" from third-party marketplaces: I cannot verify one that is current and maintained, so I am not naming any.
- Testing plugins: tests are out of scope for v1.

Use the installed tools at these points:
- **impeccable**: write DESIGN.md before any UI (Phase 1). Run `impeccable-motion-reviewer` in Phase 5.
- **apple-design**: review the UI at the end of every UI phase.
- **ponytail-review**: review each phase diff before merging.

---

## 1. Tech stack: Flutter (Dart), one codebase

**Choice: Flutter 3.x (stable), with the Impeller renderer.**

Why it fits the three targets and the smoothness requirement:
- **One renderer on every platform.** Flutter draws every pixel itself. The map, the springs and the typography therefore look and behave the same on Windows, macOS and iOS. Cross-platform design consistency (a stated risk) largely solves itself.
- **Map performance.** `CustomPainter` with cached `ui.Path` objects and a canvas matrix transform can draw about 250 country polygons at 120 Hz. No WebView and no JS bridge sit in the hot path.
- **120 Hz.** Impeller is the default on iOS. It precompiles shaders, so there is no first-run jank. ProMotion needs one Info.plist key (see §6).
- **Windows is first-class.** Desktop support is stable.

Rejected:
- **SwiftUI + WinUI**: two codebases.
- **React Native**: Windows and macOS support is maintained by Microsoft outside core; map drawing would go through Skia or SVG libraries.
- **Tauri / Electron**: WebView map performance and native feel on iOS are weaker.
- **.NET MAUI**: weak animation story.

**Where Flutter compromises native feel (state this plainly):**
1. Flutter has no real UIKit or AppKit controls. Cupertino widgets are re-creations. There is no system Liquid Glass material, so you fake it with `BackdropFilter`, which is costly (see §6). Context menus, the text-selection loupe and macOS menu-bar behaviour feel slightly off.
2. **Fonts.** SF Pro's licence allows it on Apple platforms only. Use the system font on Apple platforms and **Inter** (OFL) on Windows. Typography is then close across platforms, but not identical. That is the trade-off.
3. **Windows rendering.** Impeller on Windows may still be in preview when you start. On Skia, shader-compile jank on the first animation is possible. Run Windows on whichever renderer `flutter run` defaults to, and profile it.
4. **App size.** Expect about 15–25 MB above a native app.

**Packages (keep this list short):**
- `go_router`: tabs and routes (`StatefulShellRoute`).
- `vector_graphics` + `vector_graphics_compiler`: flags, with SVGs compiled at build time so there is no SVG parsing at runtime.
- `shared_preferences`: progress (quiz history as JSON). Chosen over drift in Phase 5: a few hundred records need no SQL, and drift on web needs a sqlite wasm and worker setup.
- `path_provider`
- No state-management library. Plain `ChangeNotifier`/`ValueNotifier` controllers with constructor-injected repositories are enough. They stay testable. Add Riverpod only if wiring becomes painful.

**Distribution trade-offs** (still undecided, so here is a recommendation):

| Platform | Option | Trade-off |
|---|---|---|
| iOS | App Store (TestFlight for betas) | The only practical route. Needs the Apple Developer Program ($99/yr). |
| macOS | Notarized DMG on GitHub Releases | The same $99 membership covers Developer ID signing and notarization. Without them, Gatekeeper blocks the app. No sandbox needed. |
| macOS | Mac App Store | Discoverable, but sandboxed, with review delays. Add it later if wanted. |
| Windows | Microsoft Store (MSIX) | The Store signs the package, so there are no SmartScreen warnings. Individual developer registration has been free recently; check the current terms. |
| Windows | GitHub Releases (MSIX/EXE) | Unsigned builds trigger SmartScreen "unknown publisher" warnings. A code-signing certificate costs about $100–300/yr. |

**Decided: free distribution first, paid stores later.**

1. **Free Windows and Mac downloads on GitHub Releases.**
   - A GitHub Actions workflow builds both on GitHub's own Windows and macOS machines. These runners are free for public repos.
   - It runs when a version tag such as `v0.2.0` is pushed and attaches `geoapp-windows.zip` and `geoapp-macos.zip` to the release.
   - The builds are unsigned, so first launch shows a warning:
     - **Windows:** SmartScreen shows "Windows protected your PC"; the user clicks "More info", then "Run anyway".
     - **Mac:** the first open is blocked; the user goes to System Settings, then Privacy & Security, then "Open Anyway". This is a real barrier for non-technical users.
   - The release notes must carry these steps.
2. **Free offline phone app: an installable web app on GitHub Pages.**
   - A GitHub Actions workflow deploys `flutter build web` to GitHub Pages on each release.
   - On iPhone: Safari, then Share, then "Add to Home Screen". It gets an icon and opens full screen.
   - Offline use needs every asset cached on the device.
     - Check at the start of P6 whether current Flutter still ships a working offline service worker.
     - If it does not, add a small hand-written one that caches the build output.
     - Test in airplane mode.
   - **Trade-off:** less smooth than native. Mobile Safari often caps web animation at 60 Hz, startup is slower, and the map phases will show it most. Quizzes stay fine.
   - Web build flags: `--no-web-resources-cdn`, so CanvasKit is bundled and works offline, and `--base-href /geoapp/` for the Pages URL.
3. **Later, if the app is worth it: the $99/yr Apple Developer Program.**
   - It covers a signed, notarized Mac DMG with no warnings, the iOS App Store and TestFlight.
   - Windows signing: the Microsoft Store (check current fees) or a code-signing certificate.
   - The same Actions workflows gain a signing step, with the certificates stored as GitHub secrets.

The free-tier choices change nothing in the app's code.

---

## 2. Data sources and strategy

All data is **bundled offline** and produced by a build-time pipeline (`tool/data_pipeline/`, Node + mapshaper). The app never parses GeoJSON at runtime.

| Data | Source | Licence | Notes |
|---|---|---|---|
| Borders | **Natural Earth Admin 0**: 1:50m for most countries, 1:10m for microstates and small islands | Public domain | 1:110m drops microstates. Simplify per country with mapshaper and `keep-shapes` so small islands survive. |
| Names, ISO codes, region, subregion, capitals, capital lat/lng | **mledoze/countries** (`countries.json`) | ODbL | Requires attribution in the About screen. Use its `region`/`subregion` fields for the filters. |
| Flags | **hampusborgos/country-flags** (Wikipedia-derived SVGs at **true aspect ratios**) | Mostly public domain; check the repo's licence file | Do **not** use lipis/flag-icons. Its flags are cropped to 4:3 and 1:1, which distorts Nepal, Qatar and Switzerland. Flag shape is quiz information. |
| Aliases | Hand-curated `data/aliases.yaml` | Yours | See below. |

**Country set (a real trade-off):** default to the 193 UN members, plus Vatican, Palestine, Kosovo and Taiwan, each tagged `status: observer|partial`. Add a setting "Include partially recognized states" that is on by default. Territories (Greenland, Puerto Rico and others) stay off by default and get their own toggle in a later phase. In click-mode, render territories in a muted "not in quiz" colour so the map does not look broken.

**Pipeline output** (`assets/data/`):
- `countries.json`: id (ISO alpha-3), names, region, subregion, capitals (a list, for multi-capital countries), capital coordinates, flag asset key, groups.
- `geo/<region>.bin`: polygons **pre-projected** per region. Use Equal Earth for the world and Lambert azimuthal equal-area centred on each continent. Store Float32 x/y rings plus a bounding box and a label point per country. The app does zero projection math at runtime.
- `flags/*.svg.vec`: SVGs compiled by `vector_graphics_compiler`.

**Groupings for filters:** continent and subregion come from mledoze. Curated groups go in `data/groups.yaml`: EU, Commonwealth, G20, island nations, landlocked, "Nordic cross", "tricolours", "has red/white/blue". The flag-design groups are the "other groupings" that make the flag mode deep.

**Answer matching (the core of the "type all" modes):**

1. **Normalize** the input and every alias the same way:
   - lowercase;
   - strip diacritics (NFD, then drop combining marks);
   - `&` becomes `and`; `st`/`st.` becomes `saint`;
   - drop a leading `the `;
   - remove punctuation, hyphens and spaces.
   So "Côte d'Ivoire" becomes `cotedivoire`, and "Guinea-Bissau" becomes `guineabissau`.
2. **Alias sources**, as an explicit allowlist:
   - mledoze common and official names;
   - **curated** abbreviations and alternate names in `aliases.yaml`. Examples: `DRC`, `DR Congo`, `Congo-Kinshasa`, `UAE`, `UK`, `Great Britain`, `USA`, `US`, `America`, `CAR`, `PNG`, `Ivory Coast`, `Czechia`/`Czech Republic`, `Eswatini`/`Swaziland`, `Burma`, `East Timor`.
   - Do **not** import mledoze `altSpellings` wholesale. It contains ISO codes like `CD` and `BA`, which are the "arbitrary or obscure" answers the spec rejects. The curated file is the only gate for abbreviations.
3. **Lookup:** build a `Map<String normalizedAlias, CountryId>` per quiz. A hit is O(1) on every keystroke.
4. **Auto-submit rule, and the conflict it creates.** "Submit the moment a complete valid name is typed" breaks on prefix pairs. Examples: `Niger`/`Nigeria`, `Guinea`/`Guinea-Bissau`/`Equatorial Guinea`, `Dominica`/`Dominican Republic`, `Sudan`/`South Sudan` (not a prefix pair, but confusable), `Congo`/`Congo DR`.
   - **Resolution:** submit instantly, **unless** the match is a strict prefix of another *still-unanswered* alias in this quiz. In that case, submit after 600 ms of no typing, or immediately on Enter.
   - Once the longer country is answered, the shorter one submits instantly again.
   - Trade-off: about 0.6 s of delay on roughly 6 names, in exchange for never eating a keystroke. Precompute the prefix set per quiz.
5. **Feedback:**
   - A valid country that is not in this region gets a brief inline hint ("Not in Africa").
   - An already-answered country gets a soft shake.
   - There is no fuzzy or typo matching. The spec wants exact recall, and fuzzy matching would accept "Austria" for "Australia".
6. **Capitals** use the same matcher with a separate alias set:
   - `Kyiv`/`Kiev`, `Washington`/`Washington DC`, `Naypyidaw`/`Nay Pyi Taw`.
   - Multi-capital countries accept any official capital: South Africa (Pretoria, Cape Town, Bloemfontein), Bolivia (Sucre, La Paz).

Exception to "no tests in v1": `answer_matcher.dart` is pure, subtle logic. Give it one small test file from day one (normalization, the prefix rule, DRC/UAE). It is cheap and catches the bugs users notice most.

---

## 3. Architecture and project structure

The quiz engine is **pure Dart with no Flutter imports**. Every mode is a combination of three interfaces:

```
Prompt       what is shown      CountryNamePrompt, FlagPrompt, CapitalPrompt, RegionPrompt (type-all)
AnswerInput  how user answers   MapTapInput, TextInput, ChoiceInput, [DrawingInput: later]
Grader       how it's judged    Future<GradeResult> grade(Question q, Answer a)
                                ExactIdGrader, AliasGrader, [AiFlagGrader: later]
```

`GradeResult { double score (0..1); bool correct; String? feedback; }`

**Grading is async and scored 0..1 from day one**, even though v1 graders are synchronous and binary. That is what makes the drawing feature a drop-in:
- a new `AnswerInput` (a canvas that emits strokes and a PNG);
- a new `Grader` (an HTTP call);
- a new `ModeSpec` entry.
The session, scoring, results screen and navigation stay untouched.

`ModeSpec` is a const registry, the single list the home screen and the tabs read:
`ModeSpec(id, title, tab, prompt, input, grader, filters, isAvailable)`

```
geo_quiz/
  tool/data_pipeline/          # node + mapshaper; run manually, outputs committed
    build_geo.mjs  build_countries.mjs
  data/                        # hand-curated sources of truth
    aliases.yaml  capital_aliases.yaml  groups.yaml  country_set.yaml
  assets/data/                 # generated, committed
    countries.json  geo/*.bin  flags/*.vec
  lib/
    main.dart
    app/
      app.dart  router.dart
      theme/tokens.dart        # type scale, spacing, colours, radii: from DESIGN.md
      theme/motion.dart        # spring presets, durations
    core/
      data/country_repository.dart   geo_repository.dart (binary to ui.Path cache)
      text/normalize.dart  answer_matcher.dart
    quiz/                      # pure Dart engine
      mode_spec.dart  question.dart  prompt.dart  answer.dart
      grader.dart  quiz_session.dart (state machine: idle, asking, graded, done)
    features/
      home/  maps/ (map_view.dart, map_painter.dart, hit_tester.dart)
      flags/  capitals/  results/  settings/
      draw/                    # Phase 7, empty until then
    ui/                        # shared widgets: PressableScale, SegmentedFilter, QuizTextField
  test/                        # answer_matcher_test.dart now; more later
```

**AI flag grading (Phase 7) plugs in as:**
- **Client:** `features/draw/drawing_canvas.dart` (stroke capture, a fixed palette of the colours flags actually use, a fill bucket) and `AiFlagGrader`. It POSTs the PNG and the country id.
- **Server:** a small proxy, for example a Cloudflare Worker. **The API key must never ship in the app binary.** The proxy holds the key, rate-limits per install, and calls a vision model. Its prompt carries the reference flag and the drawing, plus a rubric: colours, layout, emblem presence, proportions. It returns `{score, feedback}` as JSON.
- **Cheap local pre-score:** compare a downsampled colour grid with the reference flag. Use it as an offline fallback, and to save API calls on blank or near-perfect drawings.
- Use the claude-api skill at this point for model choice and prompt caching. The reference flag images and the rubric are cacheable.

---

## 4. Navigation and screen structure

- **iOS:** a bottom tab bar. **macOS/Windows:** a sidebar with the same destinations (a `NavigationRail`-style custom sidebar). Both come from one `StatefulShellRoute`. Each tab keeps its own stack.
- **Tabs:** Home · Maps · Flags · Capitals · (Stats, Phase 5).
- **Home:** one large "Continue" card (the last mode, resumes its filters). Under it are three mode rows (Maps / Flags / Capitals), each showing one-line progress. There is no grid of 12 identical cards.
- **Maps tab:**
  - a region picker (World + 6 continents + subregions);
  - two modes: **Find on map** and **Name them all**.
- **Flags tab:**
  - filter chips: continent, subregion, curated groups;
  - modes: **Multiple choice** (4 options; distractors drawn from the same subregion or flag-design group so they are hard) and **Type the country**;
  - "Draw the flag" appears in Phase 7 as a disabled row before then, or is hidden. Recommendation: hide it.
- **Capitals tab:**
  - **Country to type the capital**;
  - **Capital to pick the country** (multiple choice);
  - **Find the capital on the map** (tap the capital dot; reuses the map view with point targets);
  - **Name all capitals in a region** (the list of countries fills in as you type).
  - Not included: "type all capitals with no country list". It is an unfair prompt.
- **Quiz screen:** a full-screen route pushed above the shell; the tab bar hides. It has a timer, a progress count, the prompt and the input.
- **Results:** a sheet on iOS and a centred panel on desktop. It shows score, time, missed items, and Retry / Review on map.
- **Settings** (done, Phase 5, opened from the gear on Home or the sidebar): appearance (system, light, dark), reduce motion, UN member states only. Later: territories, sound, account sign-in (P8).

---

## 5. Phased build order

Each phase ends with something runnable. Run **ponytail-review** on every phase diff, and run **apple-design** review on every phase that changes UI.

| Phase | Ships | Notes |
|---|---|---|
| **P0 Setup** (½ day) | `flutter create`, the data pipeline, the generated assets, `normalize` + `answer_matcher` with tests | Install the Dart MCP server first. |
| **P1 Flags MVP** (smallest shippable) | Home shell + tabs; flags multiple choice and typed; continent filter; results screen | Needs no map, so it is the fastest end-to-end slice. **Run impeccable first to write DESIGN.md**, then encode it in `tokens.dart`/`motion.dart`. |
| **P2 Map: find on map** | Binary geometry loader, `MapPainter`, pan/zoom, hit testing, one continent, then all | Profile on a real 120 Hz device before adding features. |
| **P3 Map: name them all** | Type-all mode with the prefix-delay rule; filled countries animate in | Reuses the matcher. |
| **P4 Capitals** | All four capital modes | Mostly ModeSpec entries plus capital-dot rendering. |
| **P5 Polish and progress** | Stats saved on device, Stats tab (done). Cartographic visual pass (started): paper-atlas palette, Newsreader display serif, atlas plate behind each tab, graticule on maps, ink-spread fill for correct map answers, sliding sidebar highlight, tab fade. Curated flag groups (done: `assets/data/groups.json`, plus Landlocked from the data) and a results map of missed countries (done). Still to do: dark-mode review on device; the user's reference video (see “Reference video checklist” below); and more visual appeal: a paper grain texture on the background, a compass or scale-bar detail on Home, a region picker drawn as a small map instead of chips, and missed microstates drawn as circles on the results map. | Run **impeccable** (polish, animate with motion capture) and an **apple-design** review on each step. |
| **P5b Pixel overworld** | The visual identity is replaced with a pixel overworld (done): a stepped pixel sky behind every page title, maps and shape outlines drawn as true pixel art from the real outlines, framed pixel panels, buttons and switches, hand-drawn pixel icons, Pixelify Sans, Silkscreen and Rubik, gold reserved for the Daily, and wide layouts that fill a Mac window. See DESIGN.md. | Screenshots at Mac and phone sizes, light and dark. |
| **P6 Distribution** | App icon and name, About/credits screen (ODbL attribution), GitHub Actions release workflow (Windows + macOS zips on Releases), installable web app on GitHub Pages with offline caching | Free tier first (see §1). Paid signing, notarization and store listings come later, only if the $99 Apple membership is bought. |
| **P7 Draw the flag** | Drawing canvas, proxy, AI grader | Use the claude-api skill. |
| **P8 Accounts and sync** | Sign in with Apple and with Google; stats, best scores and settings sync across devices. Until then everything stays on the device (`StatsStore`, `AppSettings` in shared_preferences, already shaped as JSON records so they can upload as-is). | Needs a backend: Firebase Auth + Firestore or Supabase, both with free tiers. Sign in with Apple in a native iOS/macOS build needs the paid Apple Developer membership; on the web app it works through the backend's OAuth. Merge rule on first sign-in: keep the union of local and cloud records. |

---

## 6. Design and motion

**Design choices that separate this from generic AI-looking UI** (write them into DESIGN.md):
- **Type scale:** a fixed scale of 34 / 28 / 22 / 17 / 15 / 13 pt.
  - At most two weights per screen (Regular + Semibold).
  - Tight negative tracking on large titles (about −0.4 pt at 34 pt).
  - **Tabular figures** for the timer and scores, so digits do not jitter.
- **Spacing:** a 4 pt grid; the only steps are 4/8/12/16/24/32/48. Content is left-aligned and does not centre everything.
- **Colour:**
  - one accent (a deep blue), plus a correct green and a wrong red;
  - neutral greys with a slight warm cast;
  - **no gradients and no purple/indigo default**;
  - the map: land in a warm light grey, water near-white, hairline borders, answered countries filled with the accent at 80%.
- **Surfaces:** prefer hairline (0.5 px) separators and grouped lists to shadowed cards. Use one radius family (10/14/20). Shadows only on floating elements (results sheet).
- **Restraint:**
  - no emoji in UI copy;
  - no icon next to every label;
  - no "🎉 Great job!" confetti; the results screen states the number big and lets it be;
  - the flag itself is the hero of the flag mode: large, true aspect ratio, a 1 px inner border so white flags (Japan) read on white.
- **Copy:** short and sentence case. "Name every country in Africa", not "Start Your Africa Challenge!".

**Motion (shared, in `theme/motion.dart`):**
- Springs via `SpringDescription.withDampingRatio`, using Apple-like presets:
  - **snappy:** response about 0.30 s, damping 0.9 (buttons, chips);
  - **smooth:** response about 0.45 s, damping 1.0 (route transitions);
  - **bouncy:** response about 0.5 s, damping 0.75 (correct-answer pop, used sparingly).
- Animate only **transform (translate/scale) and opacity**. Never animate layout, size, padding or blur radius per frame.
- **The "motion-blur feel" trade-off:** real per-frame motion blur (`ImageFilter.blur` on a moving layer) costs a full-screen `saveLayer` and drops frames on a 120 Hz map.
  - Fake it instead: on route push, the incoming content travels a short distance with a fast spring plus a 0 to 1 opacity fade. The outgoing content scales to 0.96 and fades.
  - At high velocity the eye reads that as blur.
  - On non-map screens (Home, results) a brief 0 to 6 px blur on the outgoing layer during the first 120 ms is acceptable. **Disable it on any route that contains the map.**
- Respect reduce-motion (`MediaQuery.disableAnimations`): switch to crossfades.

**Per platform:**
- **iOS:**
  - Impeller/Metal.
  - Add `CADisableMinimumFrameDurationOnPhone = true` to Info.plist, or ProMotion iPhones cap at 60 Hz.
  - Use the iOS-style swipe-back gesture via `CupertinoPageTransitionsBuilder`, with the custom spring transition elsewhere.
- **macOS:**
  - Impeller/Metal; ProMotion MacBooks run up to 120 Hz.
  - Pointer hover states (subtle scale 1.0 to 1.02, a background tint).
  - Trackpad: pinch-zoom and two-finger pan on the map through `PointerPanZoomUpdateEvent`. Scroll-wheel zoom uses ctrl/cmd + scroll.
  - Window: a transparent title bar and a sidebar with a light translucent tint. Use a **static** blur behind the sidebar, not an animated one.
- **Windows:**
  - Skia or Impeller depending on the Flutter version. Profile with `flutter run --profile`.
  - Most Windows displays are 60 Hz; high-refresh panels work through vsync.
  - Avoid `BackdropFilter` entirely on Windows (fake Mica with a solid tinted surface).
  - Mouse wheel zoom on the map. Show keyboard focus rings: Windows users tab around.

**Holding frame rate on map views:**
- **Build the `ui.Path` for every country once** at load. Pan and zoom only change one `Matrix4` applied with `canvas.transform`. There is no re-projection and no path rebuild per frame.
- Wrap the map in a `RepaintBoundary`. Colour state lives in a `ValueNotifier<Map<id,Color>>` that the painter listens to (`CustomPainter(repaint:)`), so widget rebuilds never touch the map.
- Scale stroke width by `1/zoom` so borders stay hairline.
- Draw labels and markers in a separate layer above the map.
- If profiling shows jank on low-end Windows machines, use **LOD**: draw the more simplified geometry while a gesture is active and swap to full detail on gesture end.
- Avoid on the map: `BackdropFilter`, `Opacity` widgets (use colour alpha), `saveLayer`, shadows on polygons, and `ClipPath` with antialias on large paths.

---

## 7. Main technical risks and mitigations

| Risk | Mitigation |
|---|---|
| **Map rendering performance** | Pre-projected binary geometry, cached paths, matrix-only pan/zoom, RepaintBoundary, LOD fallback. **Profile at the end of P2 on a 120 Hz iPhone and a mid-range Windows laptop before building on top of it.** |
| **Hit-testing small countries** (Vatican, Monaco, Singapore, Caribbean and Pacific islands) | (1) Point-in-polygon after inverse-transforming the tap. A bbox prefilter keeps it fast: about 250 countries need no R-tree. (2) If no polygon contains the tap, accept the **nearest country within 12 pt of screen distance**. (3) Countries whose on-screen area is under about 15 pt² also get a **circle target** (radius 8 pt, at the label point), drawn as a subtle ring so users know where to tap. (4) Pinch-zoom is always available, and the circle shrinks away once the real shape is big enough. The trade-off: tolerance can pick the wrong neighbour in dense areas (the Balkans, the Lesser Antilles), so tolerance applies only when the tap misses every polygon. |
| **Cross-platform design consistency** | Flutter renders everything, so the remaining differences are font, input (touch versus pointer) and window chrome. All visual values live only in `tokens.dart`, generated from DESIGN.md. Platform branches live only in `app/platform.dart` (fonts, nav shell, hover, blur). Screenshot all three platforms at the end of each UI phase and run apple-design on them. |
| **Alias edge cases** (the prefix trap, political names) | The prefix-delay rule, the curated allowlist and the matcher test file. Political naming (Macedonia/North Macedonia, Swaziland/Eswatini) is accepted as an alias but always *displayed* by the current official short name. |
| **Data licensing** | Natural Earth is public domain. mledoze is ODbL: put an attribution on the About screen and keep derived data under ODbL. Check the flag repo's licence in P0. |
| **AI grading cost and key safety** (P7) | A server-side proxy only, rate limits, a local pre-score to skip obvious cases, and caching of the prompt prefix. |

---

## Verification

- **P0:** `dart test test/answer_matcher_test.dart` passes. It covers DRC, UAE, Côte d'Ivoire, the Niger/Nigeria delay, and rejection of `CD`.
- **P1:** `flutter run -d macos`, `-d windows` and an iOS simulator: complete a 10-flag quiz in both modes with a continent filter, and reach the results screen.
- **P2/P3:**
  - `flutter run --profile`, then check the DevTools performance overlay while panning and zooming the World map: no frames over 8.3 ms at 120 Hz on an iPhone with ProMotion, and none over 16.7 ms on Windows.
  - Tap Vatican, Monaco, Singapore, Tuvalu and Grenada at default zoom: each registers correctly.
  - Type all of Africa; "Niger" does not swallow "Nigeria".
- **Each UI phase:** screenshots on all three platforms, an apple-design review, and ponytail-review of the diff.
- **P5:** the impeccable-motion-reviewer pass; with reduce-motion on, every transition is a crossfade.

---

*Not decided or not checked:* current Impeller-on-Windows status and Microsoft Store fee terms (both change often, so check them at P0 and P6); the exact licence of the flag SVG repo; the vision-model choice for P7 (defer to the claude-api skill then).

## Reference video checklist

The reference video (https://www.tiktok.com/t/ZPFFkYFub/, "20 features to tell Claude to add to your website") lists website features. What each means for this app:

| # | Feature | Status |
|---|---|---|
| 1 | Site search | Done: search in the Flags and Capitals study lists (accents and punctuation ignored). |
| 2 | Dark mode toggle | Done: Settings, Appearance. |
| 3 | Contact button | Later, in the About screen (P6): a feedback link. |
| 4 | Loading animations | Not needed now: data loads before the first frame in well under a second. Revisit if P8 sync adds network waits. |
| 5 | Sticky headers | Later: collapse the large tab title into a small bar on scroll, iOS style. |
| 6 | Cookie banner | Not applicable: no cookies or tracking. |
| 7 | Hover states | Done: every pressable tints on hover; map countries already highlight. |
| 8 | Progress bars | Done in quizzes. Later: per-region mastery on the Maps and Flags tabs. |
| 9 | Password toggle | With P8 sign-in only if email login is added; Apple and Google sign-in need none. |
| 10 | Mobile menus | Done: bottom tab bar on narrow windows. |
| 11 | Copy buttons | Not applicable. |
| 12 | FAQ section | Later, in About (P6): how answers are matched, which names count. |
| 13 | Back to top | Done: tapping the tab you are on scrolls it to the top. |
| 14 | Confirm modals | Done: before resetting stats and before leaving a quiz in progress. |
| 15 | Updated dates | Done: Stats shows when each quiz was last played. |
| 16 | Print stylesheet | Not applicable. |
| 17 | Skip to content | Covered by keyboard focus order and focus rings; no page chrome to skip. |
| 18 | UTM tracking | Not applicable: no analytics. |
| 19 | Error state | Done: a clear screen with Try again if the bundled data fails to load; quiz input errors were already shown inline. |
| 20 | Success state | Done: results screen, "New best". |

## Design review, December 2026

An `/impeccable critique` of the whole app scored 27/40 (snapshot in `.impeccable/critique/`). Fixed in the pass that followed:
- Home starts first-time players on one quiz ("Start here") and shows **Your atlas**: the world shaded by what you know per skill (Maps, Flags, Capitals). Stats adds known / total per continent; reset moved to the bottom.
- Answers carry a ✓ or ✗ as well as colour, and are read out by VoiceOver/TalkBack.
- Typed answers forgive one typo on names of five letters or more, unless two countries are that close ("Sambia"), and say "Close enough".
- Flag and capital quizzes: prompt and answers grouped, "Which country is this?", a count in the header, the atlas behind. Every quiz header now shares the progress line.
- Flag groups sit behind one "Groups" chip. Dark map contrast raised, lighter green for named countries, Cmd+1–5 switch tabs, arrow keys step through country names on study maps, wording per device (Enter or Done).

## United States section (December 2026)

Opened from Home ("United States") or the sidebar. The 50 states (no DC or territories) in the four Census regions, with every quiz the world has: find on map, name them all, state flags (multiple choice, typed) and state capitals (typed, multiple choice, find on map, name them all), plus a study map and a list of every flag and capital. States reuse the country model through `Atlas` (`lib/core/data/atlas.dart`); results and Continue remember which atlas they belong to. Later: a US view in "Your atlas", DC and the territories as an option.

## Variants, games and facts (December 2026)

- **Borders off** for every map quiz (find on map, find the flag, name them all, capitals on the map), world and US. A setting on the Maps tab and the US page; the preview map shows it. With borders off, each country gets a hairline in its own land colour so neighbours merge into one landmass, and hovering no longer outlines countries.
- **Map detail**: US states now come from the Census 1:500,000 files (about six times the points of before when zoomed in).
- **Flag difficulty**: easy asks the best-known 40% of the region's flags with options from elsewhere in the world; medium (the default, and every result saved before this) asks all of them with options from the same subregion; hard asks the least-known half with look-alike options. "Known" is Wikipedia views of the flag's article; "look-alike" is pixel distance between the flags, mirrored too.
- **New modes**: find a flag's country on the map; four shape modes (name the shape, type the shape, pick the shape's flag, pick a name's shape), which skip places under 1,000 km²; a 20-question mixed quiz; and two streak games, higher or lower by population and by area (`lib/quiz/comparison.dart`: one entry per comparison).
- **High scores and leaderboards**: every result is kept per variant (mode, region, atlas, difficulty, borders: `QuizKey`). Results show this device's five best runs with the new one highlighted; Stats lists high scores and opens each board. `Leaderboard` (`lib/core/data/leaderboard.dart`) is the seam for Phase 8: an online board implements the same two calls, keyed by `QuizKey.boardId`.
- **Fact of the day** on Home, computed from the data (rankings, neighbours, landlocked countries, capitals, look-alike flags), the same on every device for a given day.

## Daily Geotopia

Fifteen questions a day, the same for everyone: five easy, five medium, five hard (by how well known the country is), each level one flag, capital, shape-to-name, shape-to-flag and name-to-shape question. Built from the date with mulberry32, so a server can rebuild and check any day's quiz. Opening it is the one try; leaving early saves what was answered. Each day is its own board (`world/daily/<date>`). With accounts (Phase 8), the one try becomes per account, enforced by the server, and today's leaderboard shows everyone.

## Release preparation (December 2026)

Done for P6: name and icon; About screen with sources and licences (Settings, About Geotopia); CI on every push; a release workflow on version tags that builds the Mac and Windows zips, attaches them to a GitHub release and deploys the web app to GitHub Pages; offline support for the web app through a hand-written service worker, since Flutter's own is deprecated and only unregisters itself (tested: after one visit, a quiz loads with the network off). Facts of the day moved to `assets/data/facts.json`, each with a Wikipedia source checked by `tool/data_pipeline/check_facts.py`.

Still to do by hand: enable GitHub Pages (source: GitHub Actions); push the first tag; open both downloads on a clean Mac and a Windows PC; test the web app on an iPhone in airplane mode.
