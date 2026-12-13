import 'package:material_ui/material_ui.dart';

import '../app/app.dart';
import '../app/theme/tokens.dart';
import '../core/data/graticule.dart';
import '../core/data/world_map.dart';

/// A faint atlas plate behind a page: graticule and coastlines, zoomed on
/// [focus] (longitude, latitude) and fading out towards the reading column.
/// Painted once into its own layer; scrolling never repaints it.
class AtlasBackground extends StatelessWidget {
  const AtlasBackground({super.key, required this.focus, this.zoom = 2.4});

  final Offset focus;

  /// Map width as a multiple of the viewport width.
  final double zoom;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return RepaintBoundary(
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (rect) => RadialGradient(
          center: Alignment.topRight,
          radius: 1.3,
          colors: const [Colors.white, Color(0x66FFFFFF), Colors.transparent],
          stops: const [0, 0.55, 1],
        ).createShader(rect),
        child: CustomPaint(
          size: Size.infinite,
          painter: _AtlasPainter(AppScope.of(context).worldMap, p, focus, zoom),
        ),
      ),
    );
  }
}

class _AtlasPainter extends CustomPainter {
  _AtlasPainter(this.map, this.palette, this.focus, this.zoom);

  final WorldMap map;
  final Palette palette;
  final Offset focus;
  final double zoom;

  static final _grids = <double, Path>{};

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width * zoom / map.size.width;
    final f = equalEarth(focus.dy, focus.dx, map.size.height);
    // The focus point sits towards the top right, where the plate is strongest.
    canvas
      ..translate(size.width * 0.72 - f.dx * scale, size.height * 0.22 - f.dy * scale)
      ..scale(scale);
    final hair = 0.8 / scale;
    final land = Paint()..color = palette.surface.withValues(alpha: 0.7);
    final coast = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = hair
      ..color = palette.grid.withValues(alpha: 0.28);
    final grid = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = hair
      ..color = palette.grid.withValues(alpha: 0.16);
    canvas.drawPath(_grids.putIfAbsent(map.size.height, () => graticule(map.size.height)), grid);
    for (final s in map.shapes) {
      canvas
        ..drawPath(s.path, land)
        ..drawPath(s.path, coast);
    }
  }

  @override
  bool shouldRepaint(_AtlasPainter old) =>
      old.map != map || old.palette != palette || old.focus != focus || old.zoom != zoom;
}
