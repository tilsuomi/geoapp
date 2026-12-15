# Design

A pixel overworld, in the spirit of daily games like Krillion: a stepped pixel sky over every page, the real world map drawn as pixel art, chunky framed panels and buttons, and power-up gold for the Daily. It is energetic without being loud: the type people read is a clean sans, and the geography is never distorted. Every value lives in `lib/app/theme/`; the pixel kit (frames, buttons, icons, sky) lives in `lib/ui/pixel.dart`. Widgets never hard-code colours, sizes or durations.

## Type
- **Pixelify Sans** (bundled, OFL) is the display face: page titles, quiz prompts, scores and buttons. Titles get a pixel outline and drop in the frame colour (`PixelTitle`), so they read on any band of the sky. Only the Home title gets the chromatic split (coral and cyan).
- **Silkscreen** (bundled, OFL) is the HUD face: section labels, counters, timers, tab labels and level tags. Section labels are upper case.
- **Rubik** (bundled, OFL) is everything people read at length: body, option names, list rows and facts.
- Scale (pt): 44 large title (64 on Home when wide), 32 title, 24 title 2, 20 button, 17 body, 15 callout, 13 footnote, 12 legend.
- Timers and scores use tabular figures.
- Copy is sentence case and short, with no exclamation marks and no emoji.

## The pixel grid
- `Px.step` (4): corners are cut in steps (`PixelBorder`), never rounded.
- `Px.frame` (3): solid frames around panels, rows, chips and buttons.
- `Px.lift` (4): raised things sit on a hard ledge in the frame colour. A pressed `PixelButton` drops onto its ledge, a move of whole pixels.
- Spacing stays on the 4 pt grid: 4, 8, 12, 16, 24, 32, 48. Leave `Px.lift` extra below raised rows.

## Maps are pixel art, and stay true
- Every map is drawn at one canvas pixel per `Px.map` (2) logical pixels, with antialiasing off, then scaled up without smoothing (`MapView`, `OutlineImage`). Coastlines and borders step, but they are the real Natural Earth shapes.
- Panning moves the map in whole map pixels, so edges step instead of shimmering.
- The sea is bright blue with a faint white graticule. Land is sand with brown pixel borders. Land outside the quiz is a duller sand.
- Microstates get a pixel diamond to tap, and capitals get a square marker.
- Flags are never pixelated, because their details are the question. They sit in a square frame.

## Colour
- **Day:** a stepped blue sky (`Palette.sky`, top band first) fading into a pale sky page (#DDEEFF). Panels are white with navy (#062C68, the logo blue) frames. The accent is royal blue.
- **Night:** the same world under a navy sky with pixel stars. Panels are deep blue with periwinkle frames.
- **Colour laws:**
  - Green means right or known: answers, and countries filling in on your atlas.
  - Red means wrong or to review.
  - Gold (#FEC130, the logo's yellow dot) is reserved for the Daily (its gold-framed navy sign and its Play button), streaks, records and the Home title.
  - Results never rest on colour alone: a pixel tick or cross always goes with it.
- The Daily's fifteen stops show their levels: five green (easy), five blue (medium), five red (hard), the same colours as the level tags in the quiz.

## Icons
Hand-drawn 12 x 12 pixel glyphs (`PixelGlyph`) in one colour. Never Material icons or emoji.

## Layout
- Pages put the title in a pixel sky band (`TabPage`), then content up to 1160 pt wide, so wide Mac windows stay full.
- Lists of quizzes are `TileGrid`s: up to three columns on wide windows, one on phones. Study lists run in columns too.
- **Home (wide):**
  - the Daily sign beside the Continue card;
  - your atlas beside the fact of the day;
  - every quiz in three columns.
- Maps (wide) puts the study map beside the quiz list.
- Quizzes on wide windows widen to 920 pt, with bigger pictures and options two by two. Each option shows its number key.

## Motion
- Presses drop onto the ledge, and chips and rows sink slightly (snappy spring).
- One authored moment: a right map answer spreads from the country's centre to its coast, drawn as a pixel circle growing (`Timing.inkSpread`).
- A correct option pops once on the bouncy spring.
- Reduce Motion: every movement becomes a short fade or an instant change.
