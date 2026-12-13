import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/data/world_map.dart';

/// Pan- and zoomable world map. Outlines are built once as Paths in world
/// units; pan and zoom only change the transform matrix, so a gesture frame
/// re-records about 250 paths and never re-projects or rebuilds geometry.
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
    this.insets = EdgeInsets.zero,
  });

  final WorldMap map;

  /// Area (world units) to frame on first layout and on [MapViewState.fit].
  final Rect focus;

  /// Fill colour per shape id; unlisted shapes use the land colour.
  final Map<String, Color> fills;

  /// Ids whose fill fades in with [fade] (0 to 1).
  final Set<String> fresh;
  final Animation<double>? fade;
  final ValueChanged<MapShape?>? onTap;

  /// Countries in play. Others are drawn as muted land and cannot be tapped.
  /// Null means every quiz country.
  final Set<String>? active;
  final bool interactive;

  /// Draw capital dots for [active] countries; taps hit dots, not outlines.
  final bool capitals;

  /// Space covered by overlays (prompt bar), kept clear when framing.
  final EdgeInsets insets;

  @override
  State<MapView> createState() => MapViewState();
}

class MapViewState extends State<MapView> {
  final _transform = TransformationController();
  final _hovered = ValueNotifier<String?>(null);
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return ColoredBox(
      color: p.mapWater,
      child: LayoutBuilder(builder: (context, constraints) {
        final viewport = constraints.biggest;
        if (viewport != _viewport || widget.focus != _framed) {
          _viewport = viewport;
          fit();
        }
        Widget canvas = CustomPaint(
          size: widget.map.size,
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
            transform: _transform,
            hovered: _hovered,
          ),
        );
        if (widget.onTap != null) {
          canvas = MouseRegion(
            cursor: SystemMouseCursors.click,
            onHover: (e) {
              final hit = _hit(e.localPosition);
              _hovered.value = hit?.inQuiz ?? false ? hit!.id : null;
            },
            onExit: (_) => _hovered.value = null,
            child: GestureDetector(
              onTapUp: (d) => widget.onTap!(_hit(d.localPosition)),
              child: canvas,
            ),
          );
        }
        return InteractiveViewer(
          transformationController: _transform,
          constrained: false,
          minScale: 0.05,
          maxScale: 150,
          boundaryMargin: EdgeInsets.all(viewport.longestSide),
          panEnabled: widget.interactive,
          scaleEnabled: widget.interactive,
          child: canvas,
        );
      }),
    );
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter({
    required this.map,
    required this.palette,
    required this.fills,
    required this.fresh,
    required this.fade,
    required this.active,
    required this.circles,
    required this.capitals,
    required this.transform,
    required this.hovered,
  }) : super(repaint: Listenable.merge([transform, hovered, ?fade]));

  final WorldMap map;
  final Palette palette;
  final Map<String, Color> fills;
  final Set<String> fresh;
  final Animation<double>? fade;
  final Set<String>? active;

  /// Tap circles for tiny countries; off for previews that take no taps.
  final bool circles;
  final bool capitals;
  final TransformationController transform;
  final ValueNotifier<String?> hovered;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = transform.value.getMaxScaleOnAxis();
    final t = fade?.value ?? 1;
    final fill = Paint()..isAntiAlias = true;
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8 / scale // constant hairline on screen at any zoom
      ..color = palette.mapBorder;
    final hover = hovered.value;

    bool live(MapShape s) => s.inQuiz && (active == null || active!.contains(s.id));

    Color colorOf(MapShape s) {
      final land = live(s) ? palette.mapLand : palette.mapMuted;
      final target = fills[s.id];
      var c = target == null ? land : (fresh.contains(s.id) ? Color.lerp(land, target, t)! : target);
      if (s.id == hover) c = Color.lerp(c, palette.label, 0.12)!;
      return c;
    }

    for (final s in map.shapes) {
      canvas.drawPath(s.path, fill..color = colorOf(s));
    }
    for (final s in map.shapes) {
      canvas.drawPath(s.path, border);
    }

    if (capitals) {
      // Dots keep a constant screen size; a filled country tints its dot too.
      final r = MapGeometry.capitalRadiusPx / scale;
      final ring = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 / scale
        ..color = palette.surface;
      for (final s in map.shapes) {
        final c = s.capital;
        if (c == null || !live(s)) continue;
        var dot = fills[s.id] ?? palette.label;
        if (s.id == hover) dot = palette.accent;
        canvas.drawCircle(c, r, fill..color = dot.withValues(alpha: 1));
        canvas.drawCircle(c, r, ring);
      }
    }

    // Tap circles for countries too small to hit at this zoom.
    if (!circles) return;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1 / scale
      ..color = palette.secondaryLabel.withValues(alpha: 0.6);
    final r = MapGeometry.circleRadiusPx / scale;
    for (final s in map.shapes) {
      if (!live(s) || !s.isSmallAt(scale)) continue;
      canvas.drawCircle(s.label, r, fill..color = colorOf(s));
      canvas.drawCircle(s.label, r, ring);
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) =>
      old.fills != fills || old.fresh != fresh || old.palette != palette || old.map != map || old.active != active || old.capitals != capitals;
}
