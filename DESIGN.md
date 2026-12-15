# Design

An arcade overworld, in the spirit of daily games like Krillion: a stepped pixel sky over every page, chunky framed panels and buttons, arcade marquee type, and power-up gold for the Daily. It is energetic without being loud. Type is never pixelated, and the map stays at full detail: the game look lives in the frame around the geography, never in the geography itself. Every value lives in `lib/app/theme/`; the pixel kit (frames, buttons, icons, sky) lives in `lib/ui/pixel.dart`. Widgets never hard-code colours, sizes or durations.

## Type
- No pixel fonts: the arcade feel comes from chunky, condensed faces that stay sharp at any size.
- **Bungee** (bundled, OFL) is the display face. It's a chunky marquee in capitals, used for page titles, card titles, quiz prompts, scores and buttons. Titles get an outline and drop in the frame colour (`PixelTitle`), and only the Home title gets the chromatic split (coral and cyan). Long sentences are never set in Bungee: the higher-or-lower question is Rubik.
- **Chakra Petch** (bundled, OFL) is the scoreboard face. It's set tracked for section labels, counters, timers, tab labels and level tags.
- **Rubik** (bundled, OFL) is everything people read at length.
- Scale (pt): 40 large title (64 on Home when wide), 28 title, 20 title 2, 17 button, 17 body, 15 callout, 13 footnote, 13 legend.

## The pixel grid
- `Px.step` (4): corners are cut in steps (`PixelBorder`), never rounded.
- `Px.frame` (3): solid frames around panels, rows, chips and buttons.
- `Px.lift` (4): raised things sit on a hard ledge in the frame colour. A pressed `PixelButton` drops onto its ledge, a move of whole pixels.
- Spacing stays on the 4 pt grid: 4, 8, 12, 16, 24, 32, 48. Leave `Px.lift` extra below raised rows.

## Maps stay high fidelity
- Maps and shape outlines are drawn at full detail: the real Natural Earth and Census shapes, antialiased, with hairline borders that keep their screen width at any zoom.
- The sea is bright blue with a faint white graticule. Land is sand with brown hairline borders. Land outside the quiz is a duller sand.
- Microstates get a small diamond to tap, and capitals get a square marker.
- Flags sit in a square frame.
- The Borders | Borderless switch sits near the top of Maps and United States, right under the region chips, because it changes the map below.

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
- Pages people read or set (About, Settings, the Daily, Lost at sea) cap at 760 pt, so lines stay readable and controls stay control-sized.
- Lists of quizzes are `TileGrid`s: up to three columns on wide windows, one on phones. Study lists run in columns too.
- **Home (wide):**
  - the Daily sign beside the Continue card;
  - your atlas beside the fact of the day;
  - every quiz in three columns.
- Maps (wide) puts the study map beside the quiz list.
- Quizzes on wide windows widen to 920 pt, with bigger pictures and options two by two. Each option shows its number key.
- Typed answers sit right under the prompt with a real keyboard. On iPhone, iPad and Android they sit low, next to the on-screen keyboard.
- An unknown address or quiz link lands on Lost at sea, with one button home. It never shows an error or a blank screen.

## Motion
- Presses drop onto the ledge, and chips and rows sink slightly (snappy spring).
- One authored moment: a right map answer spreads from the country's centre to its coast (`Timing.inkSpread`).
- A correct option pops once on the bouncy spring.
- Reduce Motion: every movement becomes a short fade or an instant change.
