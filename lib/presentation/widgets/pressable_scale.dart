import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_shapes.dart';

/// Tactile press wrapper with a crisp 120ms scale(0.98) feedback.
class PressableScale extends StatefulWidget {
  const PressableScale({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressedScale = 0.98,
    this.semanticLabel,
    this.semanticButton = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;
  final String? semanticLabel;
  final bool semanticButton;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  bool get _enabled => widget.onTap != null || widget.onLongPress != null;

  void _setPressed(bool value) {
    if (!_enabled || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.effective(context, AppMotion.stateChange);
    Widget content = AnimatedScale(
      scale: _pressed ? widget.pressedScale : 1.0,
      duration: duration,
      curve: Curves.easeOut,
      child: widget.child,
    );

    if (_enabled) {
      content = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        child: content,
      );
    }

    if (widget.semanticLabel != null || widget.semanticButton) {
      content = Semantics(
        label: widget.semanticLabel,
        button: widget.semanticButton,
        enabled: _enabled,
        child: content,
      );
    }

    return content;
  }
}
