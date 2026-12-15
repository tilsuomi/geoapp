import 'package:material_ui/material_ui.dart';

import '../app/theme/tokens.dart';
import 'pixel.dart';
import 'pressable.dart';

/// Square pixel button for controls over the map.
class RoundButton extends StatelessWidget {
  const RoundButton({super.key, required this.icon, required this.label, required this.onTap});

  final PixelGlyph icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      pressedScale: 0.92,
      child: Container(
        width: 48,
        height: 48,
        alignment: Alignment.center,
        decoration: pixelPanel(p),
        child: PixelIcon(icon, size: 22, color: p.label),
      ),
    );
  }
}
