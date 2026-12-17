import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/services.dart' show rootBundle;

/// One country (or non-quiz territory) outline, pre-projected to world units.
class MapShape {
  MapShape(this.id, this.path, this.detail, this.label, this.mainBounds, [this.capital]) : bounds = path.getBounds();

  /// Quiz id (ISO alpha-3), or `x:<name>` for land that is not in the quiz.
  final String id;

  /// Light outline for the world view.
  final Path path;

  /// About five times the points of [path]: drawn and hit-tested once a
  /// world unit covers a screen pixel or more, so zoomed-in coasts stay smooth.
  final Path detail;
  final Rect bounds;

  /// Zoom at which [detail] takes over from [path].
  static const detailScale = 1.0;

  Path pathAt(double scale) => scale >= detailScale ? detail : path;

  /// Centre of the largest polygon; where small countries get a tap circle.
  final Offset label;

  /// Bounds of the largest polygon, so Alaska or French Guiana do not
  /// stretch the camera when framing a region.
  final Rect mainBounds;

  /// Capital city point; null for non-quiz land.
  final Offset? capital;

  bool get inQuiz => !id.startsWith('x:');

  /// Too small on screen to tap reliably at this zoom.
  bool isSmallAt(double scale) => inQuiz && mainBounds.longestSide * scale < MapGeometry.smallCountryPx;
}

abstract final class MapGeometry {
  static const smallCountryPx = 14.0;
  static const circleRadiusPx = 8.0;
  static const circleHitRadiusPx = 14.0;
  static const capitalRadiusPx = 4.0;
}

class WorldMap {
  WorldMap(this.size, this.shapes, {this.grid = true}) : byId = {for (final s in shapes) s.id: s};

  /// Draw the latitude and longitude grid. Only the world map is in the
  /// Equal Earth projection the grid assumes; the US map is Albers USA.
  final bool grid;

  final Size size;
  final List<MapShape> shapes;
  final Map<String, MapShape> byId;

  static Future<WorldMap> load() async => parse(await rootBundle.load('assets/data/world.bin'));

  /// One outline per country and state, each in a projection centred on
  /// itself, for the shape quizzes (build_outlines.mjs).
  static Future<WorldMap> loadOutlines() async => parse(await rootBundle.load('assets/data/outlines.bin'), grid: false);

  static Future<WorldMap> loadUs() async => parse(await rootBundle.load('assets/data/us.bin'), grid: false);

  /// 'GEO2' in little-endian ASCII.
  static const _magic = 0x324F4547;

  /// Reads the layout written by tool/data_pipeline/build_geo.mjs.
  static WorldMap parse(ByteData data, {bool grid = true}) {
    var o = 0;
    int u32() => data.getUint32((o += 4) - 4, Endian.little);
    double f32() => data.getFloat32((o += 4) - 4, Endian.little);

    if (u32() != _magic) throw const FormatException('world.bin: expected the GEO2 layout; rerun build_geo.mjs');
    final count = u32();
    final size = Size(f32(), f32());
    final shapes = <MapShape>[];
    for (var i = 0; i < count; i++) {
      final idLength = data.getUint8(o++);
      final id = String.fromCharCodes(Uint8List.sublistView(data, o, o += idLength));
      final label = Offset(f32(), f32());
      final cx = f32(), cy = f32();
      final main = Rect.fromLTRB(f32(), f32(), f32(), f32());
      Path readPath() {
        final path = Path()..fillType = PathFillType.evenOdd; // holes, e.g. Lesotho inside South Africa
        final rings = u32();
        for (var r = 0; r < rings; r++) {
          final n = u32();
          for (var p = 0; p < n; p++) {
            final x = f32(), y = f32();
            p == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
          }
          path.close();
        }
        return path;
      }

      final light = readPath();
      shapes.add(MapShape(id, light, readPath(), label, main, cx.isNaN ? null : Offset(cx, cy)));
    }
    return WorldMap(size, shapes, grid: grid);
  }

  /// The shape under [point] (world units) at zoom [scale], among [active]
  /// ids (all quiz countries when null; other land never hits).
  /// Small countries win through their circle target; otherwise the smallest
  /// containing outline wins, so enclaves beat the country around them.
  MapShape? hitTest(Offset point, double scale, {Set<String>? active}) {
    bool live(MapShape s) => s.inQuiz && (active == null || active.contains(s.id));
    MapShape? best;
    var bestDistance = MapGeometry.circleHitRadiusPx / scale;
    for (final s in shapes) {
      if (!live(s) || !s.isSmallAt(scale)) continue;
      final d = (s.label - point).distance;
      if (d <= bestDistance) {
        best = s;
        bestDistance = d;
      }
    }
    if (best != null) return best;

    var bestArea = double.infinity;
    for (final s in shapes) {
      if (!live(s) || !s.bounds.contains(point) || !s.pathAt(scale).contains(point)) continue;
      final area = s.bounds.width * s.bounds.height;
      if (area < bestArea) {
        best = s;
        bestArea = area;
      }
    }
    return best;
  }

  /// The country whose capital dot is nearest [point], within the circle
  /// hit radius at zoom [scale], among [active] ids.
  MapShape? hitTestCapital(Offset point, double scale, {Set<String>? active}) {
    MapShape? best;
    var bestDistance = MapGeometry.circleHitRadiusPx / scale;
    for (final s in shapes) {
      final c = s.capital;
      if (c == null || (active != null && !active.contains(s.id))) continue;
      final d = (c - point).distance;
      if (d <= bestDistance) {
        best = s;
        bestDistance = d;
      }
    }
    return best;
  }

  /// Camera frame for a set of countries, from their largest polygons.
  /// Shapes wider than a quarter of the world (Russia) are left out unless
  /// alone, so Europe frames Europe rather than Siberia.
  Rect frame(Iterable<String> ids) {
    final mains = [for (final id in ids) ?byId[id]?.mainBounds];
    final fitting = mains.where((b) => b.width < size.width / 4).toList();
    final use = _oneSideOfTheDateLine(fitting.isEmpty ? mains : fitting);
    return use.isEmpty ? Offset.zero & size : use.reduce((a, b) => a.expandToInclude(b));
  }

  /// The map does not wrap, so a region across the date line (Oceania:
  /// Samoa and Tonga at the left edge, Australia at the right) would frame
  /// the whole world. Split such a set at its widest empty gap and keep the
  /// side with more land; the rest is still there to pan to.
  List<Rect> _oneSideOfTheDateLine(List<Rect> boxes) {
    if (boxes.length < 2) return boxes;
    final all = boxes.reduce((a, b) => a.expandToInclude(b));
    if (all.width < size.width / 2) return boxes;
    final sorted = [...boxes]..sort((a, b) => a.left.compareTo(b.left));
    var reach = sorted.first.right, gap = 0.0, at = 0;
    for (var i = 1; i < sorted.length; i++) {
      final g = sorted[i].left - reach;
      if (g > gap) (gap, at) = (g, i);
      reach = math.max(reach, sorted[i].right);
    }
    if (gap <= 0) return boxes;
    double land(Iterable<Rect> rs) => rs.fold(0, (sum, r) => sum + r.width * r.height);
    final west = sorted.sublist(0, at), east = sorted.sublist(at);
    return land(west) >= land(east) ? west : east;
  }

  /// The whole world, without the empty band where Antarctica was removed.
  Rect get worldFrame => shapes.map((s) => s.bounds).reduce((a, b) => a.expandToInclude(b));
}
