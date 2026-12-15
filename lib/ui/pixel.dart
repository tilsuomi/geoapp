import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app/theme/tokens.dart';

/// A rectangle whose corners are cut in pixel steps instead of rounded, with
/// a solid pixel frame. The one shape of every panel, row, chip and button.
class PixelBorder extends OutlinedBorder {
  const PixelBorder({super.side = BorderSide.none, this.step = Px.step, this.steps = 2});

  /// Size of one corner step.
  final double step;

  /// Steps per corner; 0 is a plain rectangle.
  final int steps;

  Path _path(Rect r, double inset) {
    final s = step;
    final n = steps;
    final rr = r.deflate(inset);
    final path = Path();
    if (n == 0 || rr.width < s * n * 2 || rr.height < s * n * 2) {
      return path..addRect(rr);
    }
    // Walk clockwise from the top-left, stepping around each corner.
    final l = rr.left, t = rr.top, ri = rr.right, b = rr.bottom;
    path.moveTo(l + s * n, t);
    path.lineTo(ri - s * n, t);
    for (var i = n - 1; i >= 0; i--) {
      path
        ..lineTo(ri - s * i, t + s * (n - 1 - i))
        ..lineTo(ri - s * i, t + s * (n - i));
    }
    path.lineTo(ri, b - s * n);
    for (var i = n - 1; i >= 0; i--) {
      path
        ..lineTo(ri - s * (n - 1 - i), b - s * i)
        ..lineTo(ri - s * (n - i), b - s * i);
    }
    path.lineTo(l + s * n, b);
    for (var i = n - 1; i >= 0; i--) {
      path
        ..lineTo(l + s * i, b - s * (n - 1 - i))
        ..lineTo(l + s * i, b - s * (n - i));
    }
    path.lineTo(l, t + s * n);
    for (var i = n - 1; i >= 0; i--) {
      path
        ..lineTo(l + s * (n - 1 - i), t + s * i)
        ..lineTo(l + s * (n - i), t + s * i);
    }
    return path..close();
  }

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => _path(rect, side.width);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect, 0);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width == 0) return;
    // The frame is the ring between the outer and inner outlines, so its
    // steps stay crisp at any width.
    // Even-odd fill of outer plus inner outline: path boolean operations
    // are not reliable on every renderer (the web build filled the whole box).
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addPath(_path(rect, 0), Offset.zero)
        ..addPath(_path(rect, side.width), Offset.zero),
      Paint()
        ..color = side.color
        ..isAntiAlias = false,
    );
  }

  @override
  ShapeBorder scale(double t) => PixelBorder(side: side.scale(t), step: step * t, steps: steps);

  @override
  PixelBorder copyWith({BorderSide? side, double? step, int? steps}) =>
      PixelBorder(side: side ?? this.side, step: step ?? this.step, steps: steps ?? this.steps);

  @override
  bool operator ==(Object other) =>
      other is PixelBorder && other.side == side && other.step == step && other.steps == steps;

  @override
  int get hashCode => Object.hash(side, step, steps);
}

/// The hard pixel ledge under raised things.
List<BoxShadow> pixelLedge(Color color, {double lift = Px.lift}) =>
    [BoxShadow(color: color, offset: Offset(0, lift))];

/// A framed panel: [color] fill, pixel frame, and a ledge when [raised].
ShapeDecoration pixelPanel(
  Palette p, {
  Color? color,
  Color? frame,
  bool raised = true,
  int steps = 2,
  double width = Px.frame,
}) =>
    ShapeDecoration(
      color: color ?? p.surface,
      shape: PixelBorder(side: BorderSide(color: frame ?? p.frame, width: width), steps: steps),
      shadows: raised ? pixelLedge(frame ?? p.frame) : null,
    );

/// The pixel sky behind page titles: flat bands stepping from deep blue
/// down into the page colour, with pixel clouds by day and stars by night.
/// [seed] moves the clouds so every page has its own sky.
class SkyPainter extends CustomPainter {
  SkyPainter(this.palette, this.seed, {this.dark = false});

  final Palette palette;
  final int seed;
  final bool dark;

  static const _cloud = [
    '..####......',
    '.######.##..',
    '############',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final bands = palette.sky;
    final h = size.height / bands.length;
    final paint = Paint()..isAntiAlias = false;
    for (final (i, c) in bands.indexed) {
      canvas.drawRect(Rect.fromLTWH(0, (i * h).floorToDouble(), size.width, h.ceilToDouble() + 1), paint..color = c);
    }
    final rnd = math.Random(seed);
    const u = 6.0; // one cloud pixel
    final count = (size.width / 260).ceil() + 1;
    for (var i = 0; i < count; i++) {
      final x = ((i + rnd.nextDouble() * 0.7) * 260 / u).floorToDouble() * u;
      final y = ((Space.l + rnd.nextDouble() * (size.height * 0.55)) / u).floorToDouble() * u;
      if (dark) {
        // Stars: single pixels and small crosses.
        for (var k = 0; k < 4; k++) {
          final sx = ((x + rnd.nextDouble() * 220) / 3).floorToDouble() * 3;
          final sy = ((Space.s + rnd.nextDouble() * size.height * 0.7) / 3).floorToDouble() * 3;
          final a = 0.45 + rnd.nextDouble() * 0.5;
          paint.color = palette.cloud.withValues(alpha: a);
          canvas.drawRect(Rect.fromLTWH(sx, sy, 3, 3), paint);
          if (k == 0) {
            canvas
              ..drawRect(Rect.fromLTWH(sx - 3, sy, 9, 3), paint)
              ..drawRect(Rect.fromLTWH(sx, sy - 3, 3, 9), paint);
          }
        }
        continue;
      }
      paint.color = palette.cloud.withValues(alpha: 0.9);
      for (final (r, row) in _cloud.indexed) {
        for (var c = 0; c < row.length; c++) {
          if (row[c] == '#') canvas.drawRect(Rect.fromLTWH(x + c * u, y + r * u, u, u), paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(SkyPainter old) => old.palette != palette || old.seed != seed || old.dark != dark;
}

/// Behind quiz screens: the page colour with pixel clouds (stars at
/// night) drifting high and low, out of the way of the question.
class SkyBackdrop extends StatelessWidget {
  const SkyBackdrop({super.key, this.seed = 7, this.child});

  final int seed;

  /// Content over the sky.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final sky = RepaintBoundary(
      child: ColoredBox(
        color: p.background,
        child: CustomPaint(size: Size.infinite, painter: _BackdropPainter(p, seed, dark)),
      ),
    );
    final child = this.child;
    if (child == null) return sky;
    return Stack(children: [Positioned.fill(child: sky), child]);
  }
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.palette, this.seed, this.dark);

  final Palette palette;
  final int seed;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(seed);
    final paint = Paint()..isAntiAlias = false;
    const u = 6.0;
    final count = (size.width * size.height / 90000).ceil().clamp(4, 14);
    for (var i = 0; i < count; i++) {
      final x = (rnd.nextDouble() * size.width / u).floorToDouble() * u;
      final y = (rnd.nextDouble() * size.height / u).floorToDouble() * u;
      if (dark) {
        paint.color = palette.cloud.withValues(alpha: 0.25 + rnd.nextDouble() * 0.35);
        canvas.drawRect(Rect.fromLTWH(x, y, 3, 3), paint);
        continue;
      }
      paint.color = Colors.white.withValues(alpha: 0.75);
      for (final (r, row) in SkyPainter._cloud.indexed) {
        for (var c = 0; c < row.length; c++) {
          if (row[c] == '#') canvas.drawRect(Rect.fromLTWH(x + c * u, y + r * u, u, u), paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => old.palette != palette || old.seed != seed || old.dark != dark;
}

/// A title in the pixel face with the game-logo treatment: a pixel outline
/// and drop in the frame colour, so it reads on any band of the sky, and,
/// when [loud], a two-colour chromatic split.
class PixelTitle extends StatelessWidget {
  const PixelTitle(this.text, {super.key, required this.style, this.loud = false});

  final String text;
  final TextStyle style;
  final bool loud;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final size = style.fontSize ?? 32;
    final d = (size / 14).roundToDouble().clamp(2.0, 5.0);
    final o = (size / 24).roundToDouble().clamp(1.0, 3.0);
    final ink = Theme.of(context).brightness == Brightness.dark ? const Color(0xFF020617) : p.frame;
    return Text(
      text,
      style: style.copyWith(
        shadows: [
          if (loud) ...[
            Shadow(color: const Color(0xFFFF5A5F), offset: Offset(d + o, d)),
            Shadow(color: const Color(0xFF2BD9FE), offset: Offset(-d - o, d)),
          ],
          Shadow(color: ink, offset: Offset(0, d + o)),
          for (final (x, y) in [(o, 0.0), (-o, 0.0), (0.0, o), (0.0, -o), (o, o), (-o, o), (o, -o), (-o, -o)])
            Shadow(color: ink, offset: Offset(x, y)),
        ],
      ),
    );
  }
}

/// A hand-drawn 12 x 12 pixel icon in one colour.
class PixelIcon extends StatelessWidget {
  const PixelIcon(this.glyph, {super.key, this.size = 24, this.color});

  final PixelGlyph glyph;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _GlyphPainter(glyph, color ?? IconTheme.of(context).color ?? Palette.of(context).label),
    ),
  );
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.glyph, this.color);

  final PixelGlyph glyph;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rows = glyph.rows;
    final u = size.width / rows.first.length;
    final paint = Paint()
      ..color = color
      ..isAntiAlias = false;
    for (final (r, row) in rows.indexed) {
      for (var c = 0; c < row.length; c++) {
        if (row.codeUnitAt(c) == 0x23) canvas.drawRect(Rect.fromLTWH(c * u, r * u, u + 0.01, u + 0.01), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) => old.glyph != glyph || old.color != color;
}

/// The app's pixel icon set, one 12 x 12 bitmap each.
enum PixelGlyph {
  home([
    '.....##.....',
    '....####....',
    '...######...',
    '..########..',
    '.##########.',
    '############',
    '.##########.',
    '.##########.',
    '.####..####.',
    '.####..####.',
    '.####..####.',
    '.####..####.',
  ]),
  pin([
    '...######...',
    '..########..',
    '.###....###.',
    '.##......##.',
    '.##......##.',
    '.###....###.',
    '..########..',
    '..########..',
    '...######...',
    '....####....',
    '.....##.....',
    '.....##.....',
  ]),
  flag([
    '##..........',
    '##########..',
    '############',
    '############',
    '############',
    '##########..',
    '##..........',
    '##..........',
    '##..........',
    '##..........',
    '##..........',
    '##..........',
  ]),
  city([
    '......####..',
    '......####..',
    '.###..#..#..',
    '.###..####..',
    '.#.#..#..###',
    '.###..######',
    '.#.#..#..#.#',
    '.###..######',
    '.#.#..#..#.#',
    '.###..######',
    '############',
    '############',
  ]),
  stats([
    '............',
    '.........##.',
    '.........##.',
    '.....##..##.',
    '.....##..##.',
    '.....##..##.',
    '.##..##..##.',
    '.##..##..##.',
    '.##..##..##.',
    '.##..##..##.',
    '############',
    '############',
  ]),
  star([
    '.....##.....',
    '.....##.....',
    '....####....',
    '############',
    '.##########.',
    '..########..',
    '...######...',
    '...######...',
    '..###..###..',
    '..##....##..',
    '.##......##.',
    '............',
  ]),
  gear([
    '.....##.....',
    '.##.####.##.',
    '.##########.',
    '..###..###..',
    '.###....###.',
    '####....####',
    '####....####',
    '.###....###.',
    '..###..###..',
    '.##########.',
    '.##.####.##.',
    '.....##.....',
  ]),
  play([
    '..#.........',
    '..##........',
    '..###.......',
    '..####......',
    '..#####.....',
    '..######....',
    '..######....',
    '..#####.....',
    '..####......',
    '..###.......',
    '..##........',
    '..#.........',
  ]),
  chevron([
    '............',
    '...##.......',
    '...###......',
    '....###.....',
    '.....###....',
    '......###...',
    '......###...',
    '.....###....',
    '....###.....',
    '...###......',
    '...##.......',
    '............',
  ]),
  down([
    '............',
    '............',
    '............',
    '.##......##.',
    '.###....###.',
    '..###..###..',
    '...######...',
    '....####....',
    '.....##.....',
    '............',
    '............',
    '............',
  ]),
  back([
    '............',
    '............',
    '....##......',
    '...##.......',
    '..##........',
    '.##########.',
    '.##########.',
    '..##........',
    '...##.......',
    '....##......',
    '............',
    '............',
  ]),
  fire([
    '.....#......',
    '.....##.....',
    '....###.....',
    '....####.#..',
    '...######...',
    '..#######.#.',
    '..#########.',
    '.####.#####.',
    '.###...####.',
    '.###...###..',
    '..###.###...',
    '...######...',
  ]),
  check([
    '............',
    '............',
    '.........###',
    '........###.',
    '.......###..',
    '###...###...',
    '.###.###....',
    '..#####.....',
    '...###......',
    '....#.......',
    '............',
    '............',
  ]),
  cross([
    '............',
    '.##......##.',
    '.###....###.',
    '..###..###..',
    '...######...',
    '....####....',
    '....####....',
    '...######...',
    '..###..###..',
    '.###....###.',
    '.##......##.',
    '............',
  ]),
  search([
    '............',
    '..####......',
    '.######.....',
    '##....##....',
    '##....##....',
    '##....##....',
    '.######.....',
    '..######....',
    '......###...',
    '.......###..',
    '........###.',
    '.........##.',
  ]),
  people([
    '............',
    '..##....##..',
    '.####..####.',
    '.####..####.',
    '..##....##..',
    '............',
    '.####..####.',
    '######.#####',
    '######.#####',
    '######.#####',
    '######.#####',
    '............',
  ]),
  ruler([
    '............',
    '............',
    '............',
    '############',
    '#.#..#..#..#',
    '#.#..#..#..#',
    '#.#.....#..#',
    '#..........#',
    '############',
    '............',
    '............',
    '............',
  ]),
  up([
    '.....##.....',
    '....####....',
    '...######...',
    '..########..',
    '.###.##.###.',
    '.....##.....',
    '.....##.....',
    '.....##.....',
    '.....##.....',
    '.....##.....',
    '.....##.....',
    '............',
  ]),
  downArrow([
    '............',
    '.....##.....',
    '.....##.....',
    '.....##.....',
    '.....##.....',
    '.....##.....',
    '.....##.....',
    '.###.##.###.',
    '..########..',
    '...######...',
    '....####....',
    '.....##.....',
  ]),
  recentre([
    '###......###',
    '##........##',
    '#..........#',
    '............',
    '............',
    '.....##.....',
    '.....##.....',
    '............',
    '............',
    '#..........#',
    '##........##',
    '###......###',
  ]);

  const PixelGlyph(this.rows);

  final List<String> rows;
}

/// A pixel frame around a picture (a map, mostly): the child is clipped to
/// the stepped corners and the frame and ledge are drawn over and under it.
class PixelFrame extends StatelessWidget {
  const PixelFrame({super.key, required this.child, this.raised = true});

  final Widget child;
  final bool raised;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final side = BorderSide(color: p.frame, width: Px.frame);
    return DecoratedBox(
      decoration: ShapeDecoration(shape: const PixelBorder(), shadows: raised ? pixelLedge(p.frame) : null),
      position: DecorationPosition.background,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: ShapeDecoration(shape: PixelBorder(side: side)),
        child: ClipPath(clipper: const ShapeBorderClipper(shape: PixelBorder()), child: child),
      ),
    );
  }
}

/// How loud a [PixelButton] is.
enum PixelButtonKind {
  /// The one action on a screen: accent blue.
  primary,

  /// Beside a primary one: white.
  secondary,

  /// Only for the Daily: power-up gold.
  gold,
}

/// A chunky game button: pixel label, frame, and a ledge it sinks onto
/// when pressed.
class PixelButton extends StatefulWidget {
  const PixelButton({
    super.key,
    required this.label,
    required this.onTap,
    this.kind = PixelButtonKind.primary,
    this.icon,
    this.height = 52,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onTap;
  final PixelButtonKind kind;
  final PixelGlyph? icon;
  final double height;
  final String? semanticLabel;

  @override
  State<PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends State<PixelButton> {
  bool _down = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final (bg, fg) = switch (widget.kind) {
      PixelButtonKind.primary => (p.accent, p.onAccent),
      PixelButtonKind.secondary => (p.surface, p.label),
      PixelButtonKind.gold => (p.gold, p.onGold),
    };
    final enabled = widget.onTap != null;
    // Pressed, the button drops onto its ledge: a move of whole pixels.
    final drop = _down ? Px.lift : 0.0;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel ?? widget.label,
      excludeSemantics: true,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onTap?.call())},
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => setState(() => _down = true) : null,
          onTapUp: enabled ? (_) => setState(() => _down = false) : null,
          onTapCancel: enabled ? () => setState(() => _down = false) : null,
          onTap: widget.onTap,
          child: Padding(
            padding: EdgeInsets.only(top: drop, bottom: Px.lift - drop),
            child: Container(
              height: widget.height,
              padding: const EdgeInsets.symmetric(horizontal: Space.l),
              alignment: Alignment.center,
              decoration: pixelPanel(
                p,
                color: enabled ? bg : p.surfacePressed,
                frame: _focused ? p.accent : p.frame,
                raised: !_down,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.icon case final icon?) ...[
                    PixelIcon(icon, size: 18, color: enabled ? fg : p.tertiaryLabel),
                    const SizedBox(width: Space.s),
                  ],
                  Flexible(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles.button.copyWith(color: enabled ? fg : p.tertiaryLabel),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// An on/off switch on the pixel grid: a framed track and a square knob
/// that jumps across, with ON or OFF spelled out so the state never rests
/// on colour alone.
class PixelSwitch extends StatelessWidget {
  const PixelSwitch({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Semantics(
      toggled: value,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        child: Container(
          width: 64,
          height: 32,
          padding: const EdgeInsets.all(Px.frame + 1),
          decoration: pixelPanel(p, color: value ? p.accent : p.surfacePressed, raised: false, steps: 1),
          child: Stack(
            children: [
              Align(
                alignment: value ? Alignment.centerLeft : Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.xs),
                  child: Text(
                    value ? 'ON' : 'OFF',
                    style: TextStyles.legend.copyWith(fontSize: 10, color: value ? p.onAccent : p.secondaryLabel),
                  ),
                ),
              ),
              AnimatedAlign(
                duration: reduceMotionOf(context) ? Duration.zero : const Duration(milliseconds: 120),
                curve: Curves.easeOutCubic,
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(width: 20, height: 20, decoration: pixelPanel(p, raised: false, steps: 0, width: 2)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

bool reduceMotionOf(BuildContext context) => MediaQuery.disableAnimationsOf(context);
