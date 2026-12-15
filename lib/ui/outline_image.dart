import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../app/theme/tokens.dart';
import '../core/data/world_map.dart';

/// One country's or state's outline, alone, scaled to fill the box. Islands
/// near the mainland stay in frame; far-off territories (Alaska for the
/// United States, French Guiana for France) are cropped so the main shape
/// reads at a useful size.
class OutlineImage extends StatelessWidget {
  const OutlineImage({super.key, required this.shape, required this.size, this.color, this.crop = true});

  final MapShape shape;
  final Size size;

  /// Defaults to the label colour: ink on paper.
  final Color? color;

  /// Crop far-off pieces (see [frameOf]). Off for outlines.bin, whose build
  /// already dropped them.
  final bool crop;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: size,
      painter: _OutlinePainter(shape, color ?? DefaultTextStyle.of(context).style.color ?? Colors.black, crop),
    ),
  );

  /// The area framed: everything, unless that is over four times the
  /// largest polygon's box, then that box alone. Padded 6%.
  static Rect frameOf(MapShape s, {bool crop = true}) {
    final main = s.mainBounds;
    double area(Rect r) => math.max(r.width * r.height, 1e-6);
    final f = !crop || area(s.bounds) <= 4 * area(main) ? s.bounds : main;
    return f.inflate(f.longestSide * 0.06);
  }
}

class _OutlinePainter extends CustomPainter {
  _OutlinePainter(this.shape, this.color, this.crop);

  final MapShape shape;
  final Color color;
  final bool crop;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    // Drawn as pixel art on the same grid as the maps: hard edges at one
    // canvas pixel per map pixel, then scaled up without smoothing.
    const px = Px.map;
    final w = (size.width / px).ceil();
    final h = (size.height / px).ceil();
    final f = OutlineImage.frameOf(shape, crop: crop);
    final s = math.min(size.width / f.width, size.height / f.height);
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..scale(1 / px)
      ..translate(size.width / 2, size.height / 2)
      ..scale(s)
      ..translate(-f.center.dx, -f.center.dy)
      ..drawPath(shape.detail, Paint()..color = color..isAntiAlias = false)
      // A one-pixel outline keeps islands a few pixels wide visible.
      ..drawPath(
        shape.detail,
        Paint()
          ..isAntiAlias = false
          ..style = PaintingStyle.stroke
          ..strokeWidth = px / s
          ..color = color,
      );
    final picture = recorder.endRecording();
    final image = picture.toImageSync(w, h);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      Rect.fromLTWH(0, 0, w * px, h * px),
      Paint()..filterQuality = FilterQuality.none,
    );
    image.dispose();
    picture.dispose();
  }

  @override
  bool shouldRepaint(_OutlinePainter old) => old.shape != shape || old.color != color || old.crop != crop;
}
