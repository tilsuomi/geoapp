import 'package:material_ui/material_ui.dart';
import 'package:vector_graphics/vector_graphics.dart';

import '../app/theme/tokens.dart';
import '../core/data/country.dart';

/// A flag at its true aspect ratio, fitted inside [width] x [height], with a
/// hairline so white flags stay visible on light backgrounds.
class FlagImage extends StatelessWidget {
  const FlagImage(this.country, {super.key, required this.height, this.width, this.radius = 4});

  final Country country;
  final double height;
  final double? width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    // Sized by height at the flag's own aspect ratio, then shrunk only if it
    // is wider than [width]. SVG viewBoxes vary wildly (6x3 up to 10080x5040).
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: height, maxWidth: width ?? double.infinity),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: p.label.withValues(alpha: 0.12), width: 1),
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
