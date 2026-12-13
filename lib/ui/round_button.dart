import 'package:material_ui/material_ui.dart';

import '../app/theme/tokens.dart';
import 'pressable.dart';

/// Floating circular icon button for controls over the map.
class RoundButton extends StatelessWidget {
  const RoundButton({super.key, required this.icon, required this.label, required this.onTap});

  final IconData icon;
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
        decoration: BoxDecoration(
          color: p.surface,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.10), blurRadius: 16, offset: const Offset(0, 4))],
        ),
        child: Icon(icon, size: 22, color: p.label),
      ),
    );
  }
}
