import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme/motion.dart';

/// Tap target that sinks slightly on press and springs back. Transform only,
/// so it never triggers layout. Keyboard-activatable with a visible focus ring.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.pressedScale = 0.97, this.semanticLabel});

  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final String? semanticLabel;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> with SingleTickerProviderStateMixin {
  late final _scale = AnimationController.unbounded(vsync: this, value: 1);
  bool _focused = false;
  bool _hovered = false;

  void _springTo(double target) {
    if (reduceMotion(context)) {
      _scale.value = 1;
      return;
    }
    _scale.animateWith(SpringSimulation(AppSprings.snappy, _scale.value, target, _scale.velocity));
  }

  @override
  void dispose() {
    _scale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        onShowHoverHighlight: (v) => setState(() => _hovered = v),
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onTap?.call())},
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => _springTo(widget.pressedScale) : null,
          onTapUp: enabled ? (_) => _springTo(1) : null,
          onTapCancel: enabled ? () => _springTo(1) : null,
          onTap: enabled
              ? () {
                  HapticFeedback.selectionClick();
                  widget.onTap!();
                }
              : null,
          child: ScaleTransition(
            scale: _scale,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              // Hover tints in place; the target never moves under the pointer.
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: _hovered ? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.04) : null,
                border: _focused ? Border.all(color: Theme.of(context).colorScheme.primary, width: 2) : null,
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}
