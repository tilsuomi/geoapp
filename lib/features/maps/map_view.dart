import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'package:flutter/services.dart';

import '../../app/theme/motion.dart';
import '../../ui/announce.dart';
import '../../app/theme/tokens.dart';
import '../../core/data/graticule.dart';
import '../../core/data/world_map.dart';
import '../../ui/pixel.dart';

/// Pan- and zoomable world map. Outlines are built once as Paths in world
/// units and recorded once ([_MapCache]); a pan or zoom frame only moves an
/// image of that recording, and the map is redrawn sharp once the gesture
/// rests. Drawing 250 detailed paths every frame was too slow on iPad
/// browsers.
class MapView extends StatefulWidget {
  const MapView({
    super.key,
    required this.map,
    required this.focus,
    this.fills = const {},
    this.fresh = const {},
    this.fade,
    this.onTap,
    this.active,
    this.interactive = true,
    this.capitals = false,
    this.nameOf,
    this.insets = EdgeInsets.zero,
    this.borders = true,
  });

  final WorldMap map;

  /// Area (world units) to frame on first layout and on [MapViewState.fit].
  final Rect focus;

  /// Fill colour per shape id; unlisted shapes use the land colour.
  final Map<String, Color> fills;

  /// Ids whose fill spreads in like ink from the country's centre with [fade] (0 to 1).
  final Set<String> fresh;
  final Animation<double>? fade;
  final ValueChanged<MapShape?>? onTap;

  /// Countries in play. Others are drawn as muted land and cannot be tapped.
  /// Null means every quiz country.
  final Set<String>? active;
  final bool interactive;

  /// Draw capital dots for [active] countries; taps hit dots, not outlines.
  final bool capitals;

  /// Study mode: hovering (or tapping, on touch) a country shows its name.
  final String Function(String id)? nameOf;

  /// Space covered by overlays (prompt bar), kept clear when framing.
  final EdgeInsets insets;

  /// Draw the lines between countries. Off, land is one mass and hovering
  /// no longer outlines the country under the pointer.
  final bool borders;

  @override
  State<MapView> createState() => MapViewState();
}

class MapViewState extends State<MapView> {
  final _transform = TransformationController();
  final _hovered = ValueNotifier<String?>(null);
  final _cache = _MapCache();

  /// Name label for study mode, at a viewport position.
  final _label = ValueNotifier<(String, Offset)?>(null);

  /// Study mode by keyboard: the country the arrow keys have reached.
  int _keyIndex = -1;
  bool _focused = false;

  /// Arrow keys step through the countries in play, alphabetically, showing
  /// and announcing each name: the keyboard and screen-reader way to study.
  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    final nameOf = widget.nameOf;
    if (nameOf == null || e is KeyUpEvent) return KeyEventResult.ignored;
    final step = switch (e.logicalKey) {
      LogicalKeyboardKey.arrowRight || LogicalKeyboardKey.arrowDown => 1,
      LogicalKeyboardKey.arrowLeft || LogicalKeyboardKey.arrowUp => -1,
      _ => 0,
    };
    if (step == 0) return KeyEventResult.ignored;
    final shapes = [
      for (final s in widget.map.shapes)
        if (s.inQuiz && (widget.active?.contains(s.id) ?? true)) s,
    ]..sort((a, b) => nameOf(a.id).compareTo(nameOf(b.id)));
    if (shapes.isEmpty) return KeyEventResult.handled;
    _keyIndex = (_keyIndex + step) % shapes.length;
    final s = shapes[_keyIndex];
    final name = nameOf(s.id);
    _hovered.value = s.id;
    _label.value = (
      name,
      MatrixUtils.transformPoint(_transform.value, s.label),
    );
    announce(context, name);
    return KeyEventResult.handled;
  }

  Size? _viewport;
  Rect? _framed;

  double get _scale => _transform.value.getMaxScaleOnAxis();

  MapShape? _hit(Offset point) => widget.capitals
      ? widget.map.hitTestCapital(point, _scale, active: widget.active)
      : widget.map.hitTest(point, _scale, active: widget.active);

  /// Frames [MapView.focus] in the viewport.
  void fit() {
    final v = _viewport;
    if (v == null) return;
    final area = widget.insets.deflateRect(Offset.zero & v).deflate(Space.l);
    final f = widget.focus;
    final s = math.min(area.width / f.width, area.height / f.height);
    final t = area.center - f.center * s;
    _transform.value = Matrix4.identity()
      ..translateByDouble(t.dx, t.dy, 0, 1)
      ..scaleByDouble(s, s, 1, 1);
    _framed = f;
  }

  @override
  void dispose() {
    _transform.dispose();
    _hovered.dispose();
    _cache.dispose();
    _label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return ColoredBox(
      color: p.mapWater,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final viewport = constraints.biggest;
          if (viewport != _viewport || widget.focus != _framed) {
            _viewport = viewport;
            fit();
          }
          final painter = CustomPaint(
            size: viewport,
            isComplex: true,
            painter: _MapPainter(
              map: widget.map,
              palette: p,
              fills: widget.fills,
              fresh: widget.fresh,
              fade: widget.fade,
              active: widget.active,
              circles: widget.onTap != null && !widget.capitals,
              capitals: widget.capitals,
              crossfade: reduceMotion(context),
              transform: _transform,
              hovered: _hovered,
              viewport: viewport,
              borders: widget.borders,
              cache: _cache,
              pixelRatio: MediaQuery.devicePixelRatioOf(context),
            ),
          );
          // The map is painted in screen space under the viewer, which only
          // carries gestures and hit tests in world units.
          Widget canvas = SizedBox.fromSize(size: widget.map.size);
          final nameOf = widget.nameOf;
          void point(Offset local) {
            final hit = _hit(local);
            final id = hit?.inQuiz ?? false ? hit!.id : null;
            _hovered.value = id;
            if (nameOf != null) {
              _label.value = id == null
                  ? null
                  : (
                      nameOf(id),
                      MatrixUtils.transformPoint(_transform.value, local),
                    );
            }
          }

          void leave() {
            _hovered.value = null;
            _label.value = null;
          }

          if (widget.onTap != null || nameOf != null) {
            canvas = MouseRegion(
              cursor: widget.onTap != null
                  ? SystemMouseCursors.click
                  : MouseCursor.defer,
              onHover: (e) => point(e.localPosition),
              onExit: (_) => leave(),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (d) => widget.onTap != null
                    ? widget.onTap!(_hit(d.localPosition))
                    : point(d.localPosition),
                child: canvas,
              ),
            );
          }
          final viewer = Stack(
            children: [
              Positioned.fill(child: IgnorePointer(child: painter)),
              Positioned.fill(child: InteractiveViewer(
            transformationController: _transform,
            constrained: false,
            minScale: 0.05,
            maxScale: 150,
            boundaryMargin: EdgeInsets.all(viewport.longestSide),
            panEnabled: widget.interactive,
            scaleEnabled: widget.interactive,
            child: canvas,
          )),
            ],
          );
          if (nameOf == null) return viewer;
          return Focus(
            onKeyEvent: _onKey,
            onFocusChange: (f) {
              setState(() => _focused = f);
              if (!f) leave();
            },
            child: Semantics(
              label: 'Map. Use the arrow keys to step through country names.',
              child: Stack(
                children: [
                  Positioned.fill(child: viewer),
                  if (_focused)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border.all(color: p.accent, width: 2),
                          ),
                        ),
                      ),
                    ),
                  ValueListenableBuilder(
                    valueListenable: _label,
                    builder: (context, label, _) {
                      if (label == null) return const SizedBox.shrink();
                      final (name, at) = label;
                      // Above the pointer, nudged inside the map's edges.
                      return Positioned(
                        left: (at.dx - 80).clamp(
                          Space.s,
                          viewport.width - 160 - Space.s,
                        ),
                        top: (at.dy - 44).clamp(Space.s, viewport.height - 36),
                        width: 160,
                        child: IgnorePointer(
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: Space.m,
                                vertical: Space.xs + 2,
                              ),
                              decoration: ShapeDecoration(
                                color: p.label,
                                shape: const PixelBorder(steps: 1),
                                shadows: pixelLedge(p.frame.withValues(alpha: 0.5), lift: 3),
                              ),
                              child: Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyles.footnote.copyWith(
                                  color: p.background,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter({
    required this.viewport,
    required this.map,
    required this.palette,
    required this.fills,
    required this.fresh,
    required this.fade,
    required this.active,
    required this.circles,
    required this.capitals,
    required this.crossfade,
    required this.transform,
    required this.hovered,
    required this.borders,
    required this.cache,
    required this.pixelRatio,
  }) : super(repaint: Listenable.merge([transform, hovered, cache.refresh, ?fade]));

  final WorldMap map;
  final Palette palette;
  final Map<String, Color> fills;
  final Set<String> fresh;
  final Animation<double>? fade;
  final Set<String>? active;

  /// Tap circles for tiny countries; off for previews that take no taps.
  final bool circles;
  final bool capitals;

  /// Reduce Motion: fresh fills fade in place instead of spreading.
  final bool crossfade;
  final TransformationController transform;
  final ValueNotifier<String?> hovered;

  /// Screen size of the map, to skip countries out of view.
  final Size viewport;
  final bool borders;
  final _MapCache cache;
  final double pixelRatio;

  static final _grids = <double, Path>{};

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final m = transform.value;
    // Everything but the transform: when only that changed, the image moves.
    final key = (
      fills, fresh, palette, map, active, capitals, borders, size, hovered.value,
      fade?.value, circles, crossfade, pixelRatio,
    );
    final c = cache;
    if (c.picture == null || c.key != key || c.stale) {
      c.record(size, m, pixelRatio, key, (canvas, area) => _paintWorld(canvas, m, area));
    } else if (c.matrix != m) {
      c.settleLater();
    }
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    if (c.matrix == m && !c.small) {
      // At rest: the vector map itself, sharp at any size.
      canvas.drawPicture(c.picture!);
    } else {
      final image = c.image();
      canvas
        ..transform((m * Matrix4.inverted(c.matrix!)).storage)
        ..drawImageRect(
          image,
          Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
          c.area,
          Paint()..filterQuality = FilterQuality.medium,
        );
    }
    canvas.restore();
  }

  /// The world in map units, at full detail: smooth coastlines and hairline
  /// borders that stay the same width on screen at any zoom.
  void _paintWorld(Canvas canvas, Matrix4 matrix, Rect area) {
    final scale = matrix.getMaxScaleOnAxis();
    // A screen hairline, in world units.
    final dot = 0.8 / scale;
    final t = fade?.value ?? 1;
    // Zoomed in, the detailed outlines are heavy; draw only what is on screen.
    final inverse = Matrix4.tryInvert(matrix);
    final visible = inverse == null || area.isEmpty
        ? Offset.zero & map.size
        : MatrixUtils.transformRect(inverse, area).inflate(8 / scale);
    final shown = [
      for (final s in map.shapes)
        if (s.bounds.overlaps(visible)) s,
    ];
    Path outline(MapShape s) => s.pathAt(scale);
    final fill = Paint()..isAntiAlias = true;
    final border = Paint()
            ..style = PaintingStyle.stroke
      ..strokeWidth = dot // one map pixel at any zoom
      // Round joins: sharp coastal corners would otherwise spike past the coast.
      ..strokeJoin = StrokeJoin.round
      ..color = palette.mapBorder;
    // Without borders, a hover tint would trace the country's outline.
    final hover = borders ? hovered.value : null;

    bool live(MapShape s) =>
        s.inQuiz && (active == null || active!.contains(s.id));

    Color withHover(MapShape s, Color c) =>
        s.id == hover ? Color.lerp(c, palette.label, 0.12)! : c;
    Color landOf(MapShape s) => live(s) ? palette.mapLand : palette.mapMuted;
    Color colorOf(MapShape s) => withHover(s, fills[s.id] ?? landOf(s));

    if (map.grid) {
      canvas.drawPath(
        _grids.putIfAbsent(map.size.height, () => graticule(map.size.height)),
        Paint()
                    ..style = PaintingStyle.stroke
          ..strokeWidth = dot
          ..color = palette.grid.withValues(alpha: 0.2),
      );
    }

    if (!borders) {
      // Neighbouring fills meet along an antialiased edge that shows as a
      // faint seam. A hairline in each country's own land colour underneath
      // closes it, so only colour changes (region, answers) remain visible.
      final seam = Paint()
                ..style = PaintingStyle.stroke
        ..strokeWidth = dot
        ..strokeJoin = StrokeJoin.round;
      for (final s in shown) {
        canvas.drawPath(outline(s), seam..color = landOf(s));
      }
    }

    // Fresh answers spread like ink from the country's centre; the radius
    // eases out so the fill lands fast and settles at the coast.
    final spread = Curves.easeOutCubic.transform(t);
    for (final s in shown) {
      final target = fills[s.id];
      if (target == null || !fresh.contains(s.id) || t >= 1) {
        canvas.drawPath(outline(s), fill..color = colorOf(s));
        continue;
      }
      if (crossfade) {
        canvas.drawPath(
          outline(s),
          fill..color = withHover(s, Color.lerp(landOf(s), target, t)!),
        );
        continue;
      }
      canvas.drawPath(outline(s), fill..color = withHover(s, landOf(s)));
      final b = s.bounds;
      final reach = [
        b.topLeft,
        b.topRight,
        b.bottomLeft,
        b.bottomRight,
      ].map((c) => (c - s.label).distance).reduce(math.max);
      canvas
        ..save()
        ..clipPath(
          Path()
            ..addOval(Rect.fromCircle(center: s.label, radius: reach * spread)),
        )
        ..drawPath(outline(s), fill..color = withHover(s, target))
        ..restore();
    }
    if (borders) {
      // Borders of land outside the quiz are faint, so the region in play reads as one piece.
      final faint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = dot
        ..strokeJoin = StrokeJoin.round
        ..color = palette.mapBorder.withValues(alpha: 0.35);
      for (final s in shown) {
        canvas.drawPath(outline(s), live(s) ? border : faint);
      }
    }

    if (capitals) {
      // Dots keep a constant screen size; a filled country tints its dot too.
      final r = MapGeometry.capitalRadiusPx / scale;
      final ring = Paint()
                ..style = PaintingStyle.stroke
        ..strokeWidth = dot
        ..color = palette.surface;
      for (final s in map.shapes) {
        final c = s.capital;
        if (c == null || !live(s)) continue;
        var color = fills[s.id] ?? palette.label;
        if (s.id == hovered.value) color = palette.accent;
        final box = Rect.fromCircle(center: c, radius: r);
        canvas.drawRect(box, fill..color = color.withValues(alpha: 1));
        canvas.drawRect(box, ring);
      }
    }

    // Tap circles for countries too small to hit at this zoom.
    // Without borders the circles would mark where microstates are; they stay
    // tappable through the same generous hit radius, just undrawn.
    if (!circles || !borders) return;
    // A bold ring: microstates must be easy to spot and to tell apart.
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 / scale
      ..strokeJoin = StrokeJoin.round
      ..color = palette.label;
    // Microstates get a pixel diamond to tap, the overworld's map marker.
    final r = MapGeometry.circleRadiusPx / scale;
    for (final s in map.shapes) {
      if (!live(s) || !s.isSmallAt(scale)) continue;
      final c = s.label;
      final diamond = Path()
        ..moveTo(c.dx, c.dy - r)
        ..lineTo(c.dx + r, c.dy)
        ..lineTo(c.dx, c.dy + r)
        ..lineTo(c.dx - r, c.dy)
        ..close();
      canvas.drawPath(diamond, fill..color = colorOf(s));
      canvas.drawPath(diamond, ring);
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) =>
      old.fills != fills ||
      old.fresh != fresh ||
      old.palette != palette ||
      old.map != map ||
      old.active != active ||
      old.capitals != capitals ||
      old.borders != borders ||
      old.viewport != viewport;
}

/// The map recorded once, at the transform it was drawn for. At rest the
/// recording is drawn as is. While panning or zooming, an image made from
/// it is moved and scaled instead, since redrawing the vector map every
/// frame is too slow in iPad browsers; a moment after the last move,
/// [refresh] asks for a fresh recording.
class _MapCache {
  ui.Picture? picture;
  ui.Image? _image;
  Matrix4? matrix;
  Object? key;

  /// The recording's area on screen: the viewport plus a margin, so a pan
  /// shows map instead of an empty edge until the redraw.
  Rect area = Rect.zero;

  /// Small enough to keep as a full-resolution image at rest too, which
  /// scrolls faster than redrawing the recording (the maps on Home).
  bool small = false;
  double _ratio = 1;
  bool stale = false;
  Timer? _timer;
  Timer? _prepare;
  final refresh = ValueNotifier(0);

  static const _margin = 0.15;

  /// Pixels in the image. On the web, making an image copies its pixels
  /// through the CPU, which costs about 0.1 s per million on an iPad;
  /// past this budget the image is made at lower resolution.
  static const _budget = 2e6;

  void record(Size size, Matrix4 m, double pixelRatio, Object key, void Function(Canvas, Rect) paint) {
    _timer?.cancel();
    final area = (Offset.zero & size).inflate(size.longestSide * _margin);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..transform(m.storage);
    paint(canvas, area);
    picture?.dispose();
    picture = recorder.endRecording();
    _image?.dispose();
    _image = null;
    final fit = math.sqrt(_budget / (area.width * area.height));
    _ratio = math.min(pixelRatio, fit);
    small = fit >= pixelRatio;
    matrix = m.clone();
    this.key = key;
    this.area = area;
    stale = false;
    // Make the image while nothing moves, so the next pan starts smoothly.
    _prepare?.cancel();
    _prepare = Timer(const Duration(milliseconds: 250), image);
  }

  ui.Image image() {
    if (_image case final image?) return image;
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..scale(_ratio)
      ..translate(-area.left, -area.top)
      ..drawPicture(picture!);
    final shot = recorder.endRecording();
    final image = shot.toImageSync((area.width * _ratio).ceil(), (area.height * _ratio).ceil());
    shot.dispose();
    return _image = image;
  }

  void settleLater() {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 180), () {
      stale = true;
      refresh.value++;
    });
  }

  void dispose() {
    _timer?.cancel();
    _prepare?.cancel();
    _image?.dispose();
    picture?.dispose();
    refresh.dispose();
  }
}
