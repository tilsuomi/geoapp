import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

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
    final f = OutlineImage.frameOf(shape, crop: crop);
    final s = math.min(size.width / f.width, size.height / f.height);
    canvas
      ..clipRect(Offset.zero & size)
      ..translate(size.width / 2, size.height / 2)
      ..scale(s)
      ..translate(-f.center.dx, -f.center.dy)
      ..drawPath(shape.detail, Paint()..color = color)
      // A hairline outline keeps islands a few pixels wide visible.
      ..drawPath(
        shape.detail,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5 / s
          ..strokeJoin = StrokeJoin.round
          ..color = color,
      );
  }

  @override
  bool shouldRepaint(_OutlinePainter old) => old.shape != shape || old.color != color || old.crop != crop;
}
