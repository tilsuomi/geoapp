import 'dart:math' as math;
import 'dart:ui';

/// Equal Earth projection into the world units of world.bin: x spans 0 to
/// 2000 across ±180°, y is centred on the map's [height].
Offset equalEarth(double lat, double lon, double height) {
  const a1 = 1.340264, a2 = -0.081106, a3 = 0.000893, a4 = 0.003796;
  final m = math.sqrt(3) / 2;
  final phi = lat * math.pi / 180, lambda = lon * math.pi / 180;
  final t = math.asin(m * math.sin(phi));
  final t2 = t * t, t6 = t2 * t2 * t2;
  final x = lambda * math.cos(t) / (m * (a1 + 3 * a2 * t2 + t6 * (7 * a3 + 9 * a4 * t2)));
  final y = t * (a1 + a2 * t2 + t6 * (a3 + a4 * t2));
  // build_geo.mjs scales so the widest land point lands on x = ±1000. That
  // point is on the antimeridian a little off the equator, hence the 1.0099.
  // shortcut: fitted to the current world.bin; refit if build_geo.mjs changes its scale.
  final unit = 1.0099 * 1000 / (math.pi / (m * a1));
  return Offset(1000 + x * unit, height / 2 - y * unit);
}

/// Parallels and meridians every [step] degrees, as one path.
Path graticule(double height, {double step = 15}) {
  final path = Path();
  for (var lat = -75.0; lat <= 75; lat += step) {
    for (var lon = -180.0; lon <= 180; lon += 5) {
      final o = equalEarth(lat, lon, height);
      lon == -180 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
  }
  for (var lon = -180.0; lon <= 180; lon += step) {
    for (var lat = -90.0; lat <= 90; lat += 5) {
      final o = equalEarth(lat, lon, height);
      lat == -90 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
  }
  return path;
}
