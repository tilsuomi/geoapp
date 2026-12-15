import 'package:material_ui/material_ui.dart';

import '../app/theme/tokens.dart';
import 'pixel.dart';
import 'pressable.dart';

/// Sliding-pill picker between a few options.
class Segmented<T> extends StatelessWidget {
  const Segmented({super.key,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final keys = options.keys.toList();
    final index = keys.indexOf(value);
    return Container(
      height: 44,
      padding: const EdgeInsets.all(Px.frame + 2),
      decoration: pixelPanel(p, color: p.surfacePressed, raised: false),
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth / keys.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                left: index * w,
                width: w,
                top: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: ShapeDecoration(color: p.accent, shape: const PixelBorder(steps: 1)),
                ),
              ),
              Row(
                children: [
                  for (final k in keys)
                    Expanded(
                      child: Pressable(
                        onTap: () => onChanged(k),
                        semanticLabel: options[k]!,
                        pressedScale: 0.96,
                        child: Center(
                          child: Text(
                            options[k]!,
                            style: TextStyles.callout.copyWith(
                              color: k == value ? p.onAccent : p.label,
                              fontWeight: k == value
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
