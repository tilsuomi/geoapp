import 'package:material_ui/material_ui.dart';

import '../app/theme/motion.dart';
import '../app/theme/tokens.dart';
import 'pixel.dart';

/// Quiz progress as a framed pixel bar, shared by every quiz header. The
/// fill grows on a spring and snaps to whole pixels.
class ProgressLine extends StatelessWidget {
  const ProgressLine({super.key, required this.value, this.height = 14});

  /// 0 to 1.
  final double value;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Container(
      height: height,
      padding: const EdgeInsets.all(Px.frame),
      decoration: pixelPanel(p, color: p.surfacePressed, raised: false, steps: 1, width: 2),
      child: LayoutBuilder(
        builder: (context, c) => TweenAnimationBuilder<double>(
          tween: Tween(end: value.clamp(0, 1)),
          duration: const Duration(milliseconds: 420),
          curve: SpringCurve(AppSprings.smooth, const Duration(milliseconds: 420)),
          builder: (context, v, _) => Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: (c.maxWidth * v.clamp(0, 1) / 4).floorToDouble() * 4,
              child: ColoredBox(color: p.accent),
            ),
          ),
        ),
      ),
    );
  }
}
