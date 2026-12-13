# Design

Apple-inspired, restrained, handmade, dressed as a paper atlas: cream paper, blue-black ink, a pale sea, an ocean-blue accent. Every value lives in `lib/app/theme/`; widgets never hard-code colours, sizes or durations.

## Type
- Display type (large titles, quiz prompts, scores) is Newsreader, a bundled OFL serif in `assets/fonts/`: the atlas voice. Everything else is the system font: SF on Apple platforms, Segoe UI on Windows.
- Group labels are small tracked capitals (`TextStyles.legend`), like a map legend.
- Scale (pt): 34 large title, 28 title, 22 title 2, 17 body, 15 callout, 13 footnote.
- Two weights per screen at most: regular (400) and semibold (600).
- Large titles track tight (-0.4 pt at 34 pt).
- Timers and scores use tabular figures so digits do not jitter.
- Copy is sentence case and short. No exclamation marks, no emoji.

## Space and shape
- 4 pt grid. Allowed steps: 4, 8, 12, 16, 24, 32, 48.
- Content is left-aligned. Only the quiz prompt (the flag) is centred.
- Radii: 10 (controls), 14 (rows and option buttons), 20 (panels).
- Hairline separators and grouped rows instead of shadowed cards. Shadows only on floating panels.

## Colour
- Neutrals carry a slight warm cast. One accent (deep blue). Green means correct, red means wrong; nothing else uses them.
- No gradients on surfaces and no purple. The one exception is the fade mask on the atlas plate behind each tab.
- Each tab page sits on a faint atlas plate: graticule and coastlines, centred on a different part of the world per tab. It is painted once into its own layer, so scrolling never repaints it.
- Maps draw the graticule over the sea, paper-coloured land and ink-brown hairline borders.
- Flags sit on a 1 px inner hairline so white flags (Japan) read on white.

## Motion
- Animate transform and opacity only.
- Springs (see `motion.dart`): snappy for presses and chips, smooth for routes, bouncy only for a correct answer.
- Reduce motion: every movement becomes a short crossfade.
- Never blur on a route that contains the map.
- The authored moment: a correct map answer spreads like ink from the country's centre to its coast (`Timing.inkSpread`, ease-out). With Reduce Motion it fades in place.
- Tab switches fade the new tab in over 200 ms, opacity only. The sidebar highlight slides between items on the snappy spring.
