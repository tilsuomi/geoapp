import 'package:material_ui/material_ui.dart';

import '../app/theme/motion.dart';
import '../app/theme/tokens.dart';

/// Thin quiz progress bar, shared by every quiz header. Grows on a spring.
class ProgressLine extends StatelessWidget {
  const ProgressLine({super.key, required this.value, this.height = 4});

  /// 0 to 1.
  final double value;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: p.separator),
            TweenAnimationBuilder<double>(
              tween: Tween(end: value.clamp(0, 1)),
              duration: const Duration(milliseconds: 420),
              curve: SpringCurve(AppSprings.smooth, const Duration(milliseconds: 420)),
              builder: (context, v, _) => Transform.scale(
                scaleX: v,
                alignment: Alignment.centerLeft,
                child: ColoredBox(color: p.accent),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
