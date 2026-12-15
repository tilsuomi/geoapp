import 'package:material_ui/material_ui.dart';
import 'package:vector_graphics/vector_graphics.dart';

import '../app/theme/tokens.dart';
import '../core/data/country.dart';

/// A flag at its true aspect ratio, fitted inside [width] x [height], in a
/// square pixel frame so white flags stay visible on light backgrounds.
/// Flags are never pixelated: their details are the question.
class FlagImage extends StatelessWidget {
  const FlagImage(this.country, {super.key, required this.height, this.width});

  final Country country;
  final double height;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    // Sized by height at the flag's own aspect ratio, then shrunk only if it
    // is wider than [width]. SVG viewBoxes vary wildly (6x3 up to 10080x5040).
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: height, maxWidth: width ?? double.infinity),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: ClipRect(
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              border: Border.all(color: p.frame.withValues(alpha: 0.35), width: 2),
            ),
            child: VectorGraphic(
              loader: AssetBytesLoader(country.flagAsset),
              height: height,
              semanticsLabel: 'Flag',
            ),
          ),
        ),
      ),
    );
  }
}
