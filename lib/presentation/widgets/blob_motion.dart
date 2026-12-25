import 'package:flutter/material.dart';

export 'package:blob_flutter/presentation/widgets/liquid.dart';

/// Reports press state, so a child can morph under the finger.
class PressBuilder extends StatefulWidget {
  const PressBuilder({
    super.key,
    required this.builder,
    this.onTap,
    this.onLongPress,
    this.label,
    this.selected,
    this.longPressHint,
  });

  final Widget Function(BuildContext context, bool pressed) builder;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? label;
  final bool? selected;
  final String? longPressHint;

  @override
  State<PressBuilder> createState() => _PressBuilderState();
}

class _PressBuilderState extends State<PressBuilder> {
  final _pressed = ValueNotifier(false);

  @override
  void dispose() {
    _pressed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.label,
    selected: widget.selected,
    onLongPressHint: widget.longPressHint,
    excludeSemantics: widget.label != null,
    onTap: widget.onTap,
    onLongPress: widget.onLongPress,
    child: FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      onShowFocusHighlight: (v) => _pressed.value = v,
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) => widget.onTap?.call(),
        ),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _pressed.value = true,
        onTapUp: (_) => _pressed.value = false,
        onTapCancel: () => _pressed.value = false,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: ValueListenableBuilder(
          valueListenable: _pressed,
          builder: (context, pressed, _) => widget.builder(context, pressed),
        ),
      ),
    ),
  );
}
