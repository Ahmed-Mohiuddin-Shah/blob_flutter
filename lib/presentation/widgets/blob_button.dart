import 'package:blob_flutter/configs/app/theme/blob_shape.dart';
import 'package:blob_flutter/configs/app/theme/blob_tokens.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:flutter/material.dart';

enum BlobButtonKind {
  /// The one thing to do on the screen.
  primary,

  /// Inverted pill.
  solid,

  /// Next to a primary or solid button.
  quiet,
  danger,
}

class BlobButton extends StatefulWidget {
  const BlobButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.kind = BlobButtonKind.solid,
    this.busy = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final SvgGenImage? icon;
  final BlobButtonKind kind;
  final bool busy;
  final bool expand;

  @override
  State<BlobButton> createState() => _BlobButtonState();
}

class _BlobButtonState extends State<BlobButton>
    with SingleTickerProviderStateMixin {
  late final _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  void _sync() {
    widget.busy && !MediaQuery.disableAnimationsOf(context)
        ? _sweep.repeat()
        : _sweep.stop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(BlobButton old) {
    super.didUpdateWidget(old);
    if (old.busy != widget.busy) _sync();
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.blob;
    final enabled = widget.onPressed != null && !widget.busy;
    final dimmed = widget.onPressed == null && !widget.busy;
    final vivid = widget.busy || widget.kind == BlobButtonKind.primary;

    final (Color fill, Color ink) = dimmed
        ? (t.surface, t.secondary)
        : vivid
        ? (BlobTokens.pink, BlobTokens.onGradient)
        : switch (widget.kind) {
            BlobButtonKind.quiet => (t.surface, t.ink),
            BlobButtonKind.danger => (t.danger, t.onDanger),
            _ => (t.ink, t.paper),
          };

    return Semantics(
      button: true,
      enabled: enabled,
      liveRegion: widget.busy,
      child: AnimatedBuilder(
        animation: _sweep,
        builder: (context, child) => DecoratedBox(
          decoration: ShapeDecoration(
            shape: const StadiumBorder(),
            color: vivid && !dimmed ? null : fill,
            gradient: !vivid || dimmed
                ? null
                : widget.busy
                ? LinearGradient(
                    tileMode: TileMode.repeated,
                    colors: const [
                      BlobTokens.pink,
                      BlobTokens.coral,
                      BlobTokens.gold,
                      BlobTokens.coral,
                      BlobTokens.pink,
                    ],
                    transform: _Slide(_sweep.value),
                  )
                : BlobTokens.gradient,
          ),
          child: child,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: enabled ? widget.onPressed : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisSize: widget.expand
                      ? MainAxisSize.max
                      : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.icon != null) ...[
                      AppIcon(widget.icon!, size: 20, color: ink),
                      const SizedBox(width: 10),
                    ],
                    Flexible(
                      child: Text(
                        widget.busy ? '${widget.label}…' : widget.label,
                        textAlign: TextAlign.center,
                        style: context.text.labelLarge!.copyWith(color: ink),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Slide extends GradientTransform {
  const _Slide(this.t);

  final double t;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * t, 0, 0);
}

/// 48px icon target. [filled] puts it in a blob; [selected] fills that blob
/// with the gradient and changes its shape.
class BlobIconButton extends StatelessWidget {
  const BlobIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.filled = false,
    this.selected = false,
    this.toggles = false,
    this.size = 48,
    this.color,
  });

  final SvgGenImage icon;
  final String label;
  final VoidCallback? onPressed;
  final bool filled;
  final bool selected;

  /// Announce [selected] as on/off.
  final bool toggles;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = context.blob;
    final shape = selected ? BlobBorder.c : BlobBorder.a;
    return Semantics(
      button: true,
      toggled: toggles ? selected : null,
      label: label,
      excludeSemantics: true,
      onTap: onPressed,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: AnimatedContainer(
          duration: Motion.of(context, Motion.normal),
          curve: Motion.curve,
          width: size,
          height: size,
          decoration: ShapeDecoration(
            shape: shape,
            color: selected || !filled ? null : t.surface,
            gradient: selected ? BlobTokens.gradient : null,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              customBorder: shape,
              onTap: onPressed,
              child: Center(
                child: AppIcon(
                  icon,
                  size: size * .46,
                  color: selected
                      ? BlobTokens.onGradient
                      : color ?? (onPressed == null ? t.secondary : t.ink),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
